#!/bin/bash
# ==============================================================================
# Golden File Tests
# ==============================================================================
# Compares compilation output against known-good reference files
# Run with --update to regenerate golden files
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
UPDATE_MODE=0

# Check for update flag
if [ "$1" = "--update" ]; then
    UPDATE_MODE=1
    info "Running in UPDATE mode - regenerating golden files"
fi

# Golden files directory
GOLDEN_DIR="$SCRIPT_DIR/files"
mkdir -p "$GOLDEN_DIR"

# Create temp directory
WORKDIR=$(mktemp -d -t golden-test-XXXXXX)
trap 'rm -rf "$WORKDIR"' EXIT

cd "$WORKDIR"
echo "Working in: $WORKDIR"

# Copy required files
cp "$HITECH_DOS/ZCRTCPM.OBJ" . || { fail "Cannot copy ZCRTCPM.OBJ"; exit 1; }
cp "$HITECH_DOS/ZLIBC.LIB" . || { fail "Cannot copy ZLIBC.LIB"; exit 1; }

echo ""
echo "=============================================="
echo "Golden File Tests"
echo "=============================================="
echo ""

# ------------------------------------------------------------------------------
# Test program source
# ------------------------------------------------------------------------------
create_test_program() {
    cat > golden_test.c << 'EOF'
/* Golden test program - DO NOT MODIFY */
/* This program is used to verify consistent compilation */

int add(int a, int b) {
    return a + b;
}

int multiply(int a, int b) {
    int result = 0;
    while (b > 0) {
        result = result + a;
        b = b - 1;
    }
    return result;
}

int main(void) {
    int x, y, sum, prod;
    x = 5;
    y = 3;
    sum = add(x, y);
    prod = multiply(x, y);
    return sum - prod + 7;  /* Returns 0 if correct: 8 - 15 + 7 = 0 */
}
EOF
}

# ------------------------------------------------------------------------------
# Compare or update golden file
# ------------------------------------------------------------------------------
compare_golden() {
    local stage="$1"
    local file="$2"
    local golden_file="$GOLDEN_DIR/golden_test.$stage"

    TESTS=$((TESTS + 1))

    if [ $UPDATE_MODE -eq 1 ]; then
        cp "$file" "$golden_file"
        success "Updated golden file: $stage"
        return 0
    fi

    if [ ! -f "$golden_file" ]; then
        fail "Golden file missing: $golden_file (run with --update to create)"
        return 1
    fi

    # For binary files, use cmp
    # For text files, use diff (ignoring whitespace differences)
    case "$stage" in
        obj|lnk|com)
            if cmp -s "$file" "$golden_file"; then
                success "Binary match: $stage"
            else
                fail "Binary mismatch: $stage"
                echo "  Expected: $(wc -c < "$golden_file") bytes"
                echo "  Got:      $(wc -c < "$file") bytes"
            fi
            ;;
        *)
            # For text files, compare ignoring trailing whitespace
            if diff -q -Z "$file" "$golden_file" >/dev/null 2>&1; then
                success "Text match: $stage"
            else
                fail "Text mismatch: $stage"
                diff -u "$golden_file" "$file" | head -20 || true
            fi
            ;;
    esac
}

# ------------------------------------------------------------------------------
# Run compilation and compare each stage
# ------------------------------------------------------------------------------
run_golden_test() {
    info "Compiling test program through all stages..."

    create_test_program

    # Stage 1: Preprocessing
    info "Stage: Preprocessing (cpp)"
    cpp golden_test.c golden_test.i
    if [ ! -f golden_test.i ]; then
        fail "Preprocessing failed - no output file"
        ls -la
        return 1
    fi
    compare_golden "i" "golden_test.i"

    # Stage 2: Parsing
    info "Stage: Parsing (p1)"
    p1 golden_test.i golden_test.p1
    if [ ! -f golden_test.p1 ]; then
        fail "Parsing failed - no output file"
        return 1
    fi
    compare_golden "p1" "golden_test.p1"

    # Stage 3: Code generation
    info "Stage: Code generation (cgen)"
    cgen golden_test.p1 golden_test.as
    if [ ! -f golden_test.as ]; then
        fail "Code generation failed - no output file"
        return 1
    fi
    compare_golden "as" "golden_test.as"

    # Stage 4: Optimization
    info "Stage: Optimization (optim)"
    optim golden_test.as golden_test.opt
    if [ ! -f golden_test.opt ]; then
        fail "Optimization failed - no output file"
        return 1
    fi
    compare_golden "opt" "golden_test.opt"

    # Stage 5: Assembly
    info "Stage: Assembly (zas)"
    zas golden_test.opt -ogolden_test.obj
    if [ ! -f golden_test.obj ]; then
        fail "Assembly failed - no output file"
        return 1
    fi
    compare_golden "obj" "golden_test.obj"

    # Stage 6: Linking
    info "Stage: Linking (link)"
    link -Z -Ptext=0,data,bss -ogolden_test.lnk ZCRTCPM.OBJ golden_test.obj ZLIBC.LIB
    if [ ! -f golden_test.lnk ]; then
        fail "Linking failed - no output file"
        return 1
    fi
    compare_golden "lnk" "golden_test.lnk"

    # Stage 7: COM generation
    info "Stage: COM generation (objtohex)"
    objtohex -R -B100H golden_test.lnk golden_test.com
    if [ ! -f golden_test.com ] || [ ! -s golden_test.com ]; then
        fail "COM generation failed - no output file"
        return 1
    fi
    compare_golden "com" "golden_test.com"
}

# Run the test
run_golden_test

echo ""
echo "=============================================="
if [ $UPDATE_MODE -eq 1 ]; then
    echo -e "${GREEN}Golden files updated!${NC}"
    echo "Files in: $GOLDEN_DIR"
    ls -la "$GOLDEN_DIR"
elif [ $FAILURES -eq 0 ]; then
    echo -e "${GREEN}All $TESTS golden tests passed!${NC}"
else
    echo -e "${RED}$FAILURES of $TESTS tests failed${NC}"
    echo "Run with --update to regenerate golden files if changes are intentional"
fi
echo "=============================================="
echo ""

exit $FAILURES
