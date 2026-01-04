#!/bin/bash
# ==============================================================================
# HI-TECH Z80 C Compiler - Example Programs Test Script
# ==============================================================================
# Compiles the example programs from diskB/EXAMPLES
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Setup environment
export HITECH_DOS="$PROJECT_ROOT/build/dos"
export PATH="$PROJECT_ROOT/build/host/bin:$PATH"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

success() { echo -e "${GREEN}✓ $1${NC}"; }
fail() { echo -e "${RED}✗ $1${NC}"; exit 1; }
info() { echo -e "${YELLOW}→ $1${NC}"; }

EXAMPLES_DIR="$PROJECT_ROOT/diskB/EXAMPLES"

# Check prerequisites
[ -d "$EXAMPLES_DIR" ] || fail "Examples directory not found"

# Create temp directory
WORKDIR=$(mktemp -d -t hitech-examples-XXXXXX)
trap 'rm -rf "$WORKDIR"' EXIT

cd "$WORKDIR"

echo ""
echo "=============================================="
echo "Testing HI-TECH Z80 C Example Programs"
echo "=============================================="
echo ""

# Copy required files
cp "$HITECH_DOS/ZCRTCPM.OBJ" .
cp "$HITECH_DOS/ZLIBC.LIB" .
cp "$HITECH_DOS/ZLIBF.LIB" . 2>/dev/null || true

PASSED=0
FAILED=0

compile_example() {
    local src="$1"
    local name=$(basename "$src" .C | tr '[:upper:]' '[:lower:]')
    local needs_float="$2"

    info "Compiling $name..."

    # Copy source
    cp "$src" "$name.c"

    # Preprocess
    if ! cpp -I"$PROJECT_ROOT/lib/include" "$name.c" "$name.i" 2>/dev/null; then
        echo "  Preprocessing failed"
        return 1
    fi

    # Parse
    if ! p1 "$name.i" "$name.p1" 2>/dev/null; then
        echo "  Parsing failed"
        return 1
    fi

    # Code gen
    if ! cgen "$name.p1" "$name.as" 2>/dev/null; then
        echo "  Code generation failed"
        return 1
    fi

    # Optimize
    if ! optim "$name.as" "$name.opt" 2>/dev/null; then
        echo "  Optimization failed"
        return 1
    fi

    # Assemble
    if ! zas "$name.opt" -o"$name.obj" 2>/dev/null; then
        echo "  Assembly failed"
        return 1
    fi

    # Link (ZLIBF.LIB must come before ZLIBC.LIB for proper symbol resolution)
    if [ "$needs_float" = "yes" ]; then
        if ! link -Z -Ptext=0,data,bss -o"$name.lnk" ZCRTCPM.OBJ "$name.obj" ZLIBF.LIB ZLIBC.LIB 2>/dev/null; then
            echo "  Linking failed"
            return 1
        fi
    else
        if ! link -Z -Ptext=0,data,bss -o"$name.lnk" ZCRTCPM.OBJ "$name.obj" ZLIBC.LIB 2>/dev/null; then
            echo "  Linking failed"
            return 1
        fi
    fi

    # Convert to COM
    if ! objtohex -R -B100H "$name.lnk" "$name.com" 2>/dev/null; then
        echo "  COM generation failed"
        return 1
    fi

    [ -f "$name.com" ] && [ -s "$name.com" ] || return 1

    success "$name.com created ($(wc -c < "$name.com") bytes)"
    return 0
}

# Test each example
for example in "$EXAMPLES_DIR"/*.C; do
    name=$(basename "$example" .C)

    # FCALC needs floating point library
    if [ "$name" = "FCALC" ]; then
        needs_float="yes"
    else
        needs_float="no"
    fi

    if compile_example "$example" "$needs_float"; then
        PASSED=$((PASSED + 1))
    else
        echo -e "${RED}✗ $name failed${NC}"
        FAILED=$((FAILED + 1))
    fi
done

echo ""
echo "=============================================="
if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}All $PASSED example(s) compiled successfully!${NC}"
else
    echo -e "${YELLOW}Results: $PASSED passed, $FAILED failed${NC}"
fi
echo "=============================================="
echo ""

[ $FAILED -eq 0 ] || exit 1
