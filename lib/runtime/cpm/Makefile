# ==============================================================================
# CP/M Runtime Library Build
# ==============================================================================

include ../../../config/paths.mk

SRCDIR = ../../src/cpm
CPP = $(HOST_BINDIR)/cpp
P1 = $(HOST_BINDIR)/p1
CGEN = $(HOST_BINDIR)/cgen
OPTIM = $(HOST_BINDIR)/optim
AS = $(HOST_BINDIR)/zas
LIBR = $(HOST_BINDIR)/libr
INCDIR = ../../../lib/include

C_SRCS = abort.c chmod.c cleanup.c close.c convtime.c creat.c dup.c \
         fcbname.c getch.c getfcb.c intrpt.c isatty.c open.c read.c \
         rename.c seek.c signal.c srand1.c stat.c sys_err.c time.c \
         timezone.c unlink.c write.c

AS_SRCS = _exit.as bdos.as bdoshl.as bios.as csv.as exec.as execl.as exit.as \
          fakeclea.as fakecpcl.as getuid.as srand.as start1.as start2.as \
          zcrt.as zcrtcpm.as zcrti.as zdrtcpm.as zrrtcpm.as

C_OBJS = $(C_SRCS:.c=.obj)
AS_OBJS = $(AS_SRCS:.as=.obj)
OBJS = $(C_OBJS) $(AS_OBJS)

CRT_OBJS = zcrt.obj zcrtcpm.obj zcrti.obj zdrtcpm.obj zrrtcpm.obj
LIB_OBJS = $(filter-out $(CRT_OBJS),$(OBJS))

LIBRARY = zlibcpm.lib

.PHONY: all clean

all: $(LIBRARY) $(CRT_OBJS)
	@echo "CPM runtime library built: $(LIBRARY)"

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

# Build library by adding objects in small batches (DOS command line limit is 128 chars)
$(LIBRARY): $(LIB_OBJS)
	@echo "[LIBR] Creating $@"
	@rm -f $@
	@$(LIBR) r $@ abort.obj chmod.obj cleanup.obj close.obj convtime.obj creat.obj
	@$(LIBR) r $@ dup.obj fcbname.obj getch.obj getfcb.obj intrpt.obj isatty.obj
	@$(LIBR) r $@ open.obj read.obj rename.obj seek.obj signal.obj srand1.obj
	@$(LIBR) r $@ stat.obj sys_err.obj time.obj timezone.obj unlink.obj write.obj
	@$(LIBR) r $@ _exit.obj bdos.obj bdoshl.obj bios.obj csv.obj exec.obj
	@$(LIBR) r $@ execl.obj exit.obj fakeclea.obj fakecpcl.obj getuid.obj
	@$(LIBR) r $@ srand.obj start1.obj start2.obj

clean:
	rm -f $(OBJS) $(LIBRARY) *.i *.p1 *.as *.opt dosbox.conf
