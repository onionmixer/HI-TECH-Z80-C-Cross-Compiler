#!/bin/bash
# ==============================================================================
# ZAS Wrapper - Z80 Assembler
# ==============================================================================
# Runs ZAS.EXE via DOSBox
# Usage: zas [options] input.as
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
INPUT=""
OUTPUT=""
ZAS_ARGS=""
ORIG_DIR="."

for arg in "$@"; do
    if [[ "$arg" == -o* ]] || [[ "$arg" == -O* ]]; then
        OUTPUT="${arg:2}"
    elif [ -f "$arg" ]; then
        INPUT="$arg"
        ORIG_DIR=$(dirname "$arg")
        INPUT_DOS=$(prepare_file "$arg")
    else
        ZAS_ARGS="$ZAS_ARGS $arg"
    fi
done

if [ -z "$INPUT" ]; then
    echo "Error: No input file specified" >&2
    exit 1
fi

# Determine output filename
if [ -z "$OUTPUT" ]; then
    BASENAME=$(basename "$INPUT")
    OUTPUT="${BASENAME%.*}.obj"
fi

OUTPUT_DOS=$(to_dos_name "$OUTPUT")

# Run ZAS
run_dosbox "ZAS.EXE" $ZAS_ARGS "-O$OUTPUT_DOS" "$INPUT_DOS"

# Retrieve output - use specified OUTPUT path or default to input directory
if [ -n "$OUTPUT" ]; then
    # Output was specified - use current directory with that name
    OUTPUT_DIR=$(dirname "$OUTPUT")
    [ "$OUTPUT_DIR" = "." ] && OUTPUT_DIR="$(pwd)"
    OUTPUT_NAME=$(basename "$OUTPUT")
else
    # No output specified - use input directory
    OUTPUT_DIR="$ORIG_DIR"
    OUTPUT_NAME=""
fi

found=0
for f in "$WORKDIR"/*.OBJ "$WORKDIR"/*.obj; do
    if [ -f "$f" ]; then
        if [ -n "$OUTPUT_NAME" ]; then
            cp "$f" "$OUTPUT_DIR/$OUTPUT_NAME"
        else
            OUTNAME=$(basename "$f" | tr '[:upper:]' '[:lower:]')
            cp "$f" "$OUTPUT_DIR/$OUTNAME"
        fi
        found=1
        break  # Only copy first matching file
    fi
done
[ "$found" -eq 1 ] && exit 0 || exit 1
