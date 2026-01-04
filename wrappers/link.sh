#!/bin/bash
# ==============================================================================
# LINK Wrapper - Linker
# ==============================================================================
# Runs LINK.EXE via DOSBox
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
LINK_ARGS=""
OUTPUT=""
OUTPUT_DOS=""
ORIG_DIR="$(pwd)"

for arg in "$@"; do
    if [[ "$arg" == -o* ]]; then
        OUTPUT="${arg:2}"
        OUTPUT_DOS=$(to_dos_name "$OUTPUT")
        LINK_ARGS="$LINK_ARGS -o$OUTPUT_DOS"
    elif [[ "$arg" == -l* ]]; then
        LIBNAME="${arg:2}"
        if [ -f "$HITECH_DOS/$LIBNAME" ]; then
            DOSNAME=$(prepare_file "$HITECH_DOS/$LIBNAME")
            LINK_ARGS="$LINK_ARGS $DOSNAME"
        else
            LINK_ARGS="$LINK_ARGS $arg"
        fi
    elif [ -f "$arg" ]; then
        ORIG_DIR=$(dirname "$(realpath "$arg")")
        DOSNAME=$(prepare_file "$arg")
        LINK_ARGS="$LINK_ARGS $DOSNAME"
    else
        LINK_ARGS="$LINK_ARGS $arg"
    fi
done

# Run LINK
run_dosbox "LINK.EXE" $LINK_ARGS

# Retrieve output
if [ -n "$WRAPPER_VERBOSE" ]; then
    echo "[DOSBOX] Contents of workdir:" >&2
    ls -la "$WORKDIR" >&2
fi

# Copy the output file
EXIT_CODE=1
if [ -n "$OUTPUT" ]; then
    if [ -f "$WORKDIR/$OUTPUT_DOS" ]; then
        cp "$WORKDIR/$OUTPUT_DOS" "$OUTPUT"
        [ -n "$WRAPPER_VERBOSE" ] && echo "[DOSBOX] Retrieved: $OUTPUT" >&2
        EXIT_CODE=0
    else
        for ext in LNK OBJ; do
            ALTNAME="${OUTPUT_DOS%.*}.$ext"
            if [ -f "$WORKDIR/$ALTNAME" ]; then
                cp "$WORKDIR/$ALTNAME" "$OUTPUT"
                [ -n "$WRAPPER_VERBOSE" ] && echo "[DOSBOX] Retrieved: $OUTPUT (from $ALTNAME)" >&2
                EXIT_CODE=0
                break
            fi
        done
    fi
fi

exit $EXIT_CODE
