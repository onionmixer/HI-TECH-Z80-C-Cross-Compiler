#!/bin/bash
# ==============================================================================
# make-disk.sh - Create MSX-DOS Disk Image
# ==============================================================================
#
# Creates bootable MSX-DOS disk images (720KB DSK format) for use with
# emulators like openMSX or WebMSX.
#
# Usage:
#   make-disk.sh [-o output.dsk] [-b] file1.com [file2.com ...]
#
# Options:
#   -o output     Output disk image name (default: msxdisk.dsk)
#   -b, --boot    Make disk bootable (requires MSXDOS.SYS/COMMAND.COM)
#   -l, --label   Disk label (max 11 chars)
#   -h, --help    Show this help
#
# Requirements:
#   - mtools (mcopy, mformat) for FAT12 disk manipulation
#   - dd for creating disk image
#
# ==============================================================================

# Script directories
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Default settings
OUTPUT="msxdisk.dsk"
MAKE_BOOTABLE=0
DISK_LABEL="MSXDISK"
FILES=()

# Disk geometry (720KB)
DISK_SIZE=737280         # 720KB in bytes
SECTORS=9                # Sectors per track
HEADS=2                  # Number of heads
TRACKS=80                # Number of tracks
SECTOR_SIZE=512          # Bytes per sector

show_help() {
    cat << 'EOF'
Usage: make-disk.sh [OPTIONS] file1.com [file2.com ...]

Create MSX-DOS compatible disk image (720KB FAT12 format).

Options:
  -o output     Output filename (default: msxdisk.dsk)
  -b, --boot    Create bootable disk (requires MSX-DOS system files)
  -l, --label   Set disk label (max 11 characters)
  -h, --help    Show this help message

Examples:
  make-disk.sh hello.com                    # Create msxdisk.dsk with hello.com
  make-disk.sh -o game.dsk game.com         # Create game.dsk
  make-disk.sh -o mydisk.dsk *.com          # Add all COM files

Disk Format:
  - 720KB (737,280 bytes)
  - FAT12 filesystem
  - 80 tracks, 2 heads, 9 sectors/track
  - Compatible with MSX-DOS 1.x and 2.x

Testing:
  openMSX:  openmsx -diska output.dsk
  WebMSX:   Load DSK file directly

Note: For bootable disks, you need MSXDOS.SYS and COMMAND.COM
      (or MSXDOS2.SYS and COMMAND2.COM for MSX-DOS 2).

EOF
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -o)
            if [ -z "$2" ]; then
                echo "Error: -o requires an argument"
                exit 1
            fi
            OUTPUT="$2"
            shift 2
            ;;
        -b|--boot)
            MAKE_BOOTABLE=1
            shift
            ;;
        -l|--label)
            if [ -z "$2" ]; then
                echo "Error: -l requires an argument"
                exit 1
            fi
            DISK_LABEL="${2:0:11}"  # Max 11 chars
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        -*)
            echo "Error: Unknown option: $1"
            echo "Use -h for help"
            exit 1
            ;;
        *)
            FILES+=("$1")
            shift
            ;;
    esac
done

# Check for required tools
check_tools() {
    local missing=0

    if ! command -v dd &> /dev/null; then
        echo "Error: 'dd' command not found"
        missing=1
    fi

    # Check for mtools
    if command -v mformat &> /dev/null && command -v mcopy &> /dev/null; then
        USE_MTOOLS=1
    elif command -v mkfs.fat &> /dev/null; then
        USE_MTOOLS=0
        echo "Note: Using mkfs.fat (mtools recommended for better compatibility)"
    else
        echo "Error: Neither mtools (mformat/mcopy) nor mkfs.fat found"
        echo ""
        echo "Install mtools:"
        echo "  Ubuntu/Debian: sudo apt install mtools"
        echo "  Fedora/RHEL:   sudo dnf install mtools"
        echo "  Arch Linux:    sudo pacman -S mtools"
        echo "  macOS:         brew install mtools"
        missing=1
    fi

    if [ $missing -eq 1 ]; then
        exit 1
    fi
}

# Create empty disk image
create_disk_image() {
    echo "Creating 720KB disk image: $OUTPUT"

    # Create file filled with 0xF6 (standard format fill byte)
    dd if=/dev/zero bs=$DISK_SIZE count=1 2>/dev/null | tr '\000' '\366' > "$OUTPUT"

    if [ ! -f "$OUTPUT" ]; then
        echo "Error: Failed to create disk image"
        exit 1
    fi
}

# Format disk with FAT12
format_disk_mtools() {
    echo "Formatting disk (FAT12)..."

    # mformat needs a drive letter configuration
    # Create temporary mtools config
    local MTOOLSRC=$(mktemp)
    echo "drive x: file=\"$OUTPUT\" partition=1" > "$MTOOLSRC"

    # Actually, mformat can work directly on the file
    # Format as FAT12 for MSX-DOS compatibility
    MTOOLS_SKIP_CHECK=1 mformat -i "$OUTPUT" \
        -f 720 \
        -v "$DISK_LABEL" \
        -t $TRACKS \
        -s $SECTORS \
        -h $HEADS \
        ::

    local result=$?
    rm -f "$MTOOLSRC"

    if [ $result -ne 0 ]; then
        echo "Error: Disk formatting failed"
        exit 1
    fi
}

