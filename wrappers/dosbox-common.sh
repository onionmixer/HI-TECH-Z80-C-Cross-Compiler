#!/bin/bash
# DOSBox wrapper common functions
# Auto-generated - do not edit

# Get DOS directory
HITECH_DOS="${HITECH_DOS:-${HITECH:-/usr/local/hitech}/dos}"

# Check DOSBox
check_dosbox() {
    if ! command -v dosbox &> /dev/null; then
        echo "Error: DOSBox not found. Please install dosbox." >&2
        exit 1
    fi
    # Check for xvfb-run (for headless operation)
    if command -v xvfb-run &> /dev/null; then
        DOSBOX_CMD="xvfb-run -a dosbox"
    else
        DOSBOX_CMD="dosbox"
    fi
}

# Create temp working directory
create_workdir() {
    WORKDIR=$(mktemp -d)
    trap "rm -rf $WORKDIR" EXIT
}

# Run DOSBox with command
run_dos() {
    local exe="$1"
    shift
    local args="$@"

    # Create DOSBox config
    local conf="$WORKDIR/dosbox.conf"
    cat > "$conf" << EOF
[sdl]
output=surface
fullscreen=false

[cpu]
cycles=max

[autoexec]
@echo off
mount C "$HITECH_DOS"
mount D "$WORKDIR"
D:
C:\\$exe $args
exit
EOF

    # Run DOSBox silently
    $DOSBOX_CMD -conf "$conf" -noconsole 2>/dev/null
}

# Copy input file to workdir, converting path
prepare_input() {
    local src="$1"
    local dst="$WORKDIR/$(basename "$src")"
    cp "$src" "$dst"
    echo "$(basename "$src")"
}

# Copy output file from workdir
retrieve_output() {
    local pattern="$1"
    local dst="$2"
    local src=$(ls "$WORKDIR"/$pattern 2>/dev/null | head -1)
    if [ -n "$src" ] && [ -f "$src" ]; then
        cp "$src" "$dst"
        return 0
    fi
    return 1
}
