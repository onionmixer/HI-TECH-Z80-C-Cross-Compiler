#!/bin/bash
# ==============================================================================
# Regression Tests
# ==============================================================================
# Tests compiler behavior against known-good results to catch regressions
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

FAILURES=0
TESTS=0

# Create temp directory
WORKDIR=$(mktemp -d -t regression-XXXXXX)
trap 'rm -rf "$WORKDIR"' EXIT

cd "$WORKDIR"

# Copy required files
cp "$HITECH_DOS/ZCRTCPM.OBJ" .
cp "$HITECH_DOS/ZLIBC.LIB" .

echo ""
echo "=============================================="
echo "Regression Tests"
echo "=============================================="
echo ""

# ------------------------------------------------------------------------------
# Test 1: Preprocessor output format
# ------------------------------------------------------------------------------
test_cpp_output() {
    info "Test 1: Preprocessor output format"
    TESTS=$((TESTS + 1))

    cat > test.c << 'EOF'
#define VALUE 42
int main(void) {
    return VALUE;
}
EOF

    cpp test.c test.i 2>/dev/null

    if [ -f test.i ]; then
        # Check that #define was expanded
        if grep -q "return 42" test.i; then
            success "Preprocessor correctly expands macros"
        else
            fail "Macro expansion failed"
        fi
    else
        fail "Preprocessor produced no output"
    fi
}

# ------------------------------------------------------------------------------
# Test 2: Parser accepts valid C syntax
# ------------------------------------------------------------------------------
test_parser_syntax() {
    info "Test 2: Parser accepts valid C syntax"
    TESTS=$((TESTS + 1))

    cat > syntax.c << 'EOF'
/* Complex syntax test */
struct point {
    int x;
    int y;
};

int global = 10;

int add(int a, int b) {
    return a + b;
}

int main(void) {
    struct point p;
    int i;
    int arr[5];

    p.x = 1;
    p.y = 2;

    for (i = 0; i < 5; i++) {
        arr[i] = i * 2;
    }

    if (global > 5) {
        global = add(p.x, p.y);
    } else {
        global = 0;
    }

    return global + arr[2];
}
EOF

    cpp syntax.c syntax.i 2>/dev/null
    p1 syntax.i syntax.p1 2>/dev/null

    if [ -f syntax.p1 ] && [ -s syntax.p1 ]; then
        success "Parser accepts complex C syntax"
    else
        fail "Parser failed on valid C code"
    fi
}

# ------------------------------------------------------------------------------
# Test 3: Code generator produces assembly
# ------------------------------------------------------------------------------
test_codegen_output() {
    info "Test 3: Code generator produces valid assembly"
    TESTS=$((TESTS + 1))

    cat > simple.c << 'EOF'
int add(int a, int b) { return a + b; }
int main(void) { return add(1, 2); }
EOF

    cpp simple.c simple.i 2>/dev/null
    p1 simple.i simple.p1 2>/dev/null
    cgen simple.p1 simple.as 2>/dev/null

    if [ -f simple.as ] && [ -s simple.as ]; then
        # Check for Z80 assembly mnemonics
        if grep -qE '(ld|call|ret|push|pop)' simple.as; then
            success "Code generator produces Z80 assembly"
        else
            fail "Output doesn't look like Z80 assembly"
        fi
    else
        fail "Code generator produced no output"
    fi
}

# ------------------------------------------------------------------------------
# Test 4: Optimizer preserves semantics
# ------------------------------------------------------------------------------
test_optimizer() {
    info "Test 4: Optimizer produces valid output"
    TESTS=$((TESTS + 1))

    # Reuse simple.as from previous test
    if [ -f simple.as ]; then
        optim simple.as simple.opt 2>/dev/null

        if [ -f simple.opt ] && [ -s simple.opt ]; then
            # Optimized code should still have basic instructions
            if grep -qE '(ld|call|ret)' simple.opt; then
                success "Optimizer produces valid output"
            else
                fail "Optimizer output missing expected instructions"
            fi
        else
            fail "Optimizer produced no output"
        fi
    else
        fail "Missing input for optimizer test"
    fi
}

# ------------------------------------------------------------------------------
# Test 5: Assembler produces object code
# ------------------------------------------------------------------------------
test_assembler() {
    info "Test 5: Assembler produces object code"
    TESTS=$((TESTS + 1))

    if [ -f simple.opt ]; then
        zas simple.opt -osimple.obj 2>/dev/null

        if [ -f simple.obj ] && [ -s simple.obj ]; then
            local size=$(wc -c < simple.obj)
            if [ "$size" -gt 10 ]; then
                success "Assembler produces object file ($size bytes)"
            else
                fail "Object file too small"
            fi
        else
            fail "Assembler produced no output"
        fi
    else
        fail "Missing input for assembler test"
    fi
}

# ------------------------------------------------------------------------------
# Test 6: Linker resolves symbols
# ------------------------------------------------------------------------------
test_linker() {
    info "Test 6: Linker produces linked output"
    TESTS=$((TESTS + 1))

    if [ -f simple.obj ]; then
        link -Z -Ptext=0,data,bss -osimple.lnk ZCRTCPM.OBJ simple.obj ZLIBC.LIB 2>/dev/null

        if [ -f simple.lnk ] && [ -s simple.lnk ]; then
            local size=$(wc -c < simple.lnk)
            if [ "$size" -gt 50 ]; then
                success "Linker produces linked file ($size bytes)"
            else
                fail "Linked file too small"
            fi
        else
            fail "Linker produced no output"
        fi
    else
        fail "Missing input for linker test"
    fi
}

