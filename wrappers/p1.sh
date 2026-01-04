#!/bin/bash
# ==============================================================================
# P1 Wrapper - Parser/Analyzer (Pass 1)
# ==============================================================================
# Runs P1.EXE via DOSBox
# Usage: p1 [options] input output
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
P1_ARGS=""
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
        P1_ARGS="$P1_ARGS $arg"
    fi
done

if [ -z "$INPUT" ]; then
    echo "Error: No input file specified" >&2
    exit 1
fi

# Run P1
if [ -n "$OUTPUT_DOS" ]; then
    run_dosbox "P1.EXE" $P1_ARGS "$INPUT_DOS" "$OUTPUT_DOS"
else
    run_dosbox "P1.EXE" $P1_ARGS "$INPUT_DOS"
fi

# Retrieve output
if [ -n "$OUTPUT" ]; then
    if [ -f "$WORKDIR/$OUTPUT_DOS" ]; then
        cp "$WORKDIR/$OUTPUT_DOS" "$OUTPUT"
        [ -n "$WRAPPER_VERBOSE" ] && echo "[DOSBOX] Retrieved: $OUTPUT" >&2
        exit 0
    else
        [ -n "$WRAPPER_VERBOSE" ] && echo "[DOSBOX] Output not found: $WORKDIR/$OUTPUT_DOS" >&2
        exit 1
    fi
else
    # Copy any .P1 files
    found=0
    for f in "$WORKDIR"/*.P1 "$WORKDIR"/*.p1; do
        if [ -f "$f" ]; then
            OUTNAME=$(basename "$f" | tr '[:upper:]' '[:lower:]')
            cp "$f" "$ORIG_DIR/$OUTNAME"
            [ -n "$WRAPPER_VERBOSE" ] && echo "[DOSBOX] Retrieved: $OUTNAME" >&2
            found=1
        fi
    done
    [ "$found" -eq 1 ] && exit 0 || exit 1
fi
