# HI-TECH Z80 C Cross Compiler - Linux Wrapper with MSX Support

## Original Source

This project is based on the original HI-TECH Z80 C Cross Compiler from:

**https://github.com/agn453/HI-TECH-Z80-C-Cross-Compiler**

## Overview

This fork adds:
- **Linux wrapper scripts** - Run HI-TECH C tools via DOSBox on Linux
- **MSX platform support** - Libraries for MSX BIOS, VDP, PSG, MSX-DOS, and ROM cartridges

## Requirements

- Linux (tested on Ubuntu)
- DOSBox (`sudo apt install dosbox`)

## Quick Start

```bash
# Set environment
export HITECH_DOS="$(pwd)/diskA/HITECH"

# Compile a C program for MSX-DOS
./wrappers/p1.sh hello.c hello.p1
./wrappers/cgen.sh hello.p1 hello.as
./wrappers/optim.sh hello.as hello.opt
./wrappers/zas.sh hello.opt -ohello.obj
./wrappers/link.sh -Z -o hello.lnk lib/runtime/msx/zcrtmsx.obj hello.obj lib/runtime/msx/lib1.lib diskB/HITECH/ZLIBC.LIB
./wrappers/objtohex.sh -R -B100H hello.lnk HELLO.COM
```

## MSX Libraries

| Library | Description |
|---------|-------------|
| `lib1.lib` - `lib4.lib` | BIOS functions (chput, cls, posit, etc.) |
| `libvdp1.lib` - `libvdp3.lib` | VDP graphics functions |
| `libpsg.lib` | PSG sound functions |
| `libdos.lib` | MSX-DOS2 extensions |
| `librom.lib` | Slot management for ROM cartridges |

## ROM Cartridge Development

```bash
# Compile for 16KB ROM
./wrappers/link.sh -Z -Ptext=4000h -o prog.lnk lib/runtime/msx/zcrtrom.obj prog.obj lib/runtime/msx/lib1.lib
./wrappers/objtohex.sh -R4000h-7FFFh prog.lnk prog.hex
python3 tools/hextobin.py prog.hex prog.rom 4000 16
```

## Directory Structure

```
wrappers/           # Linux wrapper scripts for DOSBox
lib/
├── include/msx/    # MSX header files
├── src/msx/        # MSX library sources
│   ├── bios/       # BIOS wrappers
│   ├── vdp/        # VDP functions
│   ├── psg/        # PSG sound
│   ├── dos/        # MSX-DOS2 extensions
│   ├── crt/        # Startup code
│   └── slot/       # Slot management
└── runtime/msx/    # Compiled libraries
tools/              # Utility scripts
diskA/, diskB/      # Original HI-TECH C distribution
```

---

## Original README

This is the HI-TECH Z80 C Cross Compiler (MS-DOS) v4.11

On the Facebook Zilog Z80 DIY group, Chris A Hills requested
and was granted permission from Microchip Technology Inc. to
release this software for cross-compiling CP/M Z80 programs
under MS-DOS.

The external download link for this software is

http://www.safetycritical.info/pub/Microchip_Hitech_C_Z80.zip

and it is also available from GitHub from
[here](https://raw.githubusercontent.com/agn453/HI-TECH-Z80-C-Cross-Compiler/master/Microchip_Hitech_C_Z80.zip).

Please read and keep a copy of the licence agreement in the
LICENSE file with all copies of these files.

This version runs under x86 MS-DOS (or equivalent). If you're wanting
a version that runs on a Z80 under CP/M - please use the updated and
enhanced version derived from HI-TECH C Compiler for Z80 v3.09 from

https://github.com/agn453/HI-TECH-Z80-C

### Source files extracted

I've extracted the library source files from the Huffman encoded .HUF archives
into the *cpm*, *float*, *gen*, *romstdio* and *stdio* folders.

Documentation is in the *manuals* folder.

--
Tony Nicholson 10-May-2021
