#!/bin/bash
source "$(dirname "$0")/dosbox-common.sh"
check_dosbox && create_workdir
DOS_ARGS=""
for arg in "$@"; do
    if [ -f "$arg" ]; then
        DOS_ARGS="$DOS_ARGS $(prepare_input "$arg")"
    else
        DOS_ARGS="$DOS_ARGS $arg"
    fi
done
run_dos "OPTIM.EXE" $DOS_ARGS
