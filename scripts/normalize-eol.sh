#!/bin/bash
# normalize-eol.sh - Convert CRLF to LF in source files
#
# Usage: ./scripts/normalize-eol.sh [--dry-run]
#
# This script converts DOS-style line endings (CRLF) to Unix-style (LF)
# for all source code files in the project.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
cd "$PROJECT_DIR"

DRY_RUN=0
if [ "$1" = "--dry-run" ]; then
    DRY_RUN=1
    echo "=== DRY RUN MODE - No files will be modified ==="
    echo ""
fi

# Source directories to process (excluding original disk images)
SOURCE_DIRS=(
    "cpm"
    "gen"
    "stdio"
    "float"
    "romstdio"
    "z80"
)

echo "=== Line Ending Normalization (CRLF -> LF) ==="
echo ""

TOTAL_FILES=0
CONVERTED_FILES=0

for dir in "${SOURCE_DIRS[@]}"; do
    if [ ! -d "$dir" ]; then
        echo "Skipping: $dir (not found)"
        continue
    fi

    echo "Processing: $dir/"

    # Find all source files and check for CRLF
    while IFS= read -r file; do
        [ -z "$file" ] && continue
        ((TOTAL_FILES++)) || true

        # Check if file has CRLF (contains carriage return)
        if grep -q $'\r' "$file" 2>/dev/null; then
            ((CONVERTED_FILES++)) || true

            if [ $DRY_RUN -eq 1 ]; then
                echo "  [would convert] $(basename "$file")"
            else
                sed -i 's/\r$//' "$file"
                echo "  [converted] $(basename "$file")"
            fi
        fi
    done < <(find "$dir" -maxdepth 1 -type f \( -name "*.c" -o -name "*.C" -o -name "*.h" -o -name "*.H" -o -name "*.as" -o -name "*.AS" \) 2>/dev/null)
done

echo ""
echo "=== Summary ==="
echo "Total files scanned: $TOTAL_FILES"
echo "Files with CRLF: $CONVERTED_FILES"

if [ $DRY_RUN -eq 1 ] && [ $CONVERTED_FILES -gt 0 ]; then
    echo ""
    echo "Run without --dry-run to actually convert files."
elif [ $CONVERTED_FILES -eq 0 ]; then
    echo "All files already have Unix line endings (LF)."
fi