# Format disk with mkfs.fat
format_disk_mkfs() {
    echo "Formatting disk (FAT12)..."

    mkfs.fat -F 12 \
        -n "$DISK_LABEL" \
        -s 2 \
        -R 1 \
        "$OUTPUT"

    if [ $? -ne 0 ]; then
        echo "Error: Disk formatting failed"
        exit 1
    fi
}

# Copy files to disk using mtools
copy_files_mtools() {
    if [ ${#FILES[@]} -eq 0 ]; then
        echo "No files to copy"
        return
    fi

    echo "Copying files to disk..."

    for file in "${FILES[@]}"; do
        if [ ! -f "$file" ]; then
            echo "  Warning: File not found: $file (skipping)"
            continue
        fi

        # Get uppercase filename for MSX-DOS compatibility
        local basename=$(basename "$file")
        local uppercase=$(echo "$basename" | tr '[:lower:]' '[:upper:]')

        echo "  $basename -> $uppercase"

        MTOOLS_SKIP_CHECK=1 mcopy -i "$OUTPUT" "$file" "::$uppercase"

        if [ $? -ne 0 ]; then
            echo "  Warning: Failed to copy $file"
        fi
    done
}

# Copy files using mount (requires root or fuse)
copy_files_mount() {
    if [ ${#FILES[@]} -eq 0 ]; then
        echo "No files to copy"
        return
    fi

    # Check if we can use fusefat or need sudo mount
    local MOUNT_DIR=$(mktemp -d)
    local mounted=0

    if command -v fusefat &> /dev/null; then
        fusefat -o rw "$OUTPUT" "$MOUNT_DIR" 2>/dev/null
        mounted=$?
    elif [ "$(id -u)" -eq 0 ]; then
        mount -o loop "$OUTPUT" "$MOUNT_DIR" 2>/dev/null
        mounted=$?
    else
        echo "Warning: Cannot mount disk image without mtools or root access"
        echo "Files will not be copied"
        rmdir "$MOUNT_DIR"
        return
    fi

    if [ $mounted -eq 0 ]; then
        echo "Copying files to disk..."
        for file in "${FILES[@]}"; do
            if [ -f "$file" ]; then
                local basename=$(basename "$file")
                local uppercase=$(echo "$basename" | tr '[:lower:]' '[:upper:]')
                echo "  $basename -> $uppercase"
                cp "$file" "$MOUNT_DIR/$uppercase" 2>/dev/null
            fi
        done

        umount "$MOUNT_DIR" 2>/dev/null || fusermount -u "$MOUNT_DIR" 2>/dev/null
    fi

    rmdir "$MOUNT_DIR" 2>/dev/null
}

# Add boot sector for MSX-DOS
add_boot_sector() {
    if [ $MAKE_BOOTABLE -eq 0 ]; then
        return
    fi

    echo "Making disk bootable..."

    # MSX-DOS boot sector parameters
    # This is a simplified version - real bootable disk needs MSXDOS.SYS
    local BOOT_SECTOR=$(mktemp)

    # Create minimal MSX-DOS boot sector
    # Jump instruction, OEM name, BPB...
    printf '\xEB\xFE\x90'                    > "$BOOT_SECTOR"  # JMP $ / NOP
    printf 'MSX-DOS '                        >> "$BOOT_SECTOR" # OEM Name
    printf '\x00\x02'                        >> "$BOOT_SECTOR" # Bytes per sector (512)
    printf '\x02'                            >> "$BOOT_SECTOR" # Sectors per cluster
    printf '\x01\x00'                        >> "$BOOT_SECTOR" # Reserved sectors
    printf '\x02'                            >> "$BOOT_SECTOR" # Number of FATs
    printf '\x70\x00'                        >> "$BOOT_SECTOR" # Root entries (112)
    printf '\xA0\x05'                        >> "$BOOT_SECTOR" # Total sectors (1440)
    printf '\xF9'                            >> "$BOOT_SECTOR" # Media type (720KB)
    printf '\x03\x00'                        >> "$BOOT_SECTOR" # Sectors per FAT
    printf '\x09\x00'                        >> "$BOOT_SECTOR" # Sectors per track
    printf '\x02\x00'                        >> "$BOOT_SECTOR" # Number of heads
    printf '\x00\x00\x00\x00'                >> "$BOOT_SECTOR" # Hidden sectors

    # Write boot sector to disk image
    dd if="$BOOT_SECTOR" of="$OUTPUT" bs=1 count=30 conv=notrunc 2>/dev/null

    rm -f "$BOOT_SECTOR"

    echo "  Note: For full bootable disk, copy MSXDOS.SYS and COMMAND.COM"
}

# Show disk contents
show_contents() {
    echo ""
    echo "Disk contents:"

    if [ $USE_MTOOLS -eq 1 ]; then
        MTOOLS_SKIP_CHECK=1 mdir -i "$OUTPUT" :: 2>/dev/null | head -20
    else
        echo "  (Use mtools 'mdir' to list contents)"
    fi
}

# Main execution
main() {
    check_tools
    create_disk_image

    if [ $USE_MTOOLS -eq 1 ]; then
        format_disk_mtools
        copy_files_mtools
    else
        format_disk_mkfs
        copy_files_mount
    fi

    add_boot_sector
    show_contents

    # Show result
    local size=$(wc -c < "$OUTPUT")
    echo ""
    echo "Created: $OUTPUT ($size bytes)"
    echo ""
    echo "To use with openMSX:"
    echo "  openmsx -diska $OUTPUT"
}

main
