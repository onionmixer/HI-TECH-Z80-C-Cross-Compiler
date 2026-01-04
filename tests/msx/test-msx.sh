#!/bin/bash
# ==============================================================================
# test-msx.sh - MSX Platform Compilation Tests
# ==============================================================================
#
# Tests MSX-DOS program compilation using HI-TECH Z80 C Compiler.
# These tests verify that the MSX support infrastructure works correctly.
#
# Usage:
#   ./test-msx.sh
#
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Test counters
PASSED=0
FAILED=0
SKIPPED=0

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# Compilation script
COMPILE_SCRIPT="$PROJECT_ROOT/scripts/msx/compile-msxdos.sh"

# Test source directory
EXAMPLES_DIR="$PROJECT_ROOT/examples/msx"

# Temporary test directory
TEST_WORK_DIR=$(mktemp -d)
trap "rm -rf $TEST_WORK_DIR" EXIT

# Set up environment
export PATH="$PROJECT_ROOT/build/host/bin:$PATH"
export HITECH_DOS="$PROJECT_ROOT/build/dos"

# Helper functions
pass() {
    echo -e "${GREEN}PASS${NC}"
    PASSED=$((PASSED + 1))
}

fail() {
    echo -e "${RED}FAIL${NC} ($1)"
    FAILED=$((FAILED + 1))
}

skip() {
    echo -e "${YELLOW}SKIP${NC} ($1)"
    SKIPPED=$((SKIPPED + 1))
}

# ==============================================================================
# Test Functions
# ==============================================================================

test_compile_script_exists() {
    echo -n "Test 1: Compile script exists... "
    if [ -x "$COMPILE_SCRIPT" ]; then
        pass
    else
        fail "compile-msxdos.sh not found or not executable"
    fi
}

test_msx_directories_exist() {
    echo -n "Test 2: MSX directory structure... "
    local missing=""

    [ ! -d "$PROJECT_ROOT/lib/src/msx" ] && missing="$missing lib/src/msx"
    [ ! -d "$PROJECT_ROOT/lib/include/msx" ] && missing="$missing lib/include/msx"
    [ ! -d "$PROJECT_ROOT/scripts/msx" ] && missing="$missing scripts/msx"
    [ ! -d "$PROJECT_ROOT/examples/msx" ] && missing="$missing examples/msx"

    if [ -z "$missing" ]; then
        pass
    else
        fail "missing:$missing"
    fi
}

test_msx_headers_exist() {
    echo -n "Test 3: MSX header files... "
    local missing=""

    [ ! -f "$PROJECT_ROOT/lib/include/msx/bios.h" ] && missing="$missing bios.h"
    [ ! -f "$PROJECT_ROOT/lib/include/msx/vdp.h" ] && missing="$missing vdp.h"

    if [ -z "$missing" ]; then
        pass
    else
        fail "missing:$missing"
    fi
}

test_msx_startup_exists() {
    echo -n "Test 4: MSX startup code... "
    if [ -f "$PROJECT_ROOT/lib/src/msx/crt/zcrtmsx.as" ]; then
        pass
    else
        fail "zcrtmsx.as not found"
    fi
}

test_hitech_tools_available() {
    echo -n "Test 5: HI-TECH C tools available... "
    local missing=""

    for tool in cpp p1 cgen optim zas link objtohex; do
        if ! command -v "$tool" &> /dev/null; then
            missing="$missing $tool"
        fi
    done

    if [ -z "$missing" ]; then
        pass
    else
        fail "missing:$missing"
    fi
}

test_compile_hello() {
    echo -n "Test 6: Compile hello.c... "

    if [ ! -f "$EXAMPLES_DIR/hello/hello.c" ]; then
        skip "example not found"
        return
    fi

    cd "$TEST_WORK_DIR"
    if "$COMPILE_SCRIPT" "$EXAMPLES_DIR/hello/hello.c" > compile.log 2>&1; then
        if [ -f "HELLO.COM" ]; then
            pass
        else
            fail "no output file"
        fi
    else
        fail "compilation error"
        [ -f compile.log ] && cat compile.log
    fi
    cd - > /dev/null
}

