# ==============================================================================
# General C Library Build (zlibc.lib)
# ==============================================================================

include ../../../config/paths.mk

SRCDIR = ../../src/gen
CPP = $(HOST_BINDIR)/cpp
P1 = $(HOST_BINDIR)/p1
CGEN = $(HOST_BINDIR)/cgen
OPTIM = $(HOST_BINDIR)/optim
AS = $(HOST_BINDIR)/zas
LIBR = $(HOST_BINDIR)/libr
INCDIR = ../../../lib/include

C_SRCS = atol.c blkcpy.c calloc.c ctype.c ctype_.c malloc.c memcmp.c \
         memcpy.c memset.c pnum.c qsort.c rand.c

AS_SRCS = abs.as allsh.as alrsh.as asallsh.as asalrsh.as asar.as asdiv.as \
          asladd.as asland.as asll.as asllrsh.as aslmul.as aslor.as aslr.as \
          aslsub.as aslxor.as asmod.as asmul.as atoi.as bitfield.as blkclr.as \
          bmove.as brelop.as csv.as frelop.as getsp.as idiv.as imul.as \
          index.as inout.as iregset.as isalpha.as isdigit.as islower.as \
          isspace.as isupper.as ladd.as land.as ldiv.as linc.as llrsh.as \
          lmul.as longjmp.as lor.as lrelop.as lsub.as lxor.as max.as rcsv.as \
          rindex.as sbrk.as shar.as shll.as shlr.as strcat.as strchr.as \
          strcmp.as strcpy.as strlen.as strncat.as strncmp.as strncpy.as \
          strrchr.as swap.as tolower.as toupper.as wrelop.as xtoi.as

C_OBJS = $(C_SRCS:.c=.obj)
AS_OBJS = $(AS_SRCS:.as=.obj)
OBJS = $(C_OBJS) $(AS_OBJS)

LIBRARY = zlibc.lib

.PHONY: all clean

all: $(LIBRARY)
	@echo "General C library built: $(LIBRARY)"

%.obj: $(SRCDIR)/%.c
	@echo "[CC] $<"
	@$(CPP) -I$(INCDIR) $< $*.i
	@$(P1) $*.i $*.p1
	@$(CGEN) $*.p1 $*.as
	@$(OPTIM) $*.as $*.opt
	@$(AS) $*.opt -o$@
	@rm -f $*.i $*.p1 $*.as $*.opt

%.obj: $(SRCDIR)/%.as
	@echo "[AS] $<"
	@$(AS) $< -o$@

# Build library by adding objects in small batches (DOS command line limit)
$(LIBRARY): $(OBJS)
	@echo "[LIBR] Creating $@"
	@rm -f $@
	@$(LIBR) r $@ abs.obj allsh.obj alrsh.obj asallsh.obj asalrsh.obj asar.obj
	@$(LIBR) r $@ asdiv.obj asladd.obj asland.obj asll.obj asllrsh.obj aslmul.obj
	@$(LIBR) r $@ aslor.obj aslr.obj aslsub.obj aslxor.obj asmod.obj asmul.obj
	@$(LIBR) r $@ atoi.obj atol.obj bitfield.obj blkclr.obj blkcpy.obj bmove.obj
	@$(LIBR) r $@ brelop.obj calloc.obj csv.obj ctype.obj ctype_.obj frelop.obj
	@$(LIBR) r $@ getsp.obj idiv.obj imul.obj index.obj inout.obj iregset.obj
	@$(LIBR) r $@ isalpha.obj isdigit.obj islower.obj isspace.obj isupper.obj
	@$(LIBR) r $@ ladd.obj land.obj ldiv.obj linc.obj llrsh.obj lmul.obj
	@$(LIBR) r $@ longjmp.obj lor.obj lrelop.obj lsub.obj lxor.obj malloc.obj
	@$(LIBR) r $@ max.obj memcmp.obj memcpy.obj memset.obj pnum.obj qsort.obj
	@$(LIBR) r $@ rand.obj rcsv.obj rindex.obj sbrk.obj shar.obj shll.obj shlr.obj
	@$(LIBR) r $@ strcat.obj strchr.obj strcmp.obj strcpy.obj strlen.obj
	@$(LIBR) r $@ strncat.obj strncmp.obj strncpy.obj strrchr.obj swap.obj
	@$(LIBR) r $@ tolower.obj toupper.obj wrelop.obj xtoi.obj

clean:
	rm -f $(OBJS) $(LIBRARY) *.i *.p1 *.as *.opt dosbox.conf
