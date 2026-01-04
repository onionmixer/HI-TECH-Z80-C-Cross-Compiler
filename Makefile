# ==============================================================================
# HI-TECH Z80 C Compiler for Linux - Root Makefile
# ==============================================================================
#
# Targets:
#   all         - Build everything (host tools + target libraries)
#   host        - Build host tools only
#   wrappers    - Build DOSBox wrapper scripts
#   target      - Build target libraries (requires host tools)
#   install     - Install to PREFIX
#   check       - Run all tests
#   clean       - Remove build artifacts
#   distclean   - Remove all generated files
#   help        - Show this help
#
# Variables:
#   PREFIX      - Installation prefix (default: /usr/local/hitech)
#   DESTDIR     - Staging directory for packaging
#   V=1         - Verbose output
#
# ==============================================================================

# Check if configured
ifeq ($(wildcard config/paths.mk),)
$(error Please run ./configure first)
endif

include config/paths.mk

# ==============================================================================
# Verbosity Control
# ==============================================================================

ifeq ($(V),1)
Q =
MAKEFLAGS += --no-print-directory
else
Q = @
MAKEFLAGS += -s --no-print-directory
endif

# ==============================================================================
# Phony Targets
# ==============================================================================

.PHONY: all host wrappers target install check clean distclean help dist
.PHONY: host-zc host-utils prepare-headers prepare-dos
.PHONY: test-all test-pipeline test-examples test-unit test-golden test-regression test-cpm

# ==============================================================================
# Default Target
# ==============================================================================

all: host wrappers prepare-dos prepare-headers target
	@echo ""
	@echo "Build complete!"
	@echo "Run 'make check' to test the compilation pipeline"
	@echo "Run 'make install' to install to $(PREFIX)"

# ==============================================================================
# Host Tools
# ==============================================================================

host: host-zc host-utils
	@echo "[HOST] All host tools built"

host-zc: $(HOST_BINDIR)/zc

$(HOST_BINDIR)/zc: src/host-tools/zc/zc.c config/config.h
	@echo "[CC] zc"
	@mkdir -p $(HOST_BINDIR)
	$(Q)$(HOST_CC) $(HOST_CFLAGS) -o $@ $<

host-utils:
	@echo "[HOST] Utilities (placeholder)"
	# TODO: Build enhuff, dehuff, etc.

# ==============================================================================
# DOSBox Wrappers
# ==============================================================================

WRAPPER_TOOLS = cpp p1 cgen optim zas link objtohex libr cref

wrappers: $(HOST_BINDIR)/dosbox-common.sh $(addprefix $(HOST_BINDIR)/,$(WRAPPER_TOOLS))
	@echo "[WRAP] All wrappers created"

$(HOST_BINDIR)/dosbox-common.sh: wrappers/dosbox-common.sh
	@echo "[WRAP] dosbox-common.sh"
	@mkdir -p $(HOST_BINDIR)
	$(Q)cp $< $@
	$(Q)chmod +x $@

$(HOST_BINDIR)/%: wrappers/%.sh $(HOST_BINDIR)/dosbox-common.sh
	@echo "[WRAP] $*"
	@mkdir -p $(HOST_BINDIR)
	$(Q)cp $< $@
	$(Q)chmod +x $@

# ==============================================================================
# Target Libraries (requires working toolchain)
# ==============================================================================

target: host wrappers prepare-headers prepare-dos
	@echo "[TARGET] Building target libraries..."
	$(Q)export HITECH_DOS="$(BUILDDIR)/dos" && $(MAKE) -C lib/runtime/cpm
	$(Q)export HITECH_DOS="$(BUILDDIR)/dos" && $(MAKE) -C lib/runtime/gen
	$(Q)export HITECH_DOS="$(BUILDDIR)/dos" && $(MAKE) -C lib/runtime/stdio
	$(Q)export HITECH_DOS="$(BUILDDIR)/dos" && $(MAKE) -C lib/runtime/float
	@echo "[TARGET] All target libraries built"

