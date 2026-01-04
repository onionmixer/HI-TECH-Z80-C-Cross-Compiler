#!/bin/bash
# ==============================================================================
# CGEN Wrapper - Code Generator
# ==============================================================================
# Runs CGEN.EXE via DOSBox
# Usage: cgen [options] input output
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
CGEN_ARGS=""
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
    elif [[ "$arg" != -* ]] && [ -n "$INPUT" ]; then
        OUTPUT="$arg"
        OUTPUT_DOS=$(to_dos_name "$OUTPUT")
    else
        CGEN_ARGS="$CGEN_ARGS $arg"
    fi
done

if [ -z "$INPUT" ]; then
    echo "Error: No input file specified" >&2
    exit 1
fi

# Run CGEN
if [ -n "$OUTPUT_DOS" ]; then
    run_dosbox "CGEN.EXE" $CGEN_ARGS "$INPUT_DOS" "$OUTPUT_DOS"
else
    run_dosbox "CGEN.EXE" $CGEN_ARGS "$INPUT_DOS"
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
