# Linux Porting Plan - HI-TECH Z80 C Cross Compiler v4.11

## 1. Goal and Scope
- Port the MS-DOS only HI-TECH Z80 C Cross Compiler (v4.11) so that every tool runs natively on modern Linux hosts (x86_64) without emulation.
- Preserve the original functionality (C compilation pipeline, optimizer, assembler, linker, CP/M COM generation, standard libraries, example builds) and keep the historical directory layout (`/usr/hitech` style) where practical.
- Respect the Microchip license (LICENSE, manuals/2018 Microchip licence.pdf) when redistributing binaries or source changes.

## 2. Repository Inventory Snapshot
- `diskA/` and `diskB/` contain the original installer tree. `diskA/HITECH` holds DOS executables (zc.exe, cpp.exe, zas.exe, link.exe, objtohex.exe, etc.) and headers such as `ASSERT.H`, `STDIO.H`. `diskB/HITECH` adds tools like `LIBR.EXE`, `CREF.EXE`, and prebuilt libraries (`ZLIBC.LIB`, `ZLIBF.LIB`).
- `z80/ZC.C` is the C driver for the compiler. It already has conditional `#if unix` code paths but still mixes DOS calls (`spawnv`, `_getargs`) and DOS path defaults (`DEFPATH` = `A:\HITECH\`).
- `cpm/`, `gen/`, `stdio/`, `float/`, `romstdio/` contain the CP/M runtime sources (`.C` and `.AS`) plus `MAKEFILE`s that expect `/usr/hitech/bin/zc`, `/usr/hitech/bin/zas`, `/usr/hitech/bin/libr`, etc.
- `manuals/` holds PDF docs (Hi-Tech-Z80-V411, Z80DOC) and Microchip communication. `diskB/EXAMPLES` has CP/M sample programs (ASCII.C, CALC.C, FCALC.C).
- `Microchip_Hitech_C_Z80.zip` is the vendor archive; use it as the canonical reference for checksum validation.

## 3. Porting Challenges and Constraints
1. Missing source for core executables (`cpp`, `p1`, `cgen`, `optim`, `zas`, `link`, `objtohex`, `libr`, `packup`, `enhuff`, `dehuff`, `cref`). Only DOS binaries are present.
2. DOS specific assumptions: path separators, environment variables (`HITECH`, `TEMP`, `TMP`), and temporary file naming conventions (`$ctmp1.$$$`).
3. HI-TECH assembler syntax: `.AS` files rely on the proprietary `zas` assembler; rebuild requires a working Linux port of `zas`.
4. File encoding: many headers and sources still use CRLF line endings and occasionally contain high-bit characters (for example `diskA/HITECH/HITECH.H`).
5. Testing: correctness must be verified by actually producing CP/M COM files and running them in an emulator (cpmtools, zxcc, runz80, etc.).

## 4. Phase Plan
### Phase 0 - Housekeeping
- Verify `Microchip_Hitech_C_Z80.zip` matches the repo (SHA-256) to ensure fidelity.
- Extract requirements from `README.md`, `manuals/Hi-Tech-Z80-V411.pdf`, and `manuals/Z80DOC.pdf`; keep a running spec summary under `docs/spec-notes.md`.
- Normalize text files (CRLF -> LF) via a scripted pass (for example `scripts/normalize.sh`) while keeping a clean git history.

### Phase 1 - Build Environment Definition
- List external build dependencies: `gcc`, `make`, `bison`, `flex`, `cmake` or `meson`, `python3` (for helper scripts), CP/M emulator packages.
- Investigate where to obtain source for `cpp/p1/cgen/optim/zas/link/libr/objtohex/packup/enhuff/dehuff/cref`. Options:
  1. Reuse code from the open HI-TECH C v3.09 repository (`https://github.com/agn453/HI-TECH-Z80-C`) and forward-port differences.
  2. Contact community archives or Microchip for v4.11 source drops.
  3. As a temporary bootstrap, run original DOS binaries under `dosemu` and wrap them while re-implementing equivalents.
- Design a configurable installation layout. Introduce `config/paths.mk` and `include/config.h` to centralize `PREFIX`, `BINDIR`, `LIBDIR`, and environment defaults.

### Phase 2 - Host-side Tool Porting
1. **`z80/ZC.C` (compiler driver)**
   - Convert K&R definitions to ANSI prototypes, replace deprecated calls (`mktemp` -> `mkstemp`, direct `gets` usage), and clean up implicit `int` to satisfy GCC/Clang.
   - Remove DOS-only code (`_getargs`, `spawnv`, console prompts for floppy changes). Implement POSIX friendly execution via `fork`/`execv` or `posix_spawn` and respect `PATH`.
   - Update tool lookup logic: default to `${PREFIX}/bin` without `.exe` suffix and allow overriding via environment variables (`HITECH`, `HITBIN`).
   - Modernize temp file handling, ensure `TMPDIR` fallback to `/tmp`, and guard against race conditions (use `mkstemp` + `unlink`).
   - Add automated tests under `tests/zc_driver_tests.sh` to validate option handling (`-A`, `-CPM`, `-C`, `-O`, `-S`, `-M`, `-W`).
2. **Support utilities**
   - Implement open-source replacements for `enhuff`/`dehuff` based on the `.HUF` format description (reverse engineer via `diskB/SOURCES/*.HUF`).
   - Recreate `packup` as a Python script that matches the original packing format if releasing archives is still needed.
   - Once source is located, port `cpp`, `p1`, `cgen`, `optim`, `zas`, `link`, `objtohex`, `libr`, `cref` to build with GCC. Keep each tool in `host-tools/<name>/` with its own unit tests.
   - Provide thin compatibility wrappers (scripts) if some tools must temporarily run under DOSBox so the rest of the pipeline can progress.

### Phase 3 - Target Libraries and CRT Rebuild
1. **Top-level build orchestration**
   - Add a root `Makefile` (or `CMakeLists.txt`) that builds host tools first, exports `HITBIN`, and then invokes `make` inside `cpm`, `gen`, `stdio`, `float`, `romstdio` with consistent variables.
   - Update each `MAKEFILE` to replace hard-coded `/usr/hitech` paths with `$(PREFIX)` and to honor standard install variables (`DESTDIR`).
2. **Assembler syntax validation**
   - Port `zas` to Linux and verify it assembles simple `.AS` files (for example `gen/ABS.AS`). Document any syntax differences and add regression tests.
3. **CP/M runtime correctness**
   - Revisit `cpm/ZCRT.AS`, `START*.AS`, and `ZCRTCPM.AS` to make sure command-line processing and BDOS calls align with CP/M expectations.
   - Ensure driver options such as `-CPM` and `-A` propagate addresses correctly into the linker configuration.
4. **Library creation**
   - Use the Linux `libr` tool to rebuild `zlibc.lib`, `zlibstdio.lib`, `zlibstds.lib`, `zlibf.lib`, `zlibcpm.lib` from freshly assembled objects.
   - Install artifacts into `${PREFIX}/lib` and copy headers from `diskA/HITECH/*.H` (after normalization) into `${PREFIX}/include`.

### Phase 4 - Integration, Packaging, and Tooling
- Create `make all`, `make check`, and `make install` targets covering host tools, runtime libraries, and example builds.
- Package scripts:
  - `env/hitech-env.sh` to set `PATH` and `HITECH` automatically.
  - `docs/PORTING_NOTES.md` summarizing deviations from the original release.
- Prepare distribution flavors: source tarball, binary tarball, and optionally `deb`/`rpm` specs or a Dockerfile for reproducible builds.

### Phase 5 - Testing Strategy
1. **Unit tests**
   - Add deterministic tests for `enhuff/dehuff`, `libr`, and `objtohex` using golden files derived from known `.HUF` archives and `.OBJ` to `.COM` conversions.
   - For `z80/ZC.C`, mock the invoked tools and verify command lines through wrapper scripts.
2. **Integration tests**
   - Compile `diskB/EXAMPLES/*.C` end-to-end, generating `.com` files. Run them under at least one CP/M emulator (zxcc, runz80) and capture output.
   - Add custom tests covering floating point (`float/`), stdio, and ROM stdio builds.
3. **Regression and compatibility**
   - Compare assembler output or library symbol tables against the original DOS-built libraries (use `cmp` or `objdump` equivalents) to detect behavioral drift.
   - If differences exist, document them and validate that CP/M execution remains correct.

### Phase 6 - Release and Maintenance
- Publish `PLAN_PORTING.md`, `PORTING_STATUS.md`, and `CHANGELOG.md` to track what is ported versus still wrapped.
- Automate CI (GitHub Actions, GitLab CI) to build every push, run unit tests, and execute CP/M integration tests inside a containerized emulator.
- Document contribution guidelines and coding standards so future ports (other target MCUs, upgraded optimizers) can reuse the same framework.

## 5. Risks and Mitigations
| Risk | Impact | Mitigation |
| --- | --- | --- |
| Missing source for core executables | Cannot run the toolchain natively | Locate alternative source (v3.09), negotiate access, or design clean-room reimplementations while temporarily using DOSBox wrappers |
| Assembler syntax mismatch | Libraries fail to rebuild | Build a comprehensive `zas` regression suite against all `.AS` files, adjust parser to match HI-TECH semantics |
| Modern C compilers reject legacy code | Host tools fail to compile | Refactor to ANSI C, enable `-Wall -Werror` during CI, and add portability layers |
| Generated COM files misbehave | Users cannot trust outputs | Run automated COM integration tests in a CP/M emulator and diff results with the DOS reference implementation |
| Licensing uncertainty | Blocks redistribution | Keep Microchip license in every package, document usage rights in `docs/licensing.md`, and seek clarification before publishing binaries |

## 6. Milestones (indicative)
1. **M1 (Weeks 1-2)**: Repository cleanup, documentation extraction, tool source discovery report.
2. **M2 (Weeks 3-4)**: `zc` driver ported, helper utilities (`enhuff`, `dehuff`, `packup`) running on Linux, skeleton build system in place.
3. **M3 (Weeks 5-8)**: Core toolchain executables (cpp, p1, cgen, optim, zas, link, objtohex, libr) building natively; runtime libraries rebuilt.
4. **M4 (Weeks 9-10)**: Example programs compiled on Linux, COM files validated in emulator, packaging scripts ready.
5. **M5 (Week 11+)**: Public release with documentation, CI, and maintenance plan.

## 7. Follow-up Ideas
- Add a CP/M emulator container to `tests/` so CI can run full end-to-end checks automatically.
- Ship `.editorconfig` and clang-format rules so new contributions stay consistent.
- Evaluate porting additional HI-TECH targets (8086, 8096, m68k) using the same infrastructure once the Z80 port stabilizes.
