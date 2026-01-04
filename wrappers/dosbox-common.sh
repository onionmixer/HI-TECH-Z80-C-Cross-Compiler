#!/bin/bash
# ==============================================================================
# DOSBox Wrapper Common Functions
# ==============================================================================
#
# This script provides common functions for running DOS executables via DOSBox.
# It handles file copying, path translation, and result retrieval.
#
# ==============================================================================

# Configuration
HITECH_DOS="${HITECH_DOS:-${HITECH:-/usr/local/hitech}/dos}"
DOSBOX_TIMEOUT=60

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

# ==============================================================================
# Utility Functions
# ==============================================================================

# Check if DOSBox is available
check_dosbox() {
    if ! command -v dosbox &> /dev/null; then
        echo -e "${RED}Error: DOSBox not found.${NC}" >&2
        echo "Please install DOSBox: sudo apt install dosbox" >&2
        exit 1
    fi

    if [ ! -d "$HITECH_DOS" ]; then
        echo -e "${RED}Error: DOS tools directory not found: $HITECH_DOS${NC}" >&2
        echo "Please run 'make install' or set HITECH_DOS environment variable." >&2
        exit 1
    fi
}

# Create temporary working directory
create_workdir() {
    WORKDIR=$(mktemp -d -t hitech-XXXXXX)
    if [ $? -ne 0 ]; then
        echo "Error: Cannot create temp directory" >&2
        exit 1
    fi
    trap 'cleanup_workdir' EXIT
}

# Cleanup working directory
cleanup_workdir() {
    if [ -n "$WORKDIR" ] && [ -d "$WORKDIR" ]; then
        rm -rf "$WORKDIR"
    fi
}

# Convert a filename to DOS 8.3 format (uppercase, truncated)
to_dos_name() {
    local filename="$1"
    local basename=$(basename "$filename")

    # Convert to uppercase
    local dosname=$(echo "$basename" | tr '[:lower:]' '[:upper:]')

    # Split into name and extension
    local name="${dosname%.*}"
    local ext="${dosname##*.}"

    # Handle files without extension
    if [ "$name" = "$dosname" ]; then
        ext=""
    fi

    # Truncate to 8.3 format
    if [ ${#name} -gt 8 ]; then
        name="${name:0:8}"
    fi
    if [ -n "$ext" ] && [ ${#ext} -gt 3 ]; then
        ext="${ext:0:3}"
    fi

    if [ -n "$ext" ]; then
        echo "${name}.${ext}"
    else
        echo "$name"
    fi
}

# Copy a file to workdir and return DOS-compatible name
prepare_file() {
    local src="$1"
    local basename=$(basename "$src")

    # Convert to uppercase for DOS compatibility
    local dosname=$(echo "$basename" | tr '[:lower:]' '[:upper:]')

    # Truncate to 8.3 format if needed
    local name="${dosname%.*}"
    local ext="${dosname##*.}"

    if [ "$name" = "$dosname" ]; then
        ext=""
    fi

    if [ ${#name} -gt 8 ]; then
        name="${name:0:8}"
    fi
    if [ -n "$ext" ] && [ ${#ext} -gt 3 ]; then
        ext="${ext:0:3}"
    fi

    if [ -n "$ext" ]; then
        dosname="${name}.${ext}"
    else
        dosname="$name"
    fi

    cp "$src" "$WORKDIR/$dosname"
    echo "$dosname"
}

# Run DOSBox with a command
run_dosbox() {
    local exe="$1"
    shift
    local args="$*"

    # Create DOSBox configuration
    local conf="$WORKDIR/dosbox.conf"

    cat > "$conf" << EOF
[sdl]
output=surface
fullscreen=false
autolock=false

[render]
frameskip=10

[cpu]
core=auto
cputype=auto
cycles=max

[mixer]
nosound=true

[midi]
mpu401=none

[dosbox]
memsize=16

[autoexec]
@echo off
mount C "$HITECH_DOS" -freesize 100
mount D "$WORKDIR" -freesize 100
D:
C:\\$exe $args
exit
EOF

    # Run DOSBox
    if [ -n "$WRAPPER_VERBOSE" ]; then
        echo "[DOSBOX] Running: $exe $args" >&2
        dosbox -conf "$conf" 2>&1
    else
        dosbox -conf "$conf" -noconsole >/dev/null 2>&1
    fi

    return $?
}

# Copy output files back to original directory
retrieve_outputs() {
    local dest_dir="${1:-.}"
    local pattern="${2:-*}"

    for f in "$WORKDIR"/$pattern; do
        if [ -f "$f" ]; then
            local basename=$(basename "$f")
            # Convert back to lowercase
            local lowercase=$(echo "$basename" | tr '[:upper:]' '[:lower:]')
            cp "$f" "$dest_dir/$lowercase"

            if [ -n "$WRAPPER_VERBOSE" ]; then
                echo "[DOSBOX] Retrieved: $lowercase" >&2
            fi
        fi
    done
}

# ==============================================================================
# Argument Processing
# ==============================================================================

# Process command line arguments, copying files as needed
# Returns: processed arguments suitable for DOS
process_args() {
    local result=""
    local outdir="."

    for arg in "$@"; do
        if [ -f "$arg" ]; then
            # It's an existing file - copy to workdir
            local dosname=$(prepare_file "$arg")
            result="$result $dosname"

            # Remember the directory for output
            outdir=$(dirname "$arg")
        elif [[ "$arg" == -o* ]] || [[ "$arg" == -O* ]]; then
            # Output file specification
            local outfile="${arg:2}"
            if [ -n "$outfile" ]; then
                # Convert output filename to DOS format
                local dosout=$(echo "$outfile" | tr '[:lower:]' '[:upper:]')
                local name="${dosout%.*}"
                local ext="${dosout##*.}"
                if [ ${#name} -gt 8 ]; then name="${name:0:8}"; fi
                if [ ${#ext} -gt 3 ]; then ext="${ext:0:3}"; fi
                result="$result -O${name}.${ext}"
                OUTPUT_FILE="$outfile"
                OUTPUT_DIR=$(dirname "$outfile")
            else
                result="$result $arg"
            fi
        else
            # Pass through other arguments
            result="$result $arg"
        fi
    done

    PROCESSED_ARGS="$result"
    ORIGINAL_OUTDIR="$outdir"
}
