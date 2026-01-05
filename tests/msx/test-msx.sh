#!/bin/bash
# ==============================================================================
# test-msx.sh - MSX Platform Compilation Tests
# ==============================================================================
#
# Tests MSX-DOS and ROM program compilation using HI-TECH Z80 C Compiler.
# These tests verify that the MSX support infrastructure works correctly.
#
# Usage:
#   ./test-msx.sh           # Run all tests
#   ./test-msx.sh quick     # Run quick tests only
#   ./test-msx.sh compile   # Run compilation tests only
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
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Compilation scripts
COMPILE_DOS="$PROJECT_ROOT/scripts/msx/compile-msxdos.sh"
COMPILE_ROM="$PROJECT_ROOT/scripts/msx/compile-msxrom.sh"
MAKE_DISK="$PROJECT_ROOT/scripts/msx/make-disk.sh"

# Test directories
MSX_INC="$PROJECT_ROOT/lib/include/msx"
MSX_SRC="$PROJECT_ROOT/lib/src/msx"
EXAMPLES_DIR="$PROJECT_ROOT/examples/msx"

# Temporary test directory
TEST_WORK_DIR=$(mktemp -d)
trap "rm -rf $TEST_WORK_DIR" EXIT

# Set up environment
export PATH="$PROJECT_ROOT/build/host/bin:$PATH"
export HITECH_DOS="$PROJECT_ROOT/build/dos"

# Test mode (all, quick, compile)
TEST_MODE="${1:-all}"

# ==============================================================================
# Helper Functions
# ==============================================================================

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

section() {
    echo ""
    echo -e "${BLUE}--- $1 ---${NC}"
}

# ==============================================================================
# Infrastructure Tests
# ==============================================================================

test_compile_scripts_exist() {
    echo -n "Test: Compile scripts exist... "
    local missing=""

    [ ! -x "$COMPILE_DOS" ] && missing="$missing compile-msxdos.sh"
    [ ! -x "$COMPILE_ROM" ] && missing="$missing compile-msxrom.sh"
    [ ! -x "$MAKE_DISK" ] && missing="$missing make-disk.sh"

    if [ -z "$missing" ]; then
        pass
    else
        fail "missing:$missing"
    fi
}

test_msx_directories_exist() {
    echo -n "Test: MSX directory structure... "
    local missing=""

    [ ! -d "$MSX_SRC" ] && missing="$missing lib/src/msx"
    [ ! -d "$MSX_INC" ] && missing="$missing lib/include/msx"
    [ ! -d "$PROJECT_ROOT/scripts/msx" ] && missing="$missing scripts/msx"
    [ ! -d "$EXAMPLES_DIR" ] && missing="$missing examples/msx"

    if [ -z "$missing" ]; then
        pass
    else
        fail "missing:$missing"
    fi
}

test_msx_headers_exist() {
    echo -n "Test: MSX header files (9 headers)... "
    local count=0
    local expected_headers="bios.h vdp.h psg.h msxdos.h rom.h sprite.h slot.h system.h keycode.h"

    for header in $expected_headers; do
        if [ -f "$MSX_INC/$header" ]; then
            count=$((count + 1))
        fi
    done

    if [ $count -eq 9 ]; then
        pass
    else
        fail "found $count/9 headers"
    fi
}

test_msx_source_modules() {
    echo -n "Test: MSX source modules... "
    local missing=""

    [ ! -d "$MSX_SRC/crt" ] && missing="$missing crt"
    [ ! -d "$MSX_SRC/bios" ] && missing="$missing bios"
    [ ! -d "$MSX_SRC/vdp" ] && missing="$missing vdp"
    [ ! -d "$MSX_SRC/psg" ] && missing="$missing psg"
    [ ! -d "$MSX_SRC/slot" ] && missing="$missing slot"
    [ ! -d "$MSX_SRC/dos" ] && missing="$missing dos"

    if [ -z "$missing" ]; then
        pass
    else
        fail "missing:$missing"
    fi
}

test_crt_files_exist() {
    echo -n "Test: CRT startup files... "
    local count=0

    [ -f "$MSX_SRC/crt/zcrtmsx.as" ] && count=$((count + 1))
    [ -f "$MSX_SRC/crt/zcrtrom.as" ] && count=$((count + 1))
    [ -f "$MSX_SRC/crt/zcrtrom32.as" ] && count=$((count + 1))

    if [ $count -eq 3 ]; then
        pass
    else
        fail "found $count/3 CRT files"
    fi
}