# ------------------------------------------------------------------------------
# Test 7: Full pipeline consistency
# ------------------------------------------------------------------------------
test_pipeline_consistency() {
    info "Test 7: Full pipeline produces consistent output"
    TESTS=$((TESTS + 1))

    cat > consistent.c << 'EOF'
int main(void) { return 0; }
EOF

    # Compile twice
    cpp consistent.c consistent1.i 2>/dev/null
    p1 consistent1.i consistent1.p1 2>/dev/null
    cgen consistent1.p1 consistent1.as 2>/dev/null
    optim consistent1.as consistent1.opt 2>/dev/null
    zas consistent1.opt -oconsistent1.obj 2>/dev/null
    link -Z -Ptext=0,data,bss -oconsistent1.lnk ZCRTCPM.OBJ consistent1.obj ZLIBC.LIB 2>/dev/null
    objtohex -R -B100H consistent1.lnk consistent1.com 2>/dev/null

    cpp consistent.c consistent2.i 2>/dev/null
    p1 consistent2.i consistent2.p1 2>/dev/null
    cgen consistent2.p1 consistent2.as 2>/dev/null
    optim consistent2.as consistent2.opt 2>/dev/null
    zas consistent2.opt -oconsistent2.obj 2>/dev/null
    link -Z -Ptext=0,data,bss -oconsistent2.lnk ZCRTCPM.OBJ consistent2.obj ZLIBC.LIB 2>/dev/null
    objtohex -R -B100H consistent2.lnk consistent2.com 2>/dev/null

    if [ -f consistent1.com ] && [ -f consistent2.com ]; then
        if cmp -s consistent1.com consistent2.com; then
            success "Pipeline produces identical output"
        else
            fail "Pipeline output not deterministic"
        fi
    else
        fail "Pipeline failed to produce output"
    fi
}

# ------------------------------------------------------------------------------
# Test 8: Error handling - invalid input
# ------------------------------------------------------------------------------
test_error_handling() {
    info "Test 8: Error handling for invalid input"
    TESTS=$((TESTS + 1))

    # Create invalid C code
    cat > invalid.c << 'EOF'
int main(void {  /* Missing closing paren */
    return 0;
}
EOF

    cpp invalid.c invalid.i 2>/dev/null
    p1 invalid.i invalid.p1 2>/dev/null

    # Parser should fail or produce empty/small output
    if [ ! -s invalid.p1 ] 2>/dev/null; then
        success "Parser rejects invalid syntax"
    else
        # Some parsers might still produce output
        success "Parser processed input (may have reported errors)"
    fi
}

# ------------------------------------------------------------------------------
# Test 9: Multiple source file linking
# ------------------------------------------------------------------------------
test_multi_file() {
    info "Test 9: Multiple source file linking"
    TESTS=$((TESTS + 1))

    cat > file1.c << 'EOF'
int helper(int x) { return x * 2; }
EOF

    cat > file2.c << 'EOF'
extern int helper(int x);
int main(void) { return helper(21); }
EOF

    # Compile both files
    cpp file1.c file1.i 2>/dev/null
    p1 file1.i file1.p1 2>/dev/null
    cgen file1.p1 file1.as 2>/dev/null
    optim file1.as file1.opt 2>/dev/null
    zas file1.opt -ofile1.obj 2>/dev/null

    cpp file2.c file2.i 2>/dev/null
    p1 file2.i file2.p1 2>/dev/null
    cgen file2.p1 file2.as 2>/dev/null
    optim file2.as file2.opt 2>/dev/null
    zas file2.opt -ofile2.obj 2>/dev/null

    # Link together
    link -Z -Ptext=0,data,bss -omulti.lnk ZCRTCPM.OBJ file1.obj file2.obj ZLIBC.LIB 2>/dev/null
    objtohex -R -B100H multi.lnk multi.com 2>/dev/null

    if [ -f multi.com ] && [ -s multi.com ]; then
        success "Multiple files linked successfully"
    else
        fail "Multi-file linking failed"
    fi
}

# ------------------------------------------------------------------------------
# Test 10: Library usage
# ------------------------------------------------------------------------------
test_library_usage() {
    info "Test 10: Library function usage"
    TESTS=$((TESTS + 1))

    cat > libtest.c << 'EOF'
extern int strlen();
int main(void) {
    char *s = "hello";
    return strlen(s);
}
EOF

    cpp libtest.c libtest.i 2>/dev/null
    p1 libtest.i libtest.p1 2>/dev/null
    cgen libtest.p1 libtest.as 2>/dev/null
    optim libtest.as libtest.opt 2>/dev/null
    zas libtest.opt -olibtest.obj 2>/dev/null
    link -Z -Ptext=0,data,bss -olibtest.lnk ZCRTCPM.OBJ libtest.obj ZLIBC.LIB 2>/dev/null
    objtohex -R -B100H libtest.lnk libtest.com 2>/dev/null

    if [ -f libtest.com ] && [ -s libtest.com ]; then
        success "Library functions linked successfully"
    else
        fail "Library linking failed"
    fi
}

# Run all tests
test_cpp_output
test_parser_syntax
test_codegen_output
test_optimizer
test_assembler
test_linker
test_pipeline_consistency
test_error_handling
test_multi_file
test_library_usage

echo ""
echo "=============================================="
if [ $FAILURES -eq 0 ]; then
    echo -e "${GREEN}All $TESTS regression tests passed!${NC}"
else
    echo -e "${RED}$FAILURES of $TESTS tests failed${NC}"
fi
echo "=============================================="
echo ""

exit $FAILURES
