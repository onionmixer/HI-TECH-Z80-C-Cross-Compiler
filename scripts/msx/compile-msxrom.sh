#!/bin/bash
# ==============================================================================
# compile-msxrom.sh - Compile C source to MSX ROM Cartridge
# ==============================================================================
#
# Uses HI-TECH Z80 C Compiler to create MSX ROM cartridge images.
# Supports 16KB, 32KB, and MegaROM formats.
#
# Usage:
#   compile-msxrom.sh [-16|-32] [-f] [-v] [-o output] source.c [source2.c ...]
#
# Options:
#   -16         Create 16KB ROM (default, 0x4000-0x7FFF)
#   -32         Create 32KB ROM (0x4000-0xBFFF)
#   -f, --float Link floating point library
#   -v, --verbose Verbose output
#   -o output   Output filename (default: first source name)
#   -h, --help  Show this help
#
# ==============================================================================

# Determine script and project directories
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Configuration
HITECH_DOS="${HITECH_DOS:-$PROJECT_ROOT/build/dos}"
HITECH_BIN="${HITBIN:-$PROJECT_ROOT/build/host/bin}"
MSX_LIB="$PROJECT_ROOT/lib/runtime/msx"
MSX_SRC="$PROJECT_ROOT/lib/src/msx"
MSX_INC="$PROJECT_ROOT/lib/include/msx"
HITECH_INC="$PROJECT_ROOT/lib/include"

# Ensure tools are in PATH
export PATH="$HITECH_BIN:$PATH"

# Parse arguments
ROM_SIZE=16
USE_FLOAT=0
VERBOSE=0
OUTPUT=""
SOURCES=()

show_help() {
    cat << 'EOF'
Usage: compile-msxrom.sh [OPTIONS] source.c [source2.c ...]

Compile C source files to MSX ROM cartridge image.

Options:
  -16           Create 16KB ROM (default, 0x4000-0x7FFF)
  -32           Create 32KB ROM (0x4000-0xBFFF)
  -f, --float   Link floating point library (ZLIBF.LIB)
  -v, --verbose Show compilation progress
  -o output     Output filename (default: first source name)
  -h, --help    Show this help message

Memory Map:
  16KB ROM:
    0x4000-0x7FFF: ROM code and data (16KB)
    0xC000-0xFFFF: RAM (stack, variables)

  32KB ROM:
    0x4000-0xBFFF: ROM code and data (32KB)
    0xC000-0xFFFF: RAM (stack, variables)

ROM Header (automatically generated):
  0x4000-0x4001: Signature 'AB'
  0x4002-0x4003: Initialization address
  0x4004-0x400F: Handler addresses (optional)

Examples:
  compile-msxrom.sh game.c                   # Creates GAME.ROM (16KB)
  compile-msxrom.sh -32 -o mygame main.c     # Creates MYGAME.ROM (32KB)
  compile-msxrom.sh -v -f calc.c             # With float support, verbose

The output ROM file can be tested with:
  - openMSX emulator (openmsx -cart OUTPUT.ROM)
  - WebMSX emulator
  - Real MSX hardware via flash cartridge

EOF
}

while [[ $# -gt 0 ]]; do
    case $1 in
        -16)
            ROM_SIZE=16
            shift
            ;;
        -32)
            ROM_SIZE=32
            shift
            ;;
        -f|--float)
            USE_FLOAT=1
            shift
            ;;
        -v|--verbose)
            VERBOSE=1
            shift
            ;;
        -o)
            if [ -z "$2" ]; then
                echo "Error: -o requires an argument"
                exit 1
            fi
            OUTPUT="$2"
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
            SOURCES+=("$1")
            shift
            ;;
    esac
done

