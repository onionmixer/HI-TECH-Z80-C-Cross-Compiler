#!/bin/bash
# ==============================================================================
# CREF Wrapper - Cross Reference Generator
# ==============================================================================
# Runs CREF.EXE via DOSBox
# Usage: cref [options] input
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
CREF_ARGS=""
ORIG_DIR="."

for arg in "$@"; do
    if [ -f "$arg" ]; then
        ORIG_DIR=$(dirname "$arg")
        DOSNAME=$(prepare_file "$arg")
        CREF_ARGS="$CREF_ARGS $DOSNAME"
    else
        CREF_ARGS="$CREF_ARGS $arg"
    fi
done

# Run CREF
run_dosbox "CREF.EXE" $CREF_ARGS

# Retrieve output
for f in "$WORKDIR"/*.CRF "$WORKDIR"/*.crf "$WORKDIR"/*.LST "$WORKDIR"/*.lst; do
    if [ -f "$f" ]; then
        OUTNAME=$(basename "$f" | tr '[:upper:]' '[:lower:]')
        cp "$f" "$ORIG_DIR/$OUTNAME"
    fi
done
