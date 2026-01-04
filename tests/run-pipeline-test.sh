#!/bin/bash
# ==============================================================================
# HI-TECH Z80 C Compiler - Pipeline Test Script
# ==============================================================================
# Tests the full compilation pipeline with DOSBox wrappers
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

# Check prerequisites
info "Checking prerequisites..."
command -v dosbox &>/dev/null || fail "DOSBox not found"
[ -d "$HITECH_DOS" ] || fail "DOS tools not found at $HITECH_DOS"
[ -x "$PROJECT_ROOT/build/host/bin/cpp" ] || fail "Wrappers not built"
success "Prerequisites OK"

# Create temp directory
WORKDIR=$(mktemp -d -t hitech-test-XXXXXX)
trap 'rm -rf "$WORKDIR"' EXIT

cd "$WORKDIR"

# Test program
cat > test.c << 'CEOF'
int add(int a, int b) { return a + b; }
int main(void) {
    int result = add(3, 4);
    return result - 7;  /* Returns 0 if successful */
}
CEOF

echo ""
echo "=============================================="
echo "Testing HI-TECH Z80 C Compilation Pipeline"
echo "=============================================="
echo ""

# Step 1: Preprocess
info "Step 1: Preprocessing (cpp)..."
cpp test.c test.i || fail "Preprocessing failed"
[ -f test.i ] && [ -s test.i ] || fail "test.i not created"
success "Preprocessing OK ($(wc -c < test.i) bytes)"

# Step 2: Parser (P1)
info "Step 2: Parsing (p1)..."
p1 test.i test.p1 || fail "Parsing failed"
[ -f test.p1 ] && [ -s test.p1 ] || fail "test.p1 not created"
success "Parsing OK ($(wc -c < test.p1) bytes)"

# Step 3: Code Generation (CGEN)
info "Step 3: Code generation (cgen)..."
cgen test.p1 test.as || fail "Code generation failed"
[ -f test.as ] && [ -s test.as ] || fail "test.as not created"
success "Code generation OK ($(wc -c < test.as) bytes)"

# Step 4: Optimization (OPTIM)
info "Step 4: Optimization (optim)..."
optim test.as test.opt || fail "Optimization failed"
[ -f test.opt ] && [ -s test.opt ] || fail "test.opt not created"
success "Optimization OK ($(wc -c < test.opt) bytes)"

# Step 5: Assembly (ZAS)
info "Step 5: Assembly (zas)..."
zas test.opt -otest.obj || fail "Assembly failed"
[ -f test.obj ] && [ -s test.obj ] || fail "test.obj not created"
success "Assembly OK ($(wc -c < test.obj) bytes)"

# Step 6: Linking (LINK)
info "Step 6: Linking (link)..."
cp "$HITECH_DOS/ZCRTCPM.OBJ" .
cp "$HITECH_DOS/ZLIBC.LIB" .
link -Z -Ptext=0,data,bss -otest.lnk ZCRTCPM.OBJ test.obj ZLIBC.LIB || fail "Linking failed"
[ -f test.lnk ] && [ -s test.lnk ] || fail "test.lnk not created"
success "Linking OK ($(wc -c < test.lnk) bytes)"

# Step 7: Convert to COM (OBJTOHEX)
info "Step 7: Converting to COM (objtohex)..."
objtohex -R -B100H test.lnk test.com || fail "OBJTOHEX failed"
[ -f test.com ] && [ -s test.com ] || fail "test.com not created"
success "COM generation OK ($(wc -c < test.com) bytes)"

echo ""
echo "=============================================="
echo -e "${GREEN}All pipeline tests passed!${NC}"
echo "=============================================="
echo ""
echo "Generated files:"
ls -la test.*
echo ""
echo "TEST.COM file (CP/M executable):"
file test.com
hexdump -C test.com | head -5
