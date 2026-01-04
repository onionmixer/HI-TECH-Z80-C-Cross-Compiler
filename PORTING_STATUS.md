# HI-TECH Z80 C Compiler - Linux Porting Status

This document tracks the porting status of HI-TECH Z80 C Cross Compiler v4.11 to Linux.

## Overall Status: Functional

The compiler toolchain is fully functional on Linux using DOSBox wrappers for the core DOS executables. Native Linux reimplementations are planned for future releases.

## Tool Status

| Tool | Original | Linux Status | Implementation |
|------|----------|--------------|----------------|
| `zc` | ZC.EXE | Native | Rewritten in C (ANSI) |
| `cpp` | CPP.EXE | DOSBox Wrapper | Bash script |
| `p1` | P1.EXE | DOSBox Wrapper | Bash script |
| `cgen` | CGEN.EXE | DOSBox Wrapper | Bash script |
| `optim` | OPTIM.EXE | DOSBox Wrapper | Bash script |
| `zas` | ZAS.EXE | DOSBox Wrapper | Bash script |
| `link` | LINK.EXE | DOSBox Wrapper | Bash script |
| `objtohex` | OBJTOHEX.EXE | DOSBox Wrapper | Bash script |
| `libr` | LIBR.EXE | DOSBox Wrapper | Bash script |
| `cref` | CREF.EXE | DOSBox Wrapper | Bash script |

### Wrapper Architecture

The DOSBox wrappers provide seamless integration:
- Automatic file path translation (Unix → DOS 8.3 format)
- Temporary working directory management
- Transparent output file retrieval
- Include path handling for `-I` options

## Library Status

| Library | Status | Notes |
|---------|--------|-------|
| `zlibc.lib` | Rebuilt | General C library |
| `zlibcpm.lib` | Rebuilt | CP/M runtime library |
| `zlibio.lib` | Rebuilt | Standard I/O library |
| `zlibf.lib` | Rebuilt | Floating point library |
| `zcrtcpm.obj` | Rebuilt | CP/M C runtime startup |

All libraries are rebuilt from source using the Linux toolchain.

## Test Status

| Test Suite | Tests | Status |
|------------|-------|--------|
| Pipeline Test | 7 stages | Pass |
| Examples (ascii, calc, fcalc) | 3 programs | Pass |
| Unit Tests (LIBR) | 6 tests | Pass |
| Unit Tests (OBJTOHEX) | 7 tests | Pass |
| Golden File Tests | 7 stages | Pass |
| Regression Tests | 10 tests | Pass |
| CP/M Emulation | 6 tests | Requires zxcc |

## Known Limitations

1. **DOSBox Dependency**: Core tools require DOSBox for execution
2. **Performance**: DOSBox wrapper overhead adds ~1-2 seconds per tool invocation
3. **8.3 Filenames**: Long filenames are automatically truncated to DOS 8.3 format
4. **No Native Executables**: Core compiler passes (cpp, p1, cgen, optim) remain DOS binaries

## Platform Support

| Platform | Status | Notes |
|----------|--------|-------|
| Linux x86_64 | Tested | Primary target |
| Linux ARM64 | Untested | Should work with DOSBox |
| macOS | Untested | Requires DOSBox installation |
| Windows WSL | Untested | Should work |

## Dependencies

### Required
- `dosbox` - DOS emulator for running original tools
- `bash` - Shell for wrapper scripts
- `gcc` - For building native host tools
- `make` - Build system

### Optional
- `zxcc` - CP/M emulator for integration tests

## File Changes from Original

### Normalized Files
- All text files converted from CRLF to LF line endings
- Header files copied to `lib/include/` with lowercase names

### New Files
- `configure` - Configuration script
- `Makefile` - Root build system
- `wrappers/*.sh` - DOSBox wrapper scripts
- `src/host-tools/zc/zc.c` - Native ZC driver
- `tests/` - Test suite
- `docs/` - Documentation
- `scripts/` - Helper scripts

## Future Plans

1. **Native Tool Ports**: Investigate porting core tools from HI-TECH C v3.09 sources
2. **Performance**: Reduce DOSBox overhead with caching or native implementations
3. **Cross-Platform**: Test and document macOS and Windows WSL support

## Version History

- **v4.11-linux-1.0**: Initial Linux port with DOSBox wrappers
