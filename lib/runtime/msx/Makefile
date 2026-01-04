# ==============================================================================
# MSX Runtime Library Makefile
# ==============================================================================
#
# Builds MSX-specific runtime library and startup code.
# Does not modify any existing HI-TECH C files.
#
# Usage:
#   make              - Build all MSX runtime files
#   make crt          - Build CRT startup only
#   make lib          - Build MSX library only
#   make clean        - Remove built files
#   make test         - Run MSX tests
#
# ==============================================================================

# Directories
PROJECT_ROOT := $(shell cd ../../.. && pwd)
HITECH_DOS := $(PROJECT_ROOT)/build/dos
HITECH_BIN := $(PROJECT_ROOT)/build/host/bin
MSX_SRC := $(PROJECT_ROOT)/lib/src/msx
MSX_INC := $(PROJECT_ROOT)/lib/include/msx

# Source directories
CRT_SRC := $(MSX_SRC)/crt
BIOS_SRC := $(MSX_SRC)/bios
VDP_SRC := $(MSX_SRC)/vdp
PSG_SRC := $(MSX_SRC)/psg
SLOT_SRC := $(MSX_SRC)/slot
DOS_SRC := $(MSX_SRC)/dos

# Output
CRTMSX := zcrtmsx.obj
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

# Find source files
CRT_AS := $(wildcard $(CRT_SRC)/*.as)
BIOS_AS := $(wildcard $(BIOS_SRC)/*.as)
VDP_AS := $(wildcard $(VDP_SRC)/*.as)
VDP_C := $(wildcard $(VDP_SRC)/*.c)
PSG_AS := $(wildcard $(PSG_SRC)/*.as)
PSG_C := $(wildcard $(PSG_SRC)/*.c)

# Object files
CRT_OBJ := $(CRT_AS:.as=.obj)
BIOS_OBJ := $(BIOS_AS:.as=.obj)
VDP_OBJ := $(VDP_AS:.as=.obj) $(VDP_C:.c=.obj)
PSG_OBJ := $(PSG_AS:.as=.obj) $(PSG_C:.c=.obj)

# All library objects (excluding CRT)
LIB_OBJ := $(BIOS_OBJ) $(VDP_OBJ) $(PSG_OBJ)

# ==============================================================================
# Targets
# ==============================================================================

.PHONY: all crt lib clean test

all: crt lib

crt: $(CRTMSX)

lib: $(LIBMSX)

# Build CRT startup
$(CRTMSX): $(CRT_SRC)/zcrtmsx.as
	@echo "Building MSX-DOS CRT startup..."
	@$(ZAS) $< -o$@
	@echo "  Created: $@"

# Build MSX library (only if there are objects)
$(LIBMSX): $(LIB_OBJ)
ifneq ($(LIB_OBJ),)
	@echo "Building MSX library..."
	@$(LIBR) r $@ $^
	@echo "  Created: $@"
else
	@echo "No library objects to build (MSX library functions not yet implemented)"
	@touch $@
endif

# Assembly source -> object
%.obj: %.as
	@echo "  Assembling: $(notdir $<)"
	@$(ZAS) $< -o$@

# C source -> object (multi-step compilation)
%.obj: %.c
	@echo "  Compiling: $(notdir $<)"
	@$(CPP) -I$(MSX_INC) $< $*.i
	@$(P1) $*.i $*.p1
	@$(CGEN) $*.p1 $*.as
	@$(OPTIM) $*.as $*.opt
	@$(ZAS) $*.opt -o$@
	@rm -f $*.i $*.p1 $*.as $*.opt

clean:
	@echo "Cleaning MSX runtime files..."
	@rm -f $(CRTMSX) $(LIBMSX)
	@rm -f $(MSX_SRC)/*/*.obj
	@rm -f $(MSX_SRC)/*/*.i $(MSX_SRC)/*/*.p1
	@rm -f $(MSX_SRC)/*/*.as $(MSX_SRC)/*/*.opt
	@echo "  Done."

test:
	@echo "Running MSX tests..."
	@$(PROJECT_ROOT)/tests/msx/test-msx.sh

# ==============================================================================
# Info target
# ==============================================================================

.PHONY: info

info:
	@echo "MSX Runtime Build Configuration"
	@echo "================================"
	@echo "Project root: $(PROJECT_ROOT)"
	@echo "DOS tools:    $(HITECH_DOS)"
	@echo "Host bin:     $(HITECH_BIN)"
	@echo ""
	@echo "Source files:"
	@echo "  CRT:  $(CRT_AS)"
	@echo "  BIOS: $(BIOS_AS)"
	@echo "  VDP:  $(VDP_AS) $(VDP_C)"
	@echo "  PSG:  $(PSG_AS) $(PSG_C)"
	@echo ""
	@echo "Output files:"
	@echo "  CRT:  $(CRTMSX)"
	@echo "  LIB:  $(LIBMSX)"
