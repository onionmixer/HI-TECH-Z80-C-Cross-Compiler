# HI-TECH Z80 C Compiler v4.11 - Linux Porting Notes

This document describes the changes made to port the HI-TECH Z80 C Compiler v4.11
from MS-DOS to Linux.

## Overview

The original HI-TECH Z80 C Compiler v4.11 was a DOS-based cross-compiler for the
Z80 processor, primarily targeting CP/M systems. This port enables the compiler
to run on modern Linux systems using DOSBox for the DOS-based compiler tools.

## Architecture

### Hybrid Approach

The port uses a hybrid approach:

1. **Native Linux Tools**: The compiler driver (`zc`) has been ported to native Linux C
2. **DOSBox Wrappers**: DOS executables (CPP, P1, CGEN, OPTIM, ZAS, LINK, OBJTOHEX, LIBR)
   run via DOSBox with wrapper scripts
3. **Rebuilt Libraries**: Target libraries rebuilt from source using the DOSBox toolchain

### Directory Structure

```
├── build/
│   ├── host/bin/      # Native Linux tools and wrappers
│   └── dos/           # DOS executables and libraries
├── lib/
│   ├── include/       # Header files (normalized to lowercase)
│   ├── src/           # Extracted library sources
│   └── runtime/       # Rebuilt runtime libraries
│       ├── cpm/       # CP/M runtime (zlibcpm.lib)
│       ├── gen/       # General C library (zlibc.lib)
│       ├── stdio/     # Standard I/O (zlibio.lib)
│       └── float/     # Floating point (zlibf.lib)
├── wrappers/          # DOSBox wrapper scripts
└── env/               # Environment setup scripts
```

## Changes from Original

### File Naming

- All header files converted to lowercase (e.g., `STDIO.H` → `stdio.h`)
- DOS 8.3 filename limitations handled in wrappers
- Library names adjusted for DOS compatibility (e.g., `zlibio.lib` instead of `zlibstdio.lib`)

### Wrapper Scripts

Each DOS tool has a corresponding wrapper script in `wrappers/`:

| Wrapper | DOS Tool | Description |
|---------|----------|-------------|
| cpp     | CPP.EXE  | C Preprocessor |
| p1      | P1.EXE   | Parser (phase 1) |
| cgen    | CGEN.EXE | Code Generator |
| optim   | OPTIM.EXE | Optimizer |
| zas     | ZAS.EXE  | Z80 Assembler |
| link    | LINK.EXE | Linker |
| objtohex | OBJTOHEX.EXE | Object to HEX/COM converter |
| libr    | LIBR.EXE | Library Manager |
| cref    | CREF.EXE | Cross Reference |

### Wrapper Behavior

The wrappers:
1. Create a temporary working directory
2. Copy input files with DOS-compatible names (uppercase, 8.3)
3. Run the DOS tool via DOSBox in headless mode
4. Copy output files back with original names
5. Clean up temporary files

### Known Limitations

1. **DOSBox Dependency**: Requires DOSBox to be installed
2. **Performance**: Slower than native tools due to DOSBox overhead
3. **Command Line Length**: DOS 128-character limit requires batching for library operations
4. **File Names**: Long filenames automatically truncated to 8.3 format

## Library Differences

### Rebuilt vs Original

The libraries have been rebuilt from source:

| Library | Original | Rebuilt | Notes |
|---------|----------|---------|-------|
| ZLIBC.LIB | 60,068 bytes | See zlibc.lib + zlibio.lib | Split into modules |
| ZLIBF.LIB | 27,677 bytes | 37,345 bytes | Size difference due to compilation |
| zlibcpm.lib | N/A | 30,531 bytes | CP/M runtime (separate) |

The size differences are expected due to:
- Separate library modules vs combined
- Potential compiler optimization differences
- Symbol table variations

### Library Modules

The rebuilt libraries are modular:

- `zlibcpm.lib` - CP/M-specific runtime functions
- `zlibc.lib` - General C library functions
- `zlibio.lib` - Standard I/O functions
- `zlibf.lib` - Floating point support

## Environment Setup

Source the environment script to set up the compiler:

```bash
source /path/to/hitech/hitech-env.sh
```

This sets:
- `HITECH` - Installation root
- `HITBIN` - Binary directory (added to PATH)
- `HITLIB` - Library directory
- `HITINC` - Include directory
- `HITECH_DOS` - DOS tools directory (for wrappers)

## Building from Source

```bash
./configure --prefix=/usr/local/hitech
make
make check    # Run tests
make install  # Install (may need sudo)
```

## Testing

The test suite includes:

1. **Pipeline Test**: Tests each compilation stage individually
2. **Examples Test**: Compiles example programs from diskB/EXAMPLES

Run tests with:
```bash
make check
```

## Troubleshooting

### DOSBox Not Found

Ensure DOSBox is installed:
```bash
# Debian/Ubuntu
sudo apt install dosbox

# Fedora
sudo dnf install dosbox

# Arch
sudo pacman -S dosbox
```

### Wrapper Errors

Set `WRAPPER_VERBOSE=1` to see detailed DOSBox output:
```bash
export WRAPPER_VERBOSE=1
cpp test.c test.i
```

### Permission Denied

Ensure wrapper scripts are executable:
```bash
chmod +x build/host/bin/*
```

## Version History

- **v4.11-linux-1.0**: Initial Linux port
  - Native zc compiler driver
  - DOSBox wrappers for all tools
  - Rebuilt runtime libraries from source
  - Test suite for pipeline and examples

## Credits

- Original HI-TECH Z80 C Compiler by HI-TECH Software
- Linux port contributions from the retro development community

## License

The original HI-TECH Z80 C Compiler v4.11 has been released as freeware.
See LICENSE file for details.
