# ==============================================================================
# MSX Runtime Library Makefile
# ==============================================================================
#
# Builds MSX-specific runtime library and startup code.
# Does not modify any existing HI-TECH C files.
#
# Usage:
#   make              - Build all MSX runtime files
#   make crt          - Build all CRT startup files (DOS + ROM)
#   make lib          - Build MSX library only
#   make examples     - Build example programs
#   make clean        - Remove built files
#   make test         - Run MSX tests
#   make info         - Show build configuration
#
# ==============================================================================

# Directories
PROJECT_ROOT := $(shell cd ../../.. && pwd)
HITECH_DOS := $(PROJECT_ROOT)/build/dos
HITECH_BIN := $(PROJECT_ROOT)/build/host/bin
HITECH_INC := $(PROJECT_ROOT)/lib/include
MSX_SRC := $(PROJECT_ROOT)/lib/src/msx
MSX_INC := $(PROJECT_ROOT)/lib/include/msx
EXAMPLES_DIR := $(PROJECT_ROOT)/examples/msx

# Source directories
CRT_SRC := $(MSX_SRC)/crt
BIOS_SRC := $(MSX_SRC)/bios
VDP_SRC := $(MSX_SRC)/vdp
PSG_SRC := $(MSX_SRC)/psg
SLOT_SRC := $(MSX_SRC)/slot
DOS_SRC := $(MSX_SRC)/dos

# Output files
CRTMSX := zcrtmsx.obj
CRTROM := zcrtrom.obj
CRTROM32 := zcrtrom32.obj
LIBMSX := libmsx.lib

# Tools (via PATH or wrapper scripts)
export PATH := $(HITECH_BIN):$(PATH)
export HITECH_DOS := $(HITECH_DOS)

ZAS := zas
LIBR := libr
CPP := cpp
P1 := p1
CGEN := cgen
OPTIM := optim
LINK := link
OBJTOHEX := objtohex