prepare-headers:
	@echo "[PREP] Preparing header files"
	@mkdir -p lib/include
	$(Q)for h in diskA/HITECH/*.H; do \
		name=$$(basename "$$h" | tr '[:upper:]' '[:lower:]'); \
		cp "$$h" "lib/include/$$name"; \
	done

# ==============================================================================
# Installation
# ==============================================================================

install: all prepare-dos
	@echo "[INSTALL] Installing to $(DESTDIR)$(PREFIX)"

	@# Create directories
	@mkdir -p $(DESTDIR)$(BINDIR)
	@mkdir -p $(DESTDIR)$(LIBDIR)
	@mkdir -p $(DESTDIR)$(INCDIR)
	@mkdir -p $(DESTDIR)$(DOCDIR)
	@mkdir -p $(DESTDIR)$(DOSDIR)

	@# Install host tools
	@echo "[INSTALL] Host tools"
	$(Q)install -m 755 $(HOST_BINDIR)/zc $(DESTDIR)$(BINDIR)/

	@# Install wrappers (for tools without native version)
	@echo "[INSTALL] Wrapper scripts"
	$(Q)install -m 755 $(HOST_BINDIR)/dosbox-common.sh $(DESTDIR)$(BINDIR)/
	$(Q)for tool in $(WRAPPER_TOOLS); do \
		if [ -f $(HOST_BINDIR)/$$tool ]; then \
			install -m 755 $(HOST_BINDIR)/$$tool $(DESTDIR)$(BINDIR)/; \
		fi; \
	done

	@# Install DOS executables (for wrappers)
	@echo "[INSTALL] DOS executables"
	$(Q)install -m 644 diskA/HITECH/*.EXE $(DESTDIR)$(DOSDIR)/ 2>/dev/null || true
	$(Q)install -m 644 diskB/HITECH/*.EXE $(DESTDIR)$(DOSDIR)/ 2>/dev/null || true

	@# Install headers
	@echo "[INSTALL] Header files"
	$(Q)for h in lib/include/*.h; do \
		install -m 644 "$$h" $(DESTDIR)$(INCDIR)/; \
	done

	@# Install rebuilt libraries and CRT objects
	@echo "[INSTALL] Libraries and runtime objects"
	$(Q)install -m 644 lib/runtime/cpm/zlibcpm.lib $(DESTDIR)$(LIBDIR)/ 2>/dev/null || true
	$(Q)install -m 644 lib/runtime/gen/zlibc.lib $(DESTDIR)$(LIBDIR)/ 2>/dev/null || true
	$(Q)install -m 644 lib/runtime/stdio/zlibio.lib $(DESTDIR)$(LIBDIR)/ 2>/dev/null || true
	$(Q)install -m 644 lib/runtime/float/zlibf.lib $(DESTDIR)$(LIBDIR)/ 2>/dev/null || true
	$(Q)install -m 644 lib/runtime/cpm/zcrt*.obj $(DESTDIR)$(LIBDIR)/ 2>/dev/null || true
	$(Q)install -m 644 lib/runtime/cpm/zdrtcpm.obj $(DESTDIR)$(LIBDIR)/ 2>/dev/null || true
	$(Q)install -m 644 lib/runtime/cpm/zrrtcpm.obj $(DESTDIR)$(LIBDIR)/ 2>/dev/null || true
	@# Also install original prebuilt objects as fallback
	$(Q)install -m 644 diskA/HITECH/*.OBJ $(DESTDIR)$(LIBDIR)/ 2>/dev/null || true

	@# Install documentation
	@echo "[INSTALL] Documentation"
	$(Q)install -m 644 README.md $(DESTDIR)$(DOCDIR)/
	$(Q)install -m 644 LICENSE $(DESTDIR)$(DOCDIR)/
	$(Q)install -m 644 docs/*.md $(DESTDIR)$(DOCDIR)/ 2>/dev/null || true

	@# Install environment script
	@echo "[INSTALL] Environment script"
	$(Q)install -m 644 env/hitech-env.sh $(DESTDIR)$(PREFIX)/

	@echo ""
	@echo "Installation complete!"
	@echo ""
	@echo "To use the compiler, run:"
	@echo "  source $(PREFIX)/hitech-env.sh"
	@echo ""

prepare-dos:
	@# Prepare DOS files for wrappers
	@echo "[PREP] DOS executables and libraries"
	@mkdir -p $(BUILDDIR)/dos
	$(Q)cp diskA/HITECH/*.EXE $(BUILDDIR)/dos/ 2>/dev/null || true
	$(Q)cp diskB/HITECH/*.EXE $(BUILDDIR)/dos/ 2>/dev/null || true
	$(Q)cp diskA/HITECH/*.OBJ $(BUILDDIR)/dos/ 2>/dev/null || true
	$(Q)cp diskB/HITECH/*.LIB $(BUILDDIR)/dos/ 2>/dev/null || true

# ==============================================================================
# Testing
# ==============================================================================

check: all test-pipeline test-examples
	@echo ""
	@echo "[TEST] All basic tests completed"

test-all: all test-pipeline test-examples test-unit test-golden test-regression test-cpm
	@echo ""
	@echo "[TEST] All tests completed"

test-pipeline: all
	@echo "[TEST] Running compilation pipeline test..."
	@if [ -f $(CURDIR)/tests/run-pipeline-test.sh ]; then \
		$(CURDIR)/tests/run-pipeline-test.sh; \
	else \
		echo "[TEST] Pipeline test not found"; \
	fi

test-examples: all
	@echo ""
	@echo "[TEST] Running example compilation tests..."
	@if [ -f $(CURDIR)/tests/run-examples-test.sh ]; then \
		$(CURDIR)/tests/run-examples-test.sh; \
	else \
		echo "[TEST] Examples test not found (optional)"; \
	fi

test-unit: all
	@echo ""
	@echo "[TEST] Running unit tests..."
	@if [ -f $(CURDIR)/tests/unit/test-libr.sh ]; then \
		$(CURDIR)/tests/unit/test-libr.sh; \
	fi
	@if [ -f $(CURDIR)/tests/unit/test-objtohex.sh ]; then \
		$(CURDIR)/tests/unit/test-objtohex.sh; \
	fi

test-golden: all
	@echo ""
	@echo "[TEST] Running golden file tests..."
	@if [ -f $(CURDIR)/tests/golden/test-golden.sh ]; then \
		$(CURDIR)/tests/golden/test-golden.sh; \
	else \
		echo "[TEST] Golden tests not found (optional)"; \
	fi

test-regression: all
	@echo ""
	@echo "[TEST] Running regression tests..."
	@if [ -f $(CURDIR)/tests/regression/test-regression.sh ]; then \
		$(CURDIR)/tests/regression/test-regression.sh; \
	else \
		echo "[TEST] Regression tests not found (optional)"; \
	fi

test-cpm: all
	@echo ""
	@echo "[TEST] Running CP/M emulation tests..."
	@if [ -f $(CURDIR)/tests/integration/test-cpm-emulation.sh ]; then \
		$(CURDIR)/tests/integration/test-cpm-emulation.sh; \
	else \
		echo "[TEST] CP/M tests not found (optional)"; \
	fi

# ==============================================================================
# Cleanup
# ==============================================================================

clean:
	@echo "[CLEAN] Removing build artifacts"
	$(Q)rm -rf $(BUILDDIR)
	$(Q)rm -f lib/include/*.h
	$(Q)$(MAKE) -C lib/runtime/cpm clean 2>/dev/null || true
	$(Q)$(MAKE) -C lib/runtime/gen clean 2>/dev/null || true
	$(Q)$(MAKE) -C lib/runtime/stdio clean 2>/dev/null || true
	$(Q)$(MAKE) -C lib/runtime/float clean 2>/dev/null || true

distclean: clean
	@echo "[CLEAN] Removing generated config files"
	$(Q)rm -f config/paths.mk
	$(Q)rm -f config/config.h

# ==============================================================================
# Distribution
# ==============================================================================

dist: all
	@echo "[DIST] Creating distribution tarballs..."
	$(Q)./scripts/make-dist.sh all

dist-src:
	@echo "[DIST] Creating source distribution..."
	$(Q)./scripts/make-dist.sh src

dist-bin: all
	@echo "[DIST] Creating binary distribution..."
	$(Q)./scripts/make-dist.sh bin

# ==============================================================================
# Help
# ==============================================================================

help:
	@echo ""
	@echo "HI-TECH Z80 C Compiler for Linux"
	@echo "================================="
	@echo ""
	@echo "Targets:"
	@echo "  all            - Build everything (default)"
	@echo "  host           - Build host tools only"
	@echo "  wrappers       - Build DOSBox wrapper scripts"
	@echo "  target         - Build target libraries"
	@echo "  install        - Install to PREFIX"
	@echo "  check          - Run basic tests (pipeline + examples)"
	@echo "  test-all       - Run all tests (comprehensive)"
	@echo "  test-pipeline  - Run pipeline test only"
	@echo "  test-examples  - Run example compilation tests"
	@echo "  test-unit      - Run unit tests (libr, objtohex)"
	@echo "  test-golden    - Run golden file comparison tests"
	@echo "  test-regression- Run regression tests"
	@echo "  test-cpm       - Run CP/M emulator tests (requires zxcc)"
	@echo "  dist           - Create distribution tarballs"
	@echo "  dist-src       - Create source tarball only"
	@echo "  dist-bin       - Create binary tarball only"
	@echo "  clean          - Remove build artifacts"
	@echo "  distclean      - Remove all generated files"
	@echo ""
	@echo "Variables:"
	@echo "  PREFIX=$(PREFIX)"
	@echo "  DESTDIR=$(DESTDIR)"
	@echo "  V=1 for verbose output"
	@echo ""
	@echo "Example:"
	@echo "  ./configure --prefix=/opt/hitech"
	@echo "  make"
	@echo "  make check"
	@echo "  make test-all      # For comprehensive testing"
	@echo "  sudo make install"
	@echo ""
