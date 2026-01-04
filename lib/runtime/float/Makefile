# ==============================================================================
# Floating Point Library Build (zlibf.lib)
# ==============================================================================

include ../../../config/paths.mk

SRCDIR = ../../src/float
CPP = $(HOST_BINDIR)/cpp
P1 = $(HOST_BINDIR)/p1
CGEN = $(HOST_BINDIR)/cgen
OPTIM = $(HOST_BINDIR)/optim
AS = $(HOST_BINDIR)/zas
LIBR = $(HOST_BINDIR)/libr
INCDIR = ../../../lib/include

C_SRCS = acos.c asin.c atan.c atan2.c atof.c ceil.c cos.c cosh.c doprnt.c \
         doscan.c evalpoly.c exp.c fabs.c fbcd.c floor.c fnum.c fprintf.c \
         fscanf.c log.c modf.c printf.c scanf.c sin.c sinh.c sprintf.c \
         sqrt.c sscanf.c tan.c tanh.c vprintf.c vscanf.c vsprintf.c vsscanf.c

AS_SRCS = asfloat.as finc.as float.as frexp.as frndint.as ftol.as ltof.as

C_OBJS = $(C_SRCS:.c=.obj)
AS_OBJS = $(AS_SRCS:.as=.obj)
OBJS = $(C_OBJS) $(AS_OBJS)

LIBRARY = zlibf.lib

.PHONY: all clean

all: $(LIBRARY)
	@echo "Floating point library built: $(LIBRARY)"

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
	@$(LIBR) r $@ acos.obj asin.obj atan.obj atan2.obj atof.obj ceil.obj
	@$(LIBR) r $@ cos.obj cosh.obj doprnt.obj doscan.obj evalpoly.obj exp.obj
	@$(LIBR) r $@ fabs.obj fbcd.obj floor.obj fnum.obj fprintf.obj fscanf.obj
	@$(LIBR) r $@ log.obj modf.obj printf.obj scanf.obj sin.obj sinh.obj
	@$(LIBR) r $@ sprintf.obj sqrt.obj sscanf.obj tan.obj tanh.obj vprintf.obj
	@$(LIBR) r $@ vscanf.obj vsprintf.obj vsscanf.obj asfloat.obj finc.obj float.obj
	@$(LIBR) r $@ frexp.obj frndint.obj ftol.obj ltof.obj

clean:
	rm -f $(OBJS) $(LIBRARY) *.i *.p1 *.as *.opt dosbox.conf
