# Changelog

All notable changes to the HI-TECH Z80 C Compiler Linux port will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

## [4.11-linux-1.0] - 2025-01-05

### Added
- Linux build system with `configure` script and root `Makefile`
- DOSBox wrapper scripts for all compiler tools:
  - `cpp` - C Preprocessor
  - `p1` - Parser (Pass 1)
  - `cgen` - Code Generator
  - `optim` - Peephole Optimizer
  - `zas` - Z80 Assembler
  - `link` - Linker
  - `objtohex` - Object to HEX/COM converter
  - `libr` - Library Manager
  - `cref` - Cross Reference Generator
- Native `zc` compiler driver rewritten in ANSI C
- Comprehensive test suite:
  - Pipeline tests (7 compilation stages)
  - Example program tests (ascii, calc, fcalc)
  - Unit tests for LIBR and OBJTOHEX
  - Golden file tests for output verification
  - Regression tests for compiler behavior
  - CP/M emulator integration tests (optional)
- Runtime library rebuild from source:
  - `zlibc.lib` - General C library
  - `zlibcpm.lib` - CP/M runtime
  - `zlibio.lib` - Standard I/O
  - `zlibf.lib` - Floating point
- Documentation:
  - `PORTING_STATUS.md` - Current porting status
  - `PORTING_NOTES.md` - Technical porting notes
  - `CONTRIBUTING.md` - Contribution guidelines
- Distribution packaging scripts (`make dist`, `make dist-src`, `make dist-bin`)
- Environment setup script (`env/hitech-env.sh`)

### Changed
- Text files normalized from CRLF to LF line endings
- Header files reorganized to `lib/include/` with lowercase names
- Library link order corrected (ZLIBF.LIB before ZLIBC.LIB for float support)

### Fixed
- DOS 8.3 filename handling in all wrapper scripts
- Proper exit code propagation from DOSBox wrappers
- Include path handling for `-I` compiler option

### Technical Notes
- Requires DOSBox for core compiler tools (no native ports yet)
- Tested on Linux x86_64 with DOSBox 0.74
- CP/M emulator tests require `zxcc` package

## [4.11] - Original Release

Original HI-TECH Z80 C Compiler v4.11 for MS-DOS.
- Released by HI-TECH Software
- Later acquired by Microchip Technology
- Made freely available under Microchip license (2018)

---

## Version Numbering

This project uses the following version format: `4.11-linux-X.Y`

- `4.11` - Original HI-TECH compiler version
- `linux` - Linux port identifier
- `X.Y` - Port version (major.minor)