test_hitech_tools_available() {
    echo -n "Test: HI-TECH C tools available... "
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

test_examples_exist() {
    echo -n "Test: Example programs... "
    local count=0

    [ -f "$EXAMPLES_DIR/hello/hello.c" ] && count=$((count + 1))
    [ -f "$EXAMPLES_DIR/graphics/sprite.c" ] && count=$((count + 1))
    [ -f "$EXAMPLES_DIR/graphics/screen2.c" ] && count=$((count + 1))
    [ -f "$EXAMPLES_DIR/sound/beep.c" ] && count=$((count + 1))
    [ -f "$EXAMPLES_DIR/sound/melody.c" ] && count=$((count + 1))

    if [ $count -ge 4 ]; then
        pass
    else
        fail "found $count/5 examples"
    fi
}

# ==============================================================================
# Compilation Tests (MSX-DOS)
# ==============================================================================

test_compile_hello() {
    echo -n "Test: Compile hello.c (MSX-DOS)... "

    if [ ! -f "$EXAMPLES_DIR/hello/hello.c" ]; then
        skip "example not found"
        return
    fi

    cd "$TEST_WORK_DIR"
    if "$COMPILE_DOS" "$EXAMPLES_DIR/hello/hello.c" > compile.log 2>&1; then
        if [ -f "HELLO.COM" ]; then
            pass
        else
            fail "no output file"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

test_compile_msxhello() {
    echo -n "Test: Compile msxhello.c (BIOS calls)... "

    if [ ! -f "$EXAMPLES_DIR/hello/msxhello.c" ]; then
        skip "example not found"
        return
    fi

    cd "$TEST_WORK_DIR"
    rm -f *.COM
    if "$COMPILE_DOS" "$EXAMPLES_DIR/hello/msxhello.c" > compile.log 2>&1; then
        if [ -f "MSXHELLO.COM" ]; then
            pass
        else
            fail "no output file"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

test_compile_sprite() {
    echo -n "Test: Compile sprite.c (VDP example)... "

    if [ ! -f "$EXAMPLES_DIR/graphics/sprite.c" ]; then
        skip "example not found"
        return
    fi

    cd "$TEST_WORK_DIR"
    rm -f *.COM
    if "$COMPILE_DOS" "$EXAMPLES_DIR/graphics/sprite.c" > compile.log 2>&1; then
        if [ -f "SPRITE.COM" ]; then
            pass
        else
            fail "no output file"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

test_compile_beep() {
    echo -n "Test: Compile beep.c (PSG example)... "

    if [ ! -f "$EXAMPLES_DIR/sound/beep.c" ]; then
        skip "example not found"
        return
    fi

    cd "$TEST_WORK_DIR"
    rm -f *.COM
    if "$COMPILE_DOS" "$EXAMPLES_DIR/sound/beep.c" > compile.log 2>&1; then
        if [ -f "BEEP.COM" ]; then
            pass
        else
            fail "no output file"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

# ==============================================================================
# Compilation Tests (ROM)
# ==============================================================================

test_compile_rom_16k() {
    echo -n "Test: Compile romhello.c (16KB ROM)... "

    # Use ROM-specific example (without printf/stdio)
    if [ ! -f "$EXAMPLES_DIR/hello/romhello.c" ]; then
        skip "romhello.c not found"
        return
    fi

    cd "$TEST_WORK_DIR"
    rm -f *.ROM
    if "$COMPILE_ROM" -16 "$EXAMPLES_DIR/hello/romhello.c" > compile.log 2>&1; then
        if [ -f "ROMHELLO.ROM" ]; then
            local size=$(wc -c < "ROMHELLO.ROM")
            if [ "$size" -eq 16384 ]; then
                pass
            else
                fail "wrong size: $size (expected 16384)"
            fi
        else
            fail "no output file"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

test_compile_rom_32k() {
    echo -n "Test: Compile romhello.c (32KB ROM)... "

    # Use ROM-specific example (without printf/stdio)
    if [ ! -f "$EXAMPLES_DIR/hello/romhello.c" ]; then
        skip "romhello.c not found"
        return
    fi

    cd "$TEST_WORK_DIR"
    # Don't remove 16K ROM file - needed for header signature test
    rm -f *32*.ROM
    if "$COMPILE_ROM" -32 -o romhello32 "$EXAMPLES_DIR/hello/romhello.c" > compile.log 2>&1; then
        if [ -f "ROMHELLO32.ROM" ]; then
            local size=$(wc -c < "ROMHELLO32.ROM")
            if [ "$size" -eq 32768 ]; then
                pass
            else
                fail "wrong size: $size (expected 32768)"
            fi
        else
            fail "no output file"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

test_rom_header_signature() {
    echo -n "Test: ROM header signature (AB)... "

    if [ ! -f "$TEST_WORK_DIR/ROMHELLO.ROM" ]; then
        skip "no ROM file"
        return
    fi

    local sig=$(xxd -l 2 -p "$TEST_WORK_DIR/ROMHELLO.ROM" 2>/dev/null)
    if [ "$sig" = "4142" ]; then
        pass
    else
        fail "signature: $sig (expected 4142)"
    fi
}

# ==============================================================================
# File Size and Structure Tests
# ==============================================================================

test_com_file_size() {
    echo -n "Test: COM file size check... "

    if [ ! -f "$TEST_WORK_DIR/HELLO.COM" ]; then
        skip "no COM file"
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

# ==============================================================================
# Script Option Tests
# ==============================================================================

test_help_option() {
    echo -n "Test: Help option works... "

    if "$COMPILE_DOS" -h > /dev/null 2>&1; then
        pass
    else
        fail "help option failed"
    fi
}

test_verbose_option() {
    echo -n "Test: Verbose compilation... "

    cd "$TEST_WORK_DIR"
    rm -f *.COM
    if "$COMPILE_DOS" -v "$EXAMPLES_DIR/hello/hello.c" > verbose.log 2>&1; then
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

test_output_name_option() {
    echo -n "Test: Custom output name... "

    cd "$TEST_WORK_DIR"
    rm -f *.COM
    if "$COMPILE_DOS" -o mytest "$EXAMPLES_DIR/hello/hello.c" > /dev/null 2>&1; then
        if [ -f "MYTEST.COM" ]; then
            pass
        else
            fail "MYTEST.COM not created"
        fi
    else
        fail "compilation error"
    fi
    cd - > /dev/null
}

test_missing_source_error() {
    echo -n "Test: Error on missing source... "

    if "$COMPILE_DOS" nonexistent.c > /dev/null 2>&1; then
        fail "should have failed"
    else
        pass
    fi
}

# ==============================================================================
# Header Content Tests
# ==============================================================================

test_header_contents() {
    echo -n "Test: Header file contents... "
    local errors=0

    # Check for key definitions in headers
    grep -q "void chput" "$MSX_INC/bios.h" 2>/dev/null || errors=$((errors + 1))
    grep -q "VDP_DATA" "$MSX_INC/vdp.h" 2>/dev/null || errors=$((errors + 1))
    grep -q "PSG_ADDR" "$MSX_INC/psg.h" 2>/dev/null || errors=$((errors + 1))
    grep -q "MAKE_SLOT" "$MSX_INC/slot.h" 2>/dev/null || errors=$((errors + 1))
    grep -q "PEEK" "$MSX_INC/system.h" 2>/dev/null || errors=$((errors + 1))
    grep -q "KEY_SPACE" "$MSX_INC/keycode.h" 2>/dev/null || errors=$((errors + 1))

    if [ $errors -eq 0 ]; then
        pass
    else
        fail "$errors headers missing key definitions"
    fi
}

# ==============================================================================
# Module Count Tests
# ==============================================================================

test_bios_module_count() {
    echo -n "Test: BIOS modules (>20 files)... "
    local count=$(ls -1 "$MSX_SRC/bios/"*.as 2>/dev/null | wc -l)

    if [ "$count" -ge 20 ]; then
        pass
    else
        fail "found $count files"
    fi
}

test_vdp_module_count() {
    echo -n "Test: VDP modules (>10 files)... "
    local count=$(ls -1 "$MSX_SRC/vdp/"*.as 2>/dev/null | wc -l)

    if [ "$count" -ge 10 ]; then
        pass
    else
        fail "found $count files"
    fi
}

test_psg_module_count() {
    echo -n "Test: PSG modules (>5 files)... "
    local count=$(ls -1 "$MSX_SRC/psg/"*.as 2>/dev/null | wc -l)

    if [ "$count" -ge 5 ]; then
        pass
    else
        fail "found $count files"
    fi
}

# ==============================================================================
# Main
# ==============================================================================

echo "========================================"
echo "MSX Platform Tests"
echo "========================================"
echo "Test mode: $TEST_MODE"

# Infrastructure tests (always run)
section "Infrastructure Tests"
test_compile_scripts_exist
test_msx_directories_exist
test_msx_headers_exist
test_msx_source_modules
test_crt_files_exist
test_hitech_tools_available
test_examples_exist

if [ "$TEST_MODE" = "quick" ]; then
    echo ""
    echo "Quick mode: skipping compilation tests"
else
    # Compilation tests
    section "MSX-DOS Compilation Tests"
    test_compile_hello
    test_com_file_size
    test_compile_msxhello
    test_compile_sprite
    test_compile_beep

    section "ROM Compilation Tests"
    test_compile_rom_16k
    test_compile_rom_32k
    test_rom_header_signature

    section "Script Option Tests"
    test_help_option
    test_verbose_option
    test_output_name_option
    test_missing_source_error
fi

# Content tests
section "Content Verification Tests"
test_header_contents
test_bios_module_count
test_vdp_module_count
test_psg_module_count

# Summary
echo ""
echo "========================================"
echo -e "Results: ${GREEN}$PASSED passed${NC}, ${RED}$FAILED failed${NC}, ${YELLOW}$SKIPPED skipped${NC}"
echo "========================================"

if [ $FAILED -gt 0 ]; then
    exit 1
else
    exit 0
fi
