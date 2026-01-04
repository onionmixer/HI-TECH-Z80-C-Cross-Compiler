#!/bin/bash
# ==============================================================================
# CPP Wrapper - C Preprocessor
# ==============================================================================
# Runs CPP.EXE via DOSBox
# Usage: cpp [options] input.c output.i
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/dosbox-common.sh"

check_dosbox
create_workdir

# Process arguments
INPUT=""
OUTPUT=""
CPP_ARGS=""

for arg in "$@"; do
    if [ -z "$INPUT" ] && [ -f "$arg" ]; then
        INPUT="$arg"
        INPUT_DOS=$(prepare_file "$arg")
    elif [ -z "$OUTPUT" ] && [[ "$arg" != -* ]]; then
        OUTPUT="$arg"
        OUTPUT_DOS=$(to_dos_name "$OUTPUT")
    elif [[ "$arg" == -I* ]]; then
        # Include path - copy directory contents if exists
        INCPATH="${arg:2}"
        if [ -d "$INCPATH" ]; then
            # Copy header files to workdir
            for h in "$INCPATH"/*.h "$INCPATH"/*.H; do
                [ -f "$h" ] && prepare_file "$h" >/dev/null
            done
        fi
        # Use D: drive for includes
        CPP_ARGS="$CPP_ARGS -ID:\\"
    else
        CPP_ARGS="$CPP_ARGS $arg"
    fi
done

if [ -z "$INPUT" ]; then
    echo "Error: No input file specified" >&2
    exit 1
fi

# Run CPP
if [ -n "$OUTPUT_DOS" ]; then
    run_dosbox "CPP.EXE" $CPP_ARGS "$INPUT_DOS" "$OUTPUT_DOS"
else
    run_dosbox "CPP.EXE" $CPP_ARGS "$INPUT_DOS"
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
fi

# No output specified - check if dosbox ran successfully
exit 0
