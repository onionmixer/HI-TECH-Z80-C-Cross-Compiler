#!/bin/bash
# ==============================================================================
# OPTIM Wrapper - Peephole Optimizer
# ==============================================================================
# Runs OPTIM.EXE via DOSBox
# Usage: optim input.as output.as
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
INPUT=""
OUTPUT=""
ORIG_DIR="."

for arg in "$@"; do
    if [ -f "$arg" ]; then
        if [ -z "$INPUT" ]; then
            INPUT="$arg"
            ORIG_DIR=$(dirname "$arg")
            INPUT_DOS=$(prepare_file "$arg")
        fi
    elif [[ "$arg" != -* ]]; then
        OUTPUT="$arg"
        OUTPUT_DOS=$(to_dos_name "$OUTPUT")
    fi
done

if [ -z "$INPUT" ]; then
    echo "Error: No input file specified" >&2
    exit 1
fi

# Run OPTIM
if [ -n "$OUTPUT_DOS" ]; then
    run_dosbox "OPTIM.EXE" "$INPUT_DOS" "$OUTPUT_DOS"
else
    run_dosbox "OPTIM.EXE" "$INPUT_DOS"
fi

# Retrieve output
found=0
for f in "$WORKDIR"/*.AS "$WORKDIR"/*.as; do
    if [ -f "$f" ]; then
        OUTNAME=$(basename "$f" | tr '[:upper:]' '[:lower:]')
        if [ -n "$OUTPUT" ]; then
            cp "$f" "$OUTPUT"
        else
            cp "$f" "$ORIG_DIR/$OUTNAME"
        fi
        found=1
        break
    fi
done
[ "$found" -eq 1 ] && exit 0 || exit 1