# Find source files
CRT_AS := $(wildcard $(CRT_SRC)/*.as)
BIOS_AS := $(wildcard $(BIOS_SRC)/*.as)
VDP_AS := $(wildcard $(VDP_SRC)/*.as)
VDP_C := $(wildcard $(VDP_SRC)/*.c)
PSG_AS := $(wildcard $(PSG_SRC)/*.as)
PSG_C := $(wildcard $(PSG_SRC)/*.c)
SLOT_AS := $(wildcard $(SLOT_SRC)/*.as)
SLOT_C := $(wildcard $(SLOT_SRC)/*.c)
DOS_AS := $(wildcard $(DOS_SRC)/*.as)
DOS_C := $(wildcard $(DOS_SRC)/*.c)

# Object files
BIOS_OBJ := $(BIOS_AS:.as=.obj)
VDP_OBJ := $(VDP_AS:.as=.obj) $(VDP_C:.c=.obj)
PSG_OBJ := $(PSG_AS:.as=.obj) $(PSG_C:.c=.obj)
SLOT_OBJ := $(SLOT_AS:.as=.obj) $(SLOT_C:.c=.obj)
DOS_OBJ := $(DOS_AS:.as=.obj) $(DOS_C:.c=.obj)

# All library objects (excluding CRT files)
LIB_OBJ := $(BIOS_OBJ) $(VDP_OBJ) $(PSG_OBJ) $(SLOT_OBJ) $(DOS_OBJ)

# Example source files
EXAMPLE_HELLO := $(EXAMPLES_DIR)/hello/hello.c
EXAMPLE_SPRITE := $(EXAMPLES_DIR)/graphics/sprite.c
EXAMPLE_SCREEN2 := $(EXAMPLES_DIR)/graphics/screen2.c
EXAMPLE_BEEP := $(EXAMPLES_DIR)/sound/beep.c
EXAMPLE_MELODY := $(EXAMPLES_DIR)/sound/melody.c

# ==============================================================================
# Main Targets
# ==============================================================================

.PHONY: all crt lib clean test info examples

all: crt lib
	@echo ""
	@echo "MSX runtime build complete!"
	@echo "  CRT files: $(CRTMSX) $(CRTROM) $(CRTROM32)"
	@echo "  Library:   $(LIBMSX)"

# Build all CRT startup files
crt: $(CRTMSX) $(CRTROM) $(CRTROM32)

# Build MSX library
lib: $(LIBMSX)

# ==============================================================================
# CRT Startup Files
# ==============================================================================

# MSX-DOS CRT (loads at 0x0100)
$(CRTMSX): $(CRT_SRC)/zcrtmsx.as
	@echo "Building MSX-DOS CRT startup..."
	@$(ZAS) $< -o$@
	@echo "  Created: $@"

# 16KB ROM CRT (loads at 0x4000)
$(CRTROM): $(CRT_SRC)/zcrtrom.as
	@echo "Building 16KB ROM CRT startup..."
	@$(ZAS) $< -o$@
	@echo "  Created: $@"

# 32KB ROM CRT (loads at 0x4000)
$(CRTROM32): $(CRT_SRC)/zcrtrom32.as
	@echo "Building 32KB ROM CRT startup..."
	@$(ZAS) $< -o$@
	@echo "  Created: $@"

# ==============================================================================
# MSX Library
# ==============================================================================

$(LIBMSX): $(LIB_OBJ)
	@echo ""
	@echo "Building MSX library..."
	@echo "  BIOS modules: $(words $(BIOS_OBJ))"
	@echo "  VDP modules:  $(words $(VDP_OBJ))"
	@echo "  PSG modules:  $(words $(PSG_OBJ))"
	@echo "  SLOT modules: $(words $(SLOT_OBJ))"
	@echo "  DOS modules:  $(words $(DOS_OBJ))"
ifneq ($(LIB_OBJ),)
	@$(LIBR) r $@ $(BIOS_OBJ) 2>/dev/null || true
	@$(LIBR) r $@ $(VDP_OBJ) 2>/dev/null || true
	@$(LIBR) r $@ $(PSG_OBJ) 2>/dev/null || true
	@$(LIBR) r $@ $(SLOT_OBJ) 2>/dev/null || true
	@$(LIBR) r $@ $(DOS_OBJ) 2>/dev/null || true
	@echo "  Created: $@ ($(words $(LIB_OBJ)) modules)"
else
	@echo "  Warning: No library objects found"
	@touch $@
endif

# ==============================================================================
# Pattern Rules
# ==============================================================================

# Assembly source -> object
$(MSX_SRC)/%.obj: $(MSX_SRC)/%.as
	@echo "  Assembling: $(notdir $<)"
	@$(ZAS) $< -o$@

# C source -> object (multi-step compilation)
$(MSX_SRC)/%.obj: $(MSX_SRC)/%.c
	@echo "  Compiling: $(notdir $<)"
	@$(CPP) -I$(HITECH_INC) -I$(MSX_INC) $< $*.i
	@$(P1) $*.i $*.p1
	@$(CGEN) $*.p1 $*.as
	@$(OPTIM) $*.as $*.opt
	@$(ZAS) $*.opt -o$@
	@rm -f $*.i $*.p1 $*.as $*.opt

# ==============================================================================
# Examples
# ==============================================================================

.PHONY: examples example-hello example-sprite example-beep

examples: example-hello
	@echo ""
	@echo "Examples built successfully!"

example-hello: $(CRTMSX) $(LIBMSX)
	@echo "Building hello example..."
	@cd $(EXAMPLES_DIR)/hello && \
		$(PROJECT_ROOT)/scripts/msx/compile-msxdos.sh -v hello.c

# ==============================================================================
# Clean
# ==============================================================================

clean:
	@echo "Cleaning MSX runtime files..."
	@rm -f $(CRTMSX) $(CRTROM) $(CRTROM32) $(LIBMSX)
	@rm -f $(MSX_SRC)/*/*.obj
	@rm -f $(MSX_SRC)/*/*.i $(MSX_SRC)/*/*.p1
	@rm -f $(MSX_SRC)/*/*.opt
	@rm -f $(EXAMPLES_DIR)/*/*.COM $(EXAMPLES_DIR)/*/*.ROM
	@rm -f $(EXAMPLES_DIR)/*/*.obj $(EXAMPLES_DIR)/*/*.lnk
	@echo "  Done."

# ==============================================================================
# Test
# ==============================================================================

test: all
	@echo ""
	@echo "Running MSX tests..."
	@$(PROJECT_ROOT)/tests/msx/test-msx.sh

# ==============================================================================
# Info
# ==============================================================================

info:
	@echo "========================================"
	@echo "MSX Runtime Build Configuration"
	@echo "========================================"
	@echo ""
	@echo "Directories:"
	@echo "  Project root: $(PROJECT_ROOT)"
	@echo "  DOS tools:    $(HITECH_DOS)"
	@echo "  Host bin:     $(HITECH_BIN)"
	@echo "  MSX source:   $(MSX_SRC)"
	@echo "  MSX include:  $(MSX_INC)"
	@echo ""
	@echo "Source files found:"
	@echo "  CRT:  $(words $(CRT_AS)) files"
	@echo "  BIOS: $(words $(BIOS_AS)) files"
	@echo "  VDP:  $(words $(VDP_AS)) asm + $(words $(VDP_C)) C files"
	@echo "  PSG:  $(words $(PSG_AS)) asm + $(words $(PSG_C)) C files"
	@echo "  SLOT: $(words $(SLOT_AS)) asm + $(words $(SLOT_C)) C files"
	@echo "  DOS:  $(words $(DOS_AS)) asm + $(words $(DOS_C)) C files"
	@echo ""
	@echo "Output files:"
	@echo "  MSX-DOS CRT: $(CRTMSX)"
	@echo "  16KB ROM CRT: $(CRTROM)"
	@echo "  32KB ROM CRT: $(CRTROM32)"
	@echo "  Library:      $(LIBMSX)"
	@echo ""
	@echo "Total library modules: $(words $(LIB_OBJ))"
	@echo ""

# ==============================================================================
# Header Dependencies
# ==============================================================================

# MSX headers that source files depend on
MSX_HEADERS := $(wildcard $(MSX_INC)/*.h)

# Rebuild objects if headers change
$(BIOS_OBJ): $(MSX_HEADERS)
$(VDP_OBJ): $(MSX_HEADERS)
$(PSG_OBJ): $(MSX_HEADERS)
$(SLOT_OBJ): $(MSX_HEADERS)
$(DOS_OBJ): $(MSX_HEADERS)

# ==============================================================================
# Individual Module Builds (for debugging)
# ==============================================================================

.PHONY: bios vdp psg slot dos

bios: $(BIOS_OBJ)
	@echo "BIOS modules built: $(words $(BIOS_OBJ))"

vdp: $(VDP_OBJ)
	@echo "VDP modules built: $(words $(VDP_OBJ))"

psg: $(PSG_OBJ)
	@echo "PSG modules built: $(words $(PSG_OBJ))"

slot: $(SLOT_OBJ)
	@echo "SLOT modules built: $(words $(SLOT_OBJ))"

dos: $(DOS_OBJ)
	@echo "DOS modules built: $(words $(DOS_OBJ))"

# ==============================================================================
# Help
# ==============================================================================

.PHONY: help

help:
	@echo "MSX Runtime Library Makefile"
	@echo ""
	@echo "Usage: make [target]"
	@echo ""
	@echo "Main targets:"
	@echo "  all       - Build CRT files and library (default)"
	@echo "  crt       - Build CRT startup files only"
	@echo "  lib       - Build MSX library only"
	@echo "  examples  - Build example programs"
	@echo "  clean     - Remove all built files"
	@echo "  test      - Run test suite"
	@echo "  info      - Show build configuration"
	@echo "  help      - Show this help"
	@echo ""
	@echo "Module targets (for debugging):"
	@echo "  bios      - Build BIOS modules"
	@echo "  vdp       - Build VDP modules"
	@echo "  psg       - Build PSG modules"
	@echo "  slot      - Build SLOT modules"
	@echo "  dos       - Build DOS modules"