# Check for source files
if [ ${#SOURCES[@]} -eq 0 ]; then
    echo "Error: No source files specified"
    echo "Use -h for help"
    exit 1
fi

# Verify source files exist
for src in "${SOURCES[@]}"; do
    if [ ! -f "$src" ]; then
        echo "Error: Source file not found: $src"
        exit 1
    fi
done

# Determine output name
ORIG_DIR="$(pwd)"
if [ -z "$OUTPUT" ]; then
    OUTPUT=$(basename "${SOURCES[0]}" .c)
fi
OUTPUT_UPPER=$(echo "$OUTPUT" | tr '[:lower:]' '[:upper:]')
OUTPUT_PATH="$ORIG_DIR/$OUTPUT_UPPER.ROM"

# Check for required tools
for tool in cpp p1 cgen optim zas link objtohex; do
    if ! command -v "$tool" &> /dev/null; then
        echo "Error: Required tool not found: $tool"
        echo "Please ensure HI-TECH C is properly installed"
        echo "Try: source $PROJECT_ROOT/env/hitech-env.sh"
        exit 1
    fi
done

[ $VERBOSE -eq 1 ] && echo "Compiling ${ROM_SIZE}KB MSX ROM: ${SOURCES[*]} -> $OUTPUT_UPPER.ROM"

# Create temporary directory for intermediate files
WORK_DIR=$(mktemp -d)
trap "rm -rf $WORK_DIR" EXIT

# Select CRT startup based on ROM size
if [ $ROM_SIZE -eq 32 ]; then
    CRT_NAME="zcrtrom32"
    LINK_SPEC="-Ptext=4000h,data=0C000h,bss"
    ROM_START="4000"
    ROM_END="BFFF"
else
    CRT_NAME="zcrtrom"
    LINK_SPEC="-Ptext=4000h,data=0C000h,bss"
    ROM_START="4000"
    ROM_END="7FFF"
fi

# Check for CRT file (pre-built object or source)
if [ -f "$MSX_LIB/$CRT_NAME.obj" ]; then
    CRT="$MSX_LIB/$CRT_NAME.obj"
    [ $VERBOSE -eq 1 ] && echo "  Using pre-built ROM CRT: $CRT_NAME.obj"
elif [ -f "$MSX_SRC/crt/$CRT_NAME.as" ]; then
    # Build CRT from source
    [ $VERBOSE -eq 1 ] && echo "  Building ROM CRT from source..."
    if ! zas "$MSX_SRC/crt/$CRT_NAME.as" -o"$WORK_DIR/$CRT_NAME.obj" 2>&1; then
        echo "Error: Failed to assemble ROM CRT"
        exit 1
    fi
    CRT="$WORK_DIR/$CRT_NAME.obj"
else
    echo "Error: ROM CRT not found: $CRT_NAME"
    echo "Expected: $MSX_LIB/$CRT_NAME.obj or $MSX_SRC/crt/$CRT_NAME.as"
    exit 1
fi

# Compile each source file
OBJECTS=()
compile_failed=0

for src in "${SOURCES[@]}"; do
    name=$(basename "$src" .c)
    src_abs=$(realpath "$src")

    [ $VERBOSE -eq 1 ] && echo "  [$name] Preprocessing..."
    if ! cpp -I"$HITECH_INC" -I"$MSX_INC" "$src_abs" "$WORK_DIR/$name.i" 2>&1; then
        echo "Error: Preprocessing failed for $src"
        compile_failed=1
        break
    fi

    [ $VERBOSE -eq 1 ] && echo "  [$name] Parsing..."
    if ! p1 "$WORK_DIR/$name.i" "$WORK_DIR/$name.p1" 2>&1; then
        echo "Error: Parsing failed for $src"
        compile_failed=1
        break
    fi

    [ $VERBOSE -eq 1 ] && echo "  [$name] Code generation..."
    if ! cgen "$WORK_DIR/$name.p1" "$WORK_DIR/$name.as" 2>&1; then
        echo "Error: Code generation failed for $src"
        compile_failed=1
        break
    fi

    [ $VERBOSE -eq 1 ] && echo "  [$name] Optimization..."
    if ! optim "$WORK_DIR/$name.as" "$WORK_DIR/$name.opt" 2>&1; then
        echo "Error: Optimization failed for $src"
        compile_failed=1
        break
    fi

    [ $VERBOSE -eq 1 ] && echo "  [$name] Assembly..."
    if ! zas "$WORK_DIR/$name.opt" -o"$WORK_DIR/$name.obj" 2>&1; then
        echo "Error: Assembly failed for $src"
        compile_failed=1
        break
    fi

    OBJECTS+=("$WORK_DIR/$name.obj")
done

if [ $compile_failed -eq 1 ]; then
    exit 1
fi

# Build library list
LIBS=""

# MSX-specific library (if exists)
if [ -f "$MSX_LIB/libmsx.lib" ]; then
    LIBS="$LIBS $MSX_LIB/libmsx.lib"
fi

# Floating point library
if [ $USE_FLOAT -eq 1 ]; then
    if [ -f "$HITECH_DOS/ZLIBF.LIB" ]; then
        LIBS="$LIBS $HITECH_DOS/ZLIBF.LIB"
        [ $VERBOSE -eq 1 ] && echo "  Including floating point library"
    else
        echo "Warning: Floating point library not found"
    fi
fi

# Standard C library
if [ -f "$HITECH_DOS/ZLIBC.LIB" ]; then
    LIBS="$LIBS $HITECH_DOS/ZLIBC.LIB"
else
    echo "Error: Standard C library not found: $HITECH_DOS/ZLIBC.LIB"
    exit 1
fi

# Link
[ $VERBOSE -eq 1 ] && echo "  Linking..."
if ! link -Z $LINK_SPEC -o"$WORK_DIR/$OUTPUT.lnk" "$CRT" ${OBJECTS[*]} $LIBS 2>&1; then
    echo "Error: Linking failed"
    exit 1
fi

# Generate Intel HEX file
[ $VERBOSE -eq 1 ] && echo "  Generating HEX file..."
if ! objtohex "$WORK_DIR/$OUTPUT.lnk" "$WORK_DIR/$OUTPUT.hex" 2>&1; then
    echo "Error: HEX file generation failed"
    exit 1
fi

# Convert HEX to binary ROM (padded to exact ROM size)
[ $VERBOSE -eq 1 ] && echo "  Converting to binary ROM..."

ROM_BYTES=$((ROM_SIZE * 1024))

# Intel HEX to binary converter using Python (for correct binary output)
# Falls back to awk with LC_ALL=C if Python is not available
if command -v python3 &> /dev/null; then
    python3 << PYEOF > "$OUTPUT_PATH"
import sys

rom_size = $ROM_BYTES
base_addr = 0x$ROM_START
rom = bytearray([0xFF] * rom_size)

with open("$WORK_DIR/$OUTPUT.hex", 'r') as f:
    for line in f:
        if not line.startswith(':'):
            continue
        line = line.strip()[1:]  # Remove ':'
        byte_count = int(line[0:2], 16)
        address = int(line[2:6], 16)
        record_type = int(line[6:8], 16)

        if record_type == 0:  # Data record
            for i in range(byte_count):
                byte_val = int(line[8 + i*2:10 + i*2], 16)
                offset = address - base_addr + i
                if 0 <= offset < rom_size:
                    rom[offset] = byte_val

sys.stdout.buffer.write(rom)
PYEOF
else
    # Fallback: use awk with C locale for correct byte output
    LC_ALL=C awk -v start="0x$ROM_START" -v romsize="$ROM_BYTES" '
    BEGIN {
        for (i = 0; i < romsize; i++) rom[i] = 255
        base = strtonum(start)
    }
    /^:/ {
        line = substr($0, 2)
        len = strtonum("0x" substr(line, 1, 2))
        addr = strtonum("0x" substr(line, 3, 4))
        type = strtonum("0x" substr(line, 7, 2))
        if (type == 0) {
            for (i = 0; i < len; i++) {
                byte = strtonum("0x" substr(line, 9 + i*2, 2))
                offset = addr - base + i
                if (offset >= 0 && offset < romsize) {
                    rom[offset] = byte
                }
            }
        }
    }
    END {
        for (i = 0; i < romsize; i++) {
            printf "%c", rom[i]
        }
    }' "$WORK_DIR/$OUTPUT.hex" > "$OUTPUT_PATH"
fi

# Verify ROM header
if [ -f "$OUTPUT_PATH" ]; then
    # Check for 'AB' signature
    header=$(xxd -l 2 "$OUTPUT_PATH" 2>/dev/null | awk '{print $2}')
    if [ "$header" != "4142" ]; then
        echo "Warning: ROM header signature mismatch (expected 'AB')"
    fi
fi

# Show result
SIZE=$(wc -c < "$OUTPUT_PATH")
echo "Created: $OUTPUT_UPPER.ROM ($SIZE bytes, ${ROM_SIZE}KB)"

if [ $VERBOSE -eq 1 ]; then
    echo ""
    echo "To test with openMSX:"
    echo "  openmsx -cart $OUTPUT_UPPER.ROM"
    echo ""
    echo "Memory layout:"
    echo "  ROM: 0x${ROM_START}-0x${ROM_END} (${ROM_SIZE}KB)"
    echo "  RAM: 0xC000-0xFFFF (variables, stack)"
    echo ""
fi

exit 0
