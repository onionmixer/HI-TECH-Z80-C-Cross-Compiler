#!/bin/bash
# ==============================================================================
# compile-msxdos.sh - Compile C source to MSX-DOS COM file
# ==============================================================================
#
# Uses HI-TECH Z80 C Compiler without modifying original files.
# This script provides an easy way to compile C programs for MSX-DOS.
#
# Usage:
#   compile-msxdos.sh [-f] [-v] [-o output] source.c [source2.c ...]
#
# Options:
#   -f, --float    Link floating point library
#   -v, --verbose  Verbose output
#   -o output      Output filename (default: first source name)
#   -h, --help     Show this help
#
# ==============================================================================

# Determine script and project directories
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Configuration
HITECH_DOS="${HITECH_DOS:-$PROJECT_ROOT/build/dos}"
HITECH_BIN="${HITBIN:-$PROJECT_ROOT/build/host/bin}"
MSX_LIB="$PROJECT_ROOT/lib/runtime/msx"
MSX_INC="$PROJECT_ROOT/lib/include/msx"
HITECH_INC="$PROJECT_ROOT/lib/include"

# Ensure tools are in PATH
export PATH="$HITECH_BIN:$PATH"

# Parse arguments
USE_FLOAT=0
VERBOSE=0
OUTPUT=""
SOURCES=()

show_help() {
    cat << 'EOF'
Usage: compile-msxdos.sh [OPTIONS] source.c [source2.c ...]

Compile C source files to MSX-DOS COM executable.

Options:
  -f, --float    Link floating point library (ZLIBF.LIB)
  -v, --verbose  Show compilation progress
  -o output      Output filename (default: first source name)
  -h, --help     Show this help message

Examples:
  compile-msxdos.sh hello.c                  # Creates HELLO.COM
  compile-msxdos.sh -o game main.c gfx.c     # Creates GAME.COM
  compile-msxdos.sh -f -v calc.c             # With float support, verbose

The output COM file can be run on:
  - MSX-DOS 1.x or 2.x
  - openMSX emulator
  - WebMSX emulator
  - Real MSX hardware with MSX-DOS

EOF
}

while [[ $# -gt 0 ]]; do
    case $1 in
        -f|--float)
            USE_FLOAT=1
            shift
            ;;
        -v|--verbose)
            VERBOSE=1
            shift
            ;;
        -o)
            if [ -z "$2" ]; then
                echo "Error: -o requires an argument"
                exit 1
            fi
            OUTPUT="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        -*)
            echo "Error: Unknown option: $1"
            echo "Use -h for help"
            exit 1
            ;;
        *)
            SOURCES+=("$1")
            shift
            ;;
    esac
done

