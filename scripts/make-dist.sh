#!/bin/bash
# ==============================================================================
# HI-TECH Z80 C Compiler - Distribution Packaging Script
# ==============================================================================
# Creates source and binary distribution tarballs
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Version
VERSION="4.11-linux-1.0"
DIST_NAME="hitech-z80-$VERSION"

# Output directory
DIST_DIR="$PROJECT_ROOT/dist"
mkdir -p "$DIST_DIR"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info() { echo -e "${YELLOW}→ $1${NC}"; }
success() { echo -e "${GREEN}✓ $1${NC}"; }

# ==============================================================================
# Source Distribution
# ==============================================================================

make_source_dist() {
    info "Creating source distribution..."

    local SRCDIR="$DIST_DIR/$DIST_NAME-src"
    rm -rf "$SRCDIR"
    mkdir -p "$SRCDIR"

    # Copy essential files
    cp -r "$PROJECT_ROOT/configure" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/Makefile" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/README.md" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/LICENSE" "$SRCDIR/"

    # Config templates
    mkdir -p "$SRCDIR/config"
    cp "$PROJECT_ROOT/config/paths.mk.in" "$SRCDIR/config/" 2>/dev/null || true
    cp "$PROJECT_ROOT/config/config.h.in" "$SRCDIR/config/" 2>/dev/null || true

    # Source files
    cp -r "$PROJECT_ROOT/src" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/wrappers" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/scripts" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/tests" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/env" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/docs" "$SRCDIR/"

    # Original distribution files
    cp -r "$PROJECT_ROOT/diskA" "$SRCDIR/"
    cp -r "$PROJECT_ROOT/diskB" "$SRCDIR/"

    # Library directory structure
    mkdir -p "$SRCDIR/lib/runtime/cpm"
    mkdir -p "$SRCDIR/lib/runtime/gen"
    mkdir -p "$SRCDIR/lib/runtime/stdio"
    mkdir -p "$SRCDIR/lib/runtime/float"
    mkdir -p "$SRCDIR/lib/runtime/romstdio"
    mkdir -p "$SRCDIR/lib/include"
    mkdir -p "$SRCDIR/lib/src"

    # Copy Makefiles for runtime libraries
    cp "$PROJECT_ROOT/lib/runtime/cpm/Makefile" "$SRCDIR/lib/runtime/cpm/" 2>/dev/null || true
    cp "$PROJECT_ROOT/lib/runtime/gen/Makefile" "$SRCDIR/lib/runtime/gen/" 2>/dev/null || true
    cp "$PROJECT_ROOT/lib/runtime/stdio/Makefile" "$SRCDIR/lib/runtime/stdio/" 2>/dev/null || true
    cp "$PROJECT_ROOT/lib/runtime/float/Makefile" "$SRCDIR/lib/runtime/float/" 2>/dev/null || true

    # Copy extracted sources if available
    if [ -d "$PROJECT_ROOT/lib/src/cpm" ]; then
        cp -r "$PROJECT_ROOT/lib/src"/* "$SRCDIR/lib/src/"
    fi

    # Create tarball
    cd "$DIST_DIR"
    tar czf "$DIST_NAME-src.tar.gz" "$DIST_NAME-src"
    rm -rf "$SRCDIR"

    success "Created $DIST_DIR/$DIST_NAME-src.tar.gz"
}

# ==============================================================================
# Binary Distribution
# ==============================================================================

make_binary_dist() {
    info "Creating binary distribution..."

    # Check if built
    if [ ! -f "$PROJECT_ROOT/build/host/bin/zc" ]; then
        echo "Error: Project not built. Run 'make' first."
        exit 1
    fi

    local BINDIR="$DIST_DIR/$DIST_NAME-linux-x86_64"
    rm -rf "$BINDIR"
    mkdir -p "$BINDIR"

    # Directory structure
    mkdir -p "$BINDIR/bin"
    mkdir -p "$BINDIR/lib"
    mkdir -p "$BINDIR/include"
    mkdir -p "$BINDIR/dos"
    mkdir -p "$BINDIR/doc"

    # Host tools and wrappers
    cp "$PROJECT_ROOT/build/host/bin"/* "$BINDIR/bin/"

    # DOS executables
    cp "$PROJECT_ROOT/build/dos"/*.EXE "$BINDIR/dos/" 2>/dev/null || true

    # Libraries
    cp "$PROJECT_ROOT/lib/runtime/cpm/zlibcpm.lib" "$BINDIR/lib/" 2>/dev/null || true
    cp "$PROJECT_ROOT/lib/runtime/gen/zlibc.lib" "$BINDIR/lib/" 2>/dev/null || true
    cp "$PROJECT_ROOT/lib/runtime/stdio/zlibio.lib" "$BINDIR/lib/" 2>/dev/null || true
    cp "$PROJECT_ROOT/lib/runtime/float/zlibf.lib" "$BINDIR/lib/" 2>/dev/null || true
    cp "$PROJECT_ROOT/lib/runtime/cpm"/*.obj "$BINDIR/lib/" 2>/dev/null || true

    # Also include original libraries as fallback
    cp "$PROJECT_ROOT/build/dos"/*.LIB "$BINDIR/lib/" 2>/dev/null || true
    cp "$PROJECT_ROOT/build/dos"/*.OBJ "$BINDIR/lib/" 2>/dev/null || true

    # Headers
    cp "$PROJECT_ROOT/lib/include"/*.h "$BINDIR/include/" 2>/dev/null || true

    # Documentation
    cp "$PROJECT_ROOT/README.md" "$BINDIR/doc/"
    cp "$PROJECT_ROOT/LICENSE" "$BINDIR/doc/"
    cp "$PROJECT_ROOT/docs"/*.md "$BINDIR/doc/" 2>/dev/null || true

    # Environment script
    cp "$PROJECT_ROOT/env/hitech-env.sh" "$BINDIR/"

    # Create install script
    cat > "$BINDIR/install.sh" << 'INSTALL_EOF'
#!/bin/bash
# Quick install script for HI-TECH Z80 C Compiler

PREFIX="${1:-/usr/local/hitech}"

echo "Installing HI-TECH Z80 C Compiler to $PREFIX"

sudo mkdir -p "$PREFIX"
sudo cp -r bin lib include dos doc hitech-env.sh "$PREFIX/"
sudo chmod +x "$PREFIX/bin"/*

echo ""
echo "Installation complete!"
echo "Add this to your ~/.bashrc:"
echo "  source $PREFIX/hitech-env.sh"
INSTALL_EOF
    chmod +x "$BINDIR/install.sh"

    # Create tarball
    cd "$DIST_DIR"
    tar czf "$DIST_NAME-linux-x86_64.tar.gz" "$DIST_NAME-linux-x86_64"
    rm -rf "$BINDIR"

    success "Created $DIST_DIR/$DIST_NAME-linux-x86_64.tar.gz"
}

# ==============================================================================
# Main
# ==============================================================================

cd "$PROJECT_ROOT"

echo ""
echo "=============================================="
echo "HI-TECH Z80 C Compiler - Distribution Packager"
echo "=============================================="
echo ""

case "${1:-all}" in
    src|source)
        make_source_dist
        ;;
    bin|binary)
        make_binary_dist
        ;;
    all)
        make_source_dist
        make_binary_dist
        ;;
    *)
        echo "Usage: $0 [src|bin|all]"
        echo ""
        echo "  src  - Create source distribution"
        echo "  bin  - Create binary distribution"
        echo "  all  - Create both (default)"
        exit 1
        ;;
esac

echo ""
echo "Distribution files created in: $DIST_DIR"
ls -la "$DIST_DIR"/*.tar.gz 2>/dev/null || true
echo ""
