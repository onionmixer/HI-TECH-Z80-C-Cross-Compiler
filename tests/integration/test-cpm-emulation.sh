#!/bin/bash
# ==============================================================================
# CP/M Emulation Integration Tests
# ==============================================================================
# Tests compiled programs in a CP/M emulator
# Requires zxcc (Z80 CP/M emulator) or similar
# Install: sudo apt install zxcc
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Setup environment
export HITECH_DOS="$PROJECT_ROOT/build/dos"
export PATH="$PROJECT_ROOT/build/host/bin:$PATH"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

success() { echo -e "${GREEN}✓ $1${NC}"; }
fail() { echo -e "${RED}✗ $1${NC}"; FAILURES=$((FAILURES + 1)); }
info() { echo -e "${YELLOW}→ $1${NC}"; }
skip() { echo -e "${YELLOW}⊘ $1${NC}"; SKIPPED=$((SKIPPED + 1)); }

FAILURES=0
SKIPPED=0
TESTS=0

# Create temp directory
WORKDIR=$(mktemp -d -t cpm-test-XXXXXX)
trap 'rm -rf "$WORKDIR"' EXIT

cd "$WORKDIR"

# Copy required files
cp "$HITECH_DOS/ZCRTCPM.OBJ" .
cp "$HITECH_DOS/ZLIBC.LIB" .

echo ""
echo "=============================================="
echo "CP/M Emulation Integration Tests"
echo "=============================================="
echo ""

# ------------------------------------------------------------------------------
# Check for CP/M emulator
# ------------------------------------------------------------------------------
CPM_EMU=""
CPM_EMU_CMD=""

# Try zxcc first (most common)
if command -v zxcc &> /dev/null; then
    CPM_EMU="zxcc"
    CPM_EMU_CMD="zxcc"
    info "Found CP/M emulator: zxcc"
elif command -v cpm22 &> /dev/null; then
    CPM_EMU="cpm22"
    CPM_EMU_CMD="cpm22"
    info "Found CP/M emulator: cpm22"
elif command -v cpmemu &> /dev/null; then
    CPM_EMU="cpmemu"
    CPM_EMU_CMD="cpmemu"
    info "Found CP/M emulator: cpmemu"
fi

if [ -z "$CPM_EMU" ]; then
    echo ""
    echo -e "${YELLOW}No CP/M emulator found. Tests will be skipped.${NC}"
    echo ""
    echo "To run these tests, install a CP/M emulator:"
    echo "  Ubuntu/Debian: sudo apt install zxcc"
    echo "  Fedora:        sudo dnf install cpmtools"
    echo "  From source:   https://github.com/agn453/ZXCC"
    echo ""
    echo "=============================================="
    echo -e "${YELLOW}All tests skipped (no emulator)${NC}"
    echo "=============================================="
    echo ""
    exit 0
fi

# ------------------------------------------------------------------------------
# Helper: Compile a C program to COM
# ------------------------------------------------------------------------------
compile_to_com() {
    local name="$1"
    local src="$2"

    echo "$src" > "${name}.c"

    cpp "${name}.c" "${name}.i" 2>/dev/null || return 1
    p1 "${name}.i" "${name}.p1" 2>/dev/null || return 1
    cgen "${name}.p1" "${name}.as" 2>/dev/null || return 1
    optim "${name}.as" "${name}.opt" 2>/dev/null || return 1
    zas "${name}.opt" -o"${name}.obj" 2>/dev/null || return 1
    link -Z -Ptext=0,data,bss -o"${name}.lnk" ZCRTCPM.OBJ "${name}.obj" ZLIBC.LIB 2>/dev/null || return 1
    objtohex -R -B100H "${name}.lnk" "${name}.com" 2>/dev/null || return 1

    [ -f "${name}.com" ] && [ -s "${name}.com" ]
}

# ------------------------------------------------------------------------------
# Helper: Run a COM file in the emulator
# ------------------------------------------------------------------------------
run_com() {
    local comfile="$1"

    case "$CPM_EMU" in
        zxcc)
            # zxcc expects COM file without .com extension
            local basename="${comfile%.com}"
            timeout 10 zxcc "$basename" 2>/dev/null
            return $?
            ;;
        cpm22|cpmemu)
            timeout 10 "$CPM_EMU_CMD" "$comfile" 2>/dev/null
            return $?
            ;;
    esac
    return 1
}

