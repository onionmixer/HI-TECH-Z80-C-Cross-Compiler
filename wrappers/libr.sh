#!/bin/bash
# ==============================================================================
# LIBR Wrapper - Library Manager
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
LIBR_ARGS=""
ORIG_DIR="$(pwd)"
OUTPUT_LIB=""
OUTPUT_LIB_DOS=""

for arg in "$@"; do
    # Check for library FIRST (before -f check)
    if [[ "$arg" == *.lib ]] || [[ "$arg" == *.LIB ]]; then
        OUTPUT_LIB="$arg"
        OUTPUT_LIB_DOS=$(echo "$(basename "$arg")" | tr '[:lower:]' '[:upper:]')
        LIBR_ARGS="$LIBR_ARGS $OUTPUT_LIB_DOS"
        # If library exists, copy it to workdir
        if [ -f "$arg" ]; then
            cp "$arg" "$WORKDIR/$OUTPUT_LIB_DOS"
        fi
    elif [ -f "$arg" ]; then
        DOSNAME=$(prepare_file "$arg")
        LIBR_ARGS="$LIBR_ARGS $DOSNAME"
    else
        LIBR_ARGS="$LIBR_ARGS $arg"
    fi
done

# Run LIBR
run_dosbox "LIBR.EXE" $LIBR_ARGS

# Retrieve output library
if [ -n "$WRAPPER_VERBOSE" ]; then
    echo "[DOSBOX] Contents of workdir:" >&2
    ls -la "$WORKDIR" >&2
fi

# Copy the output library back
if [ -n "$OUTPUT_LIB" ] && [ -f "$WORKDIR/$OUTPUT_LIB_DOS" ]; then
    cp "$WORKDIR/$OUTPUT_LIB_DOS" "$ORIG_DIR/$OUTPUT_LIB"
    [ -n "$WRAPPER_VERBOSE" ] && echo "[DOSBOX] Retrieved: $OUTPUT_LIB" >&2
fi