# Check for source files
if [ ${#SOURCES[@]} -eq 0 ]; then
    echo "Error: No source files specified"
    echo "Use -h for help"
    exit 1
fi

# Verify source files exist
for src in "${SOURCES[@]}"; do
    if [ ! -f "$src" ]; then
        echo "Error: Source file not found: $src"
        exit 1
    fi
done

# Determine output name and full path
ORIG_DIR="$(pwd)"
if [ -z "$OUTPUT" ]; then
    OUTPUT=$(basename "${SOURCES[0]}" .c)
fi
OUTPUT_UPPER=$(echo "$OUTPUT" | tr '[:lower:]' '[:upper:]')
OUTPUT_PATH="$ORIG_DIR/$OUTPUT_UPPER.COM"

# Check for required tools
for tool in cpp p1 cgen optim zas link objtohex; do
    if ! command -v "$tool" &> /dev/null; then
        echo "Error: Required tool not found: $tool"
        echo "Please ensure HI-TECH C is properly installed"
        echo "Try: source $PROJECT_ROOT/env/hitech-env.sh"
        exit 1
    fi
done

[ $VERBOSE -eq 1 ] && echo "Compiling for MSX-DOS: ${SOURCES[*]} -> $OUTPUT_UPPER.COM"

# Create temporary directory for intermediate files
WORK_DIR=$(mktemp -d)
trap "rm -rf $WORK_DIR" EXIT

# Compile each source file
OBJECTS=()
compile_failed=0

for src in "${SOURCES[@]}"; do
    name=$(basename "$src" .c)
    src_abs=$(realpath "$src")

    [ $VERBOSE -eq 1 ] && echo "  [$name] Preprocessing..."
    if ! cpp -I"$HITECH_INC" -I"$MSX_INC" "$src_abs" "$WORK_DIR/$name.i" 2>&1; then
        echo "Error: Preprocessing failed for $src"
        compile_failed=1
        break
    fi

    [ $VERBOSE -eq 1 ] && echo "  [$name] Parsing..."
    if ! p1 "$WORK_DIR/$name.i" "$WORK_DIR/$name.p1" 2>&1; then
        echo "Error: Parsing failed for $src"
        compile_failed=1
        break
    fi

    [ $VERBOSE -eq 1 ] && echo "  [$name] Code generation..."
    if ! cgen "$WORK_DIR/$name.p1" "$WORK_DIR/$name.as" 2>&1; then
        echo "Error: Code generation failed for $src"
        compile_failed=1
        break
    fi

    [ $VERBOSE -eq 1 ] && echo "  [$name] Optimization..."
    if ! optim "$WORK_DIR/$name.as" "$WORK_DIR/$name.opt" 2>&1; then
        echo "Error: Optimization failed for $src"
        compile_failed=1
        break
    fi

    [ $VERBOSE -eq 1 ] && echo "  [$name] Assembly..."
    if ! zas "$WORK_DIR/$name.opt" -o"$WORK_DIR/$name.obj" 2>&1; then
        echo "Error: Assembly failed for $src"
        compile_failed=1
        break
    fi

    OBJECTS+=("$WORK_DIR/$name.obj")
done

if [ $compile_failed -eq 1 ]; then
    exit 1
fi

# Select CRT startup
# Priority: MSX CRT > CP/M CRT
if [ -f "$MSX_LIB/zcrtmsx.obj" ]; then
    CRT="$MSX_LIB/zcrtmsx.obj"
    [ $VERBOSE -eq 1 ] && echo "  Using MSX-DOS CRT startup"
elif [ -f "$HITECH_DOS/ZCRTCPM.OBJ" ]; then
    CRT="$HITECH_DOS/ZCRTCPM.OBJ"
    [ $VERBOSE -eq 1 ] && echo "  Note: Using CP/M CRT (MSX CRT not built yet)"
else
    echo "Error: No CRT startup file found"
    echo "Please run 'make msx' to build MSX runtime, or ensure ZCRTCPM.OBJ exists"
    exit 1
fi

# Build library list
LIBS=""

# MSX-specific library (if exists)
if [ -f "$MSX_LIB/libmsx.lib" ]; then
    LIBS="$LIBS $MSX_LIB/libmsx.lib"
fi

# Floating point library (before ZLIBC for correct link order)
if [ $USE_FLOAT -eq 1 ]; then
    if [ -f "$HITECH_DOS/ZLIBF.LIB" ]; then
        LIBS="$LIBS $HITECH_DOS/ZLIBF.LIB"
        [ $VERBOSE -eq 1 ] && echo "  Including floating point library"
    else
        echo "Warning: Floating point library not found"
    fi
fi

# Standard C library
if [ -f "$HITECH_DOS/ZLIBC.LIB" ]; then
    LIBS="$LIBS $HITECH_DOS/ZLIBC.LIB"
else
    echo "Error: Standard C library not found: $HITECH_DOS/ZLIBC.LIB"
    exit 1
fi

# Link
[ $VERBOSE -eq 1 ] && echo "  Linking..."
if ! link -Z -Ptext=0,data,bss -o"$WORK_DIR/$OUTPUT.lnk" "$CRT" ${OBJECTS[*]} $LIBS 2>&1; then
    echo "Error: Linking failed"
    exit 1
fi

# Generate COM file (load address 0x100 for MSX-DOS)
[ $VERBOSE -eq 1 ] && echo "  Generating COM file..."
if ! objtohex -R -B100H "$WORK_DIR/$OUTPUT.lnk" "$OUTPUT_PATH" 2>&1; then
    echo "Error: COM file generation failed"
    exit 1
fi

# Show result
SIZE=$(wc -c < "$OUTPUT_PATH")
echo "Created: $OUTPUT_UPPER.COM ($SIZE bytes)"

if [ $VERBOSE -eq 1 ]; then
    echo ""
    echo "To test with openMSX:"
    echo "  openmsx -diska . -machine msx2"
    echo ""
fi

exit 0