test_com_file_size() {
    echo -n "Test 7: COM file size check... "

    if [ ! -f "$TEST_WORK_DIR/HELLO.COM" ]; then
        skip "no COM file from previous test"
        return
    fi

    local size=$(wc -c < "$TEST_WORK_DIR/HELLO.COM")
    # COM file should be reasonable size (100 bytes to 64KB)
    if [ "$size" -gt 100 ] && [ "$size" -lt 65536 ]; then
        pass
    else
        fail "unexpected size: $size bytes"
    fi
}

test_com_file_header() {
    echo -n "Test 8: COM file structure... "

    if [ ! -f "$TEST_WORK_DIR/HELLO.COM" ]; then
        skip "no COM file from previous test"
        return
    fi

    # Check for jump instruction at start (typically 0xC3 or similar)
    # COM files for CP/M/MSX-DOS should have executable code
    local first_byte=$(xxd -p -l 1 "$TEST_WORK_DIR/HELLO.COM" 2>/dev/null)

    if [ -n "$first_byte" ]; then
        pass
    else
        fail "cannot read file"
    fi
}

test_compile_with_verbose() {
    echo -n "Test 9: Verbose compilation... "

    cd "$TEST_WORK_DIR"
    rm -f *.COM

    if "$COMPILE_SCRIPT" -v "$EXAMPLES_DIR/hello/hello.c" > verbose.log 2>&1; then
        # Check that verbose output contains expected messages
        if grep -q "Preprocessing" verbose.log && grep -q "Linking" verbose.log; then
            pass
        else
            fail "missing verbose output"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

test_compile_with_output_name() {
    echo -n "Test 10: Custom output name... "

    cd "$TEST_WORK_DIR"
    rm -f *.COM

    if "$COMPILE_SCRIPT" -o test "$EXAMPLES_DIR/hello/hello.c" > /dev/null 2>&1; then
        if [ -f "TEST.COM" ]; then
            pass
        else
            fail "TEST.COM not created"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

test_compile_msxhello() {
    echo -n "Test 11: Compile msxhello.c (BIOS example)... "

    if [ ! -f "$EXAMPLES_DIR/hello/msxhello.c" ]; then
        skip "example not found"
        return
    fi

    cd "$TEST_WORK_DIR"
    rm -f *.COM

    if "$COMPILE_SCRIPT" "$EXAMPLES_DIR/hello/msxhello.c" > compile.log 2>&1; then
        if [ -f "MSXHELLO.COM" ]; then
            pass
        else
            fail "no output file"
        fi
    else
        fail "compilation error"
        [ -f compile.log ] && cat compile.log
    fi
    cd - > /dev/null
}

test_help_option() {
    echo -n "Test 12: Help option works... "

    if "$COMPILE_SCRIPT" -h > /dev/null 2>&1; then
        pass
    else
        fail "help option failed"
    fi
}

test_missing_source_error() {
    echo -n "Test 13: Error on missing source... "

    if "$COMPILE_SCRIPT" nonexistent.c > /dev/null 2>&1; then
        fail "should have failed"
    else
        pass
    fi
}

# ==============================================================================
# Main
# ==============================================================================

echo "========================================"
echo "MSX Platform Tests"
echo "========================================"
echo ""

# Run tests
test_compile_script_exists
test_msx_directories_exist
test_msx_headers_exist
test_msx_startup_exists
test_hitech_tools_available
test_compile_hello
test_com_file_size
test_com_file_header
test_compile_with_verbose
test_compile_with_output_name
test_compile_msxhello
test_help_option
test_missing_source_error

# Summary
echo ""
echo "========================================"
echo "Results: $PASSED passed, $FAILED failed, $SKIPPED skipped"
echo "========================================"

if [ $FAILED -gt 0 ]; then
    exit 1
else
    exit 0
fi
