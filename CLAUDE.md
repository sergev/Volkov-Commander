# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Historical sources of Volkov Commander, a two-panel DOS file manager written in 16-bit x86 assembly (TASM syntax) by Vsevolod Volkov. There are two independent source trees, `versions/4.05/` (final freeware release) and `versions/4.99.09/` (alpha, substantially restructured). They share no files.

## Branches

- **`master` is frozen.** `versions/*` is byte-identical to the contents of the ZIPs in `archives/`, and everything there is solely Volkov's work. Do not modify, reformat or "fix" the sources here.
- **`build` is where active work happens**: build pipeline, tests, source fixes, pull requests. Its 4.99.09 sources have diverged heavily from `master`, so check which branch you are reading.

To check that a tree still matches its archive, unzip `archives/vc405.zip` or `archives/vc49909.zip` into a temporary directory and `diff -r` it against the version directory.

## Building and testing

`master` has only the original DOS batch files, run from inside a version directory under DOS with TASM (`TASMX`) and a linker on the PATH. The argument is a module name without extension:

- 4.05: `MAKE vc`, `MAKE vcsetup` (uses `TLINK`, produces `.COM`)
- 4.99.09: `MAKE vc` (`LINK` + `EXE2BIN`, produces `VC.COM`), `MAKE vcovl` (produces `VC.OVL`; the name must be lowercase, the batch file compares it literally)

The unmodified 4.99.09 sources need compile fixes to build with the `build` branch's toolchain; those fixes are on that branch.

On the `build` branch (needs `git submodule update --init --recursive`):

```sh
./build.sh                 # both versions; TASM under MS-DOS in QEMU, native tools or Docker
./build.sh 4.99.09         # one version; output in build/<version>/
make test                  # everything
make test-kvikdos-4.05     # emulator-based suite for one version (also -4.99.09)
make test-qemu-4.05        # smoke test under real DOS (also -4.99.09)

# a single test group
make tests/test_viewer
VC_BINARY=build/4.05/VC.COM ./tests/test_viewer
VC_BINARY=build/4.99.09/VC.COM VC_OVL_PATH=build/4.99.09/VC.OVL ./tests/test_viewer
```

`TESTING.md` on that branch lists the behaviour differences between the versions that the tests branch on.

## File encoding

Sources are CRLF and contain CP866 bytes (box-drawing characters in strings and comments), so `file` reports them as `data`. View with `iconv -f cp866 -t utf-8 FILE`, search with `grep -a`, and never let a tool re-encode them or normalise line endings. (The `build` branch rewrote the 4.99.09 string data to be encoding-safe.)

## Architecture

Each program is one assembly unit: the `.ASM` file `INCLUDE`s all the `.INC` files, so symbols are global across them and include order affects layout.

**Resident/transient split.** VC shrinks itself while running a DOS command, then restores its state. This shapes both versions:

- 4.05 is a single tiny-model `VC.COM`. The resident part comes first in `VC.ASM` (command execution, TSR bookkeeping, saved-state area). At `LastRes` the code does `ORG LastRes`, so the initialisation and main program overlap the resident part's uninitialised data. In small mode (`LoadFl`) the main part is freed while a command runs; afterwards the resident part executes `VC.COM` again with the special command tail in `OvlPrm`, and that second instance copies the main code back (checksum-verified) and exits.
- 4.99.09 separates the two. `VC.ASM` is the small resident loader, with interchangeable routine sets (`SubsRAM`, `SubsSwap`, `SubsXMS`, `SubsEMS`) reached through `CallTable`, depending on where state is saved. `VCOVL.ASM` is the actual application, a medium-model EXE named `VC.OVL`, which the loader starts via INT 21h/4Bh with a private `OvlPrm` command tail containing `VcID`. Both include `VCDATA.INC`, so changing structures there means rebuilding both.

**Data structures** (`VCDATA.INC` in 4.99.09, top of `VC.ASM` in 4.05):

- `MainDat` is the global state, in its own segment normally addressed through DS or ES.
- `WCBdef` is a panel's control block, one segment per panel. `WCB1seg`/`WCB2seg` are left/right, `WCBcrn`/`WCBsec` are active/inactive. Many routines expect DS to be a WCB rather than `MainDat`; the header comment above each procedure states its register and segment contract.
- Field order matters: the markers `CmnIni`/`WCBini` delimit what is written to `VC.INI`, and `CmnSave`/`WCBsave` what is preserved across command execution. The defaults at `DefInit` in 4.99.09's `VC.ASM` are positional and must match. 4.05's `VCSETUP.ASM`, a separate setup program, has its own copy of these definitions and of many subroutines (`VCSTSUB.INC`).
- `TmpBuf`, `LineBuf1`–`4`, `HelpBuf`, `TmpErr` and similar are shared scratch space that features overlay with their own `EQU`s or `STRUC`s, so check for overlap before using them.

**Command dispatch.** The keyboard table `FncTab` (in `VCOVL.ASM`, or `VC.ASM` for 4.05) maps key codes to handlers named `Fnn_xx` for key functions and `Mnn_xx` for menu functions. It is the best starting point for locating a feature. Pull-down menus are tables in `VCMENU.INC`.

**4.99.09 segments.** `.CODE` is the main code. `.CODE Subs` holds shared helpers, grouped with `_DATA` and `CONST` in `Dgroup`, so helper code and static data share one 64K limit.

**Editor in 4.99.09.** Most of `VCEDIT.INC` is disabled inside `COMMENT |` blocks: this alpha has no working built-in editor. The 4.05 editor is complete.
