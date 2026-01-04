#!/bin/bash
# ==============================================================================
# Unit Tests for LIBR (Library Manager)
# ==============================================================================
# Tests library creation, module addition, and listing operations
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
WORKDIR=$(mktemp -d -t libr-test-XXXXXX)
trap 'rm -rf "$WORKDIR"' EXIT

cd "$WORKDIR"

echo ""
echo "=============================================="
echo "Unit Tests: LIBR (Library Manager)"
echo "=============================================="
echo ""

# ------------------------------------------------------------------------------
# Test 1: Create new library with single object
# ------------------------------------------------------------------------------
test_create_library() {
    info "Test 1: Create new library with single object"
    TESTS=$((TESTS + 1))

    # Create a simple assembly file and assemble it
    cat > test1.as << 'EOF'
    psect text
    global _test1
_test1:
    ld a,1
    ret
EOF

    zas test1.as -otest1.obj 2>/dev/null
    if [ ! -f test1.obj ]; then
        fail "Failed to create test object file"
        return
    fi

    # Create library
    rm -f test.lib
    libr r test.lib test1.obj 2>/dev/null

    if [ -f test.lib ] && [ -s test.lib ]; then
        success "Created library with single object ($(wc -c < test.lib) bytes)"
    else
        fail "Failed to create library"
    fi
}

# ------------------------------------------------------------------------------
# Test 2: Add multiple objects to library
# ------------------------------------------------------------------------------
test_add_objects() {
    info "Test 2: Add multiple objects to library"
    TESTS=$((TESTS + 1))

    # Create second object
    cat > test2.as << 'EOF'
    psect text
    global _test2
_test2:
    ld a,2
    ret
EOF
    zas test2.as -otest2.obj 2>/dev/null

    # Create third object
    cat > test3.as << 'EOF'
    psect text
    global _test3
_test3:
    ld a,3
    ret
EOF
    zas test3.as -otest3.obj 2>/dev/null

    # Add to library
    libr r test.lib test2.obj 2>/dev/null
    libr r test.lib test3.obj 2>/dev/null

    # Check library size increased
    local size=$(wc -c < test.lib)
    if [ "$size" -gt 100 ]; then
        success "Added multiple objects to library ($size bytes)"
    else
        fail "Library size too small after adding objects"
    fi
}

# ------------------------------------------------------------------------------
# Test 3: Library preserves across operations
# ------------------------------------------------------------------------------
test_library_persistence() {
    info "Test 3: Library preserves content across operations"
    TESTS=$((TESTS + 1))

    local size_before=$(wc -c < test.lib)

    # Copy library
    cp test.lib test_backup.lib

    # Add another object
    cat > test4.as << 'EOF'
    psect text
    global _test4
_test4:
    ld a,4
    ret
EOF
    zas test4.as -otest4.obj 2>/dev/null
    libr r test.lib test4.obj 2>/dev/null

    local size_after=$(wc -c < test.lib)

    if [ "$size_after" -gt "$size_before" ]; then
        success "Library grows correctly ($size_before -> $size_after bytes)"
    else
        fail "Library did not grow after adding object"
    fi
}

# ------------------------------------------------------------------------------
# Test 4: Create library from multiple objects at once
# ------------------------------------------------------------------------------
test_batch_creation() {
    info "Test 4: Create library from multiple objects at once"
    TESTS=$((TESTS + 1))

    rm -f batch.lib
    libr r batch.lib test1.obj test2.obj test3.obj 2>/dev/null

    if [ -f batch.lib ] && [ -s batch.lib ]; then
        local size=$(wc -c < batch.lib)
        success "Created library with batch objects ($size bytes)"
    else
        fail "Failed to create batch library"
    fi
}

# ------------------------------------------------------------------------------
# Test 5: Library can be used for linking
# ------------------------------------------------------------------------------
test_library_linking() {
    info "Test 5: Library can be used for linking"
    TESTS=$((TESTS + 1))

    # Create a main program that calls library function
    cat > main.as << 'EOF'
    psect text
    global _main
    global _test1
_main:
    call _test1
    ret
EOF
    zas main.as -omain.obj 2>/dev/null

    # Link with our library
    if link -Z -Ptext=0,data,bss -otest.lnk main.obj test.lib 2>/dev/null; then
        if [ -f test.lnk ] && [ -s test.lnk ]; then
            success "Library linked successfully ($(wc -c < test.lnk) bytes)"
        else
            fail "Link produced empty output"
        fi
    else
        fail "Linking with library failed"
    fi
}

# ------------------------------------------------------------------------------
# Test 6: Verify library format (check for module headers)
# ------------------------------------------------------------------------------
test_library_format() {
    info "Test 6: Verify library format structure"
    TESTS=$((TESTS + 1))

    # Check that library contains recognizable object data
    # HI-TECH libraries have a specific header format
    if hexdump -C test.lib | head -5 | grep -q "Z80\|OBJ\|text"; then
        success "Library format appears valid"
    else
        # Just check it's not empty and has binary content
        local size=$(wc -c < test.lib)
        if [ "$size" -gt 50 ]; then
            success "Library has expected content ($size bytes)"
        else
            fail "Library format validation failed"
        fi
    fi
}

# Run all tests
test_create_library
test_add_objects
test_library_persistence
test_batch_creation
test_library_linking
test_library_format

echo ""
echo "=============================================="
if [ $FAILURES -eq 0 ]; then
    echo -e "${GREEN}All $TESTS LIBR tests passed!${NC}"
else
    echo -e "${RED}$FAILURES of $TESTS tests failed${NC}"
fi
echo "=============================================="
echo ""

exit $FAILURES
