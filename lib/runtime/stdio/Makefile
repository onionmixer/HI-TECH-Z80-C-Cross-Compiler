# ==============================================================================
# Standard I/O Library Build (zlibstdio.lib)
# ==============================================================================

include ../../../config/paths.mk

SRCDIR = ../../src/stdio
CPP = $(HOST_BINDIR)/cpp
P1 = $(HOST_BINDIR)/p1
CGEN = $(HOST_BINDIR)/cgen
OPTIM = $(HOST_BINDIR)/optim
AS = $(HOST_BINDIR)/zas
LIBR = $(HOST_BINDIR)/libr
INCDIR = ../../../lib/include

C_SRCS = assert.c buf.c cgets.c cputs.c ctime.c doprnt.c doscan.c exit.c \
         fclose.c fflush.c fgetc.c filbuf.c flsbuf.c fopen.c fprintf.c \
         fputc.c fread.c freopen.c fscanf.c fseek.c fwrite.c getargs.c \
         getenv.c gets.c getw.c perror.c printf.c putchar.c puts.c putw.c \
         remove.c rewind.c scanf.c setbuf.c sprintf.c sscanf.c stdclean.c \
         ungetc.c vprintf.c vscanf.c vsprintf.c vsscanf.c

C_OBJS = $(C_SRCS:.c=.obj)
OBJS = $(C_OBJS)

LIBRARY = zlibio.lib

.PHONY: all clean

all: $(LIBRARY)
	@echo "Standard I/O library built: $(LIBRARY)"

%.obj: $(SRCDIR)/%.c
	@echo "[CC] $<"
	@$(CPP) -I$(INCDIR) $< $*.i
	@$(P1) $*.i $*.p1
	@$(CGEN) $*.p1 $*.as
	@$(OPTIM) $*.as $*.opt
	@$(AS) $*.opt -o$@
	@rm -f $*.i $*.p1 $*.as $*.opt

# Build library by adding objects in small batches (DOS command line limit)
$(LIBRARY): $(OBJS)
	@echo "[LIBR] Creating $@"
	@rm -f $@
	@$(LIBR) r $@ assert.obj buf.obj cgets.obj cputs.obj ctime.obj doprnt.obj
	@$(LIBR) r $@ doscan.obj exit.obj fclose.obj fflush.obj fgetc.obj filbuf.obj
	@$(LIBR) r $@ flsbuf.obj fopen.obj fprintf.obj fputc.obj fread.obj freopen.obj
	@$(LIBR) r $@ fscanf.obj fseek.obj fwrite.obj getargs.obj getenv.obj gets.obj
	@$(LIBR) r $@ getw.obj perror.obj printf.obj putchar.obj puts.obj putw.obj
	@$(LIBR) r $@ remove.obj rewind.obj scanf.obj setbuf.obj sprintf.obj sscanf.obj
	@$(LIBR) r $@ stdclean.obj ungetc.obj vprintf.obj vscanf.obj vsprintf.obj vsscanf.obj

clean:
	rm -f $(OBJS) $(LIBRARY) *.i *.p1 *.as *.opt dosbox.conf
