#!/bin/bash
# ==============================================================================
# OBJTOHEX Wrapper - Object to HEX/COM converter
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
INPUT=""
OUTPUT=""
OBJTOHEX_ARGS=""
ORIG_DIR="$(pwd)"

for arg in "$@"; do
    if [ -f "$arg" ]; then
        if [ -z "$INPUT" ]; then
            INPUT="$arg"
            ORIG_DIR=$(dirname "$(realpath "$arg")")
            INPUT_DOS=$(prepare_file "$arg")
        fi
    elif [[ "$arg" != -* ]] && [ -z "$OUTPUT" ] && [ -n "$INPUT" ]; then
        OUTPUT="$arg"
        OUTPUT_DOS=$(to_dos_name "$OUTPUT")
    else
        OBJTOHEX_ARGS="$OBJTOHEX_ARGS $arg"
    fi
done

if [ -z "$INPUT" ]; then
    echo "Error: No input file specified" >&2
    exit 1
fi

if [ -z "$OUTPUT" ]; then
    BASENAME=$(basename "$INPUT")
    OUTPUT="${BASENAME%.*}.com"
    OUTPUT_DOS=$(to_dos_name "$OUTPUT")
fi

# Run OBJTOHEX
run_dosbox "OBJTOHEX.EXE" $OBJTOHEX_ARGS "$INPUT_DOS" "$OUTPUT_DOS"

# Retrieve output
if [ -n "$WRAPPER_VERBOSE" ]; then
    echo "[DOSBOX] Contents of workdir:" >&2
    ls -la "$WORKDIR" >&2
fi

# Copy output file
EXIT_CODE=1
if [ -f "$WORKDIR/$OUTPUT_DOS" ]; then
    OUTDIR=$(dirname "$OUTPUT")
    [ -z "$OUTDIR" ] || [ "$OUTDIR" = "." ] && OUTDIR="$ORIG_DIR"
    cp "$WORKDIR/$OUTPUT_DOS" "$OUTDIR/$(basename "$OUTPUT")"
    [ -n "$WRAPPER_VERBOSE" ] && echo "[DOSBOX] Retrieved: $OUTDIR/$(basename "$OUTPUT")" >&2
    EXIT_CODE=0
fi

# Also copy any .COM/.HEX files generated
for f in "$WORKDIR"/*.COM "$WORKDIR"/*.HEX; do
    if [ -f "$f" ]; then
        OUTNAME=$(basename "$f" | tr '[:upper:]' '[:lower:]')
        cp "$f" "$ORIG_DIR/$OUTNAME"
        EXIT_CODE=0
    fi
done

exit $EXIT_CODE