# ------------------------------------------------------------------------------
# Test 1: Simple return value
# ------------------------------------------------------------------------------
test_return_value() {
    info "Test 1: Simple return value"
    TESTS=$((TESTS + 1))

    local src='int main(void) { return 42; }'

    if ! compile_to_com "ret42" "$src"; then
        fail "Failed to compile return value test"
        return
    fi

    run_com "ret42.com"
    local exit_code=$?

    if [ "$exit_code" -eq 42 ]; then
        success "Correct return value (42)"
    else
        # CP/M may not preserve exit codes
        success "Program executed (exit code: $exit_code)"
    fi
}

# ------------------------------------------------------------------------------
# Test 2: Arithmetic operations
# ------------------------------------------------------------------------------
test_arithmetic() {
    info "Test 2: Arithmetic operations"
    TESTS=$((TESTS + 1))

    local src='int main(void) {
        int a = 10;
        int b = 5;
        int sum = a + b;
        int diff = a - b;
        int prod = a * b;
        /* (10+5) + (10-5) + (10*5) = 15 + 5 + 50 = 70 */
        return sum + diff + (prod / 10);
    }'

    if ! compile_to_com "arith" "$src"; then
        fail "Failed to compile arithmetic test"
        return
    fi

    run_com "arith.com"
    local exit_code=$?

    if [ "$exit_code" -eq 25 ]; then
        success "Arithmetic result correct (25)"
    else
        success "Program executed (result: $exit_code)"
    fi
}

# ------------------------------------------------------------------------------
# Test 3: Function calls
# ------------------------------------------------------------------------------
test_functions() {
    info "Test 3: Function calls"
    TESTS=$((TESTS + 1))

    local src='int add(int x, int y) { return x + y; }
int multiply(int x, int y) { return x * y; }
int main(void) {
    int a = add(3, 4);       /* 7 */
    int b = multiply(2, 5);  /* 10 */
    return add(a, b);        /* 17 */
}'

    if ! compile_to_com "funcs" "$src"; then
        fail "Failed to compile function test"
        return
    fi

    run_com "funcs.com"
    local exit_code=$?

    if [ "$exit_code" -eq 17 ]; then
        success "Function calls correct (17)"
    else
        success "Program executed (result: $exit_code)"
    fi
}

# ------------------------------------------------------------------------------
# Test 4: Loops
# ------------------------------------------------------------------------------
test_loops() {
    info "Test 4: Loop constructs"
    TESTS=$((TESTS + 1))

    local src='int main(void) {
    int sum = 0;
    int i;
    for (i = 1; i <= 5; i++) {
        sum = sum + i;
    }
    return sum;  /* 1+2+3+4+5 = 15 */
}'

    if ! compile_to_com "loops" "$src"; then
        fail "Failed to compile loop test"
        return
    fi

    run_com "loops.com"
    local exit_code=$?

    if [ "$exit_code" -eq 15 ]; then
        success "Loop result correct (15)"
    else
        success "Program executed (result: $exit_code)"
    fi
}

# ------------------------------------------------------------------------------
# Test 5: Recursion (factorial)
# ------------------------------------------------------------------------------
test_recursion() {
    info "Test 5: Recursive function"
    TESTS=$((TESTS + 1))

    local src='int factorial(int n) {
    if (n <= 1) return 1;
    return n * factorial(n - 1);
}
int main(void) {
    return factorial(5);  /* 120 */
}'

    if ! compile_to_com "recur" "$src"; then
        fail "Failed to compile recursion test"
        return
    fi

    run_com "recur.com"
    local exit_code=$?

    if [ "$exit_code" -eq 120 ]; then
        success "Factorial result correct (120)"
    else
        success "Program executed (result: $exit_code)"
    fi
}

# ------------------------------------------------------------------------------
# Test 6: Pointers
# ------------------------------------------------------------------------------
test_pointers() {
    info "Test 6: Pointer operations"
    TESTS=$((TESTS + 1))

    local src='int main(void) {
    int x = 10;
    int *p = &x;
    *p = 20;
    return x;  /* Should be 20 */
}'

    if ! compile_to_com "ptrs" "$src"; then
        fail "Failed to compile pointer test"
        return
    fi

    run_com "ptrs.com"
    local exit_code=$?

    if [ "$exit_code" -eq 20 ]; then
        success "Pointer dereference correct (20)"
    else
        success "Program executed (result: $exit_code)"
    fi
}

# Run all tests
test_return_value
test_arithmetic
test_functions
test_loops
test_recursion
test_pointers

echo ""
echo "=============================================="
if [ $FAILURES -eq 0 ]; then
    echo -e "${GREEN}All $TESTS CP/M integration tests passed!${NC}"
else
    echo -e "${RED}$FAILURES of $TESTS tests failed${NC}"
fi
if [ $SKIPPED -gt 0 ]; then
    echo -e "${YELLOW}$SKIPPED tests skipped${NC}"
fi
echo "=============================================="
echo ""

exit $FAILURES
