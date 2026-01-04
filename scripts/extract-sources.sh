#!/bin/bash
# ==============================================================================
# Extract library sources from .HUF files using DEHUFF.EXE via DOSBox
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Create temp working directory
WORKDIR=$(mktemp -d -t dehuff-XXXXXX)
trap 'rm -rf "$WORKDIR"' EXIT

echo "Extracting library sources from .HUF files..."
echo ""

# Copy needed files to workdir
cp "$PROJECT_ROOT/diskA/HITECH/DEHUFF.EXE" "$WORKDIR/"
cp "$PROJECT_ROOT/diskB/SOURCES/"*.HUF "$WORKDIR/"

# Create output directories
mkdir -p "$PROJECT_ROOT/lib/src/cpm"
mkdir -p "$PROJECT_ROOT/lib/src/gen"
mkdir -p "$PROJECT_ROOT/lib/src/stdio"
mkdir -p "$PROJECT_ROOT/lib/src/float"
mkdir -p "$PROJECT_ROOT/lib/src/romstdio"

# Create subdirectories in workdir for extraction
mkdir -p "$WORKDIR/CPM"
mkdir -p "$WORKDIR/GEN"
mkdir -p "$WORKDIR/STDIO"
mkdir -p "$WORKDIR/FLOAT"
mkdir -p "$WORKDIR/ROMSTDIO"

# Create DOSBox config - extract each HUF file into its subdirectory
cat > "$WORKDIR/dosbox.conf" << CONFEOF
[sdl]
output=surface
fullscreen=false
[cpu]
cycles=max
[mixer]
nosound=true
[autoexec]
@echo off
mount C "$WORKDIR" -freesize 100
C:
cd CPM
echo Extracting CPM.HUF...
C:\DEHUFF -x C:\CPM.HUF
cd \GEN
echo Extracting GEN.HUF...
C:\DEHUFF -x C:\GEN.HUF
cd \STDIO
echo Extracting STDIO.HUF...
C:\DEHUFF -x C:\STDIO.HUF
cd \FLOAT
echo Extracting FLOAT.HUF...
C:\DEHUFF -x C:\FLOAT.HUF
cd \ROMSTDIO
echo Extracting ROMSTDIO.HUF...
C:\DEHUFF -x C:\ROMSTDIO.HUF
echo Done.
exit
CONFEOF

# Run DOSBox
echo "Running DEHUFF.EXE via DOSBox..."
dosbox -conf "$WORKDIR/dosbox.conf" -noconsole >/dev/null 2>&1

echo ""
echo "Files extracted:"

# Copy extracted directories to lib/src
for subdir in CPM GEN STDIO FLOAT ROMSTDIO; do
    target=$(echo "$subdir" | tr '[:upper:]' '[:lower:]')
    count=0
    if [ -d "$WORKDIR/$subdir" ]; then
        for f in "$WORKDIR/$subdir"/*; do
            if [ -f "$f" ]; then
                # Convert filename to lowercase and fix line endings
                name=$(basename "$f" | tr '[:upper:]' '[:lower:]')
                sed 's/\r$//' "$f" > "$PROJECT_ROOT/lib/src/$target/$name"
                count=$((count + 1))
            fi
        done
    fi
    echo "  $target/: $count files"
done

echo ""
echo "Source extraction complete!"
