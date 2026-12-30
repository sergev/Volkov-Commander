# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Volkov Commander, a two-panel DOS file manager in 16-bit x86 assembly. The goal of the `main` branch is version 4.99.10 in `versions/4.99.10/`: long file names (which 4.99.09 has and 4.05 lacks) plus a working internal editor (the reverse). It started from the `build` branch copy of 4.99.09; the editor is ported from 4.05.

`versions/4.05/` and `versions/4.99.09/` are the unmodified originals, byte-identical to the ZIPs in `archives/`. **Never change them.** The `master` branch is frozen; `build` is upstream's (ddanila/vc) branch.

## Building and testing

```sh
make                                   # native JWasm build into build/4.99.10/, prints free segment space
make package                           # release ZIP build/vc49910.zip, from build/4.99.10/ and package/
make test                              # kvikdos suite and long-name suite
make check-test_viewer                 # one kvikdos group (tests/test_viewer.c)
tests/lfn/run.py copy                  # long-name tests under MS-DOS 7.1, by name; needs ../neo-dos built
./build.sh 4.05                        # reference 4.05, TASM in QEMU; then VERSION=4.05 works with check-*
./build.sh 4.99.10                        # cross-check: 4.99.10 must also assemble with TASM (build/4.99.10-tasm/)
```

All generated files belong in `build/`. See `TESTING.md` for behaviour differences the tests branch on.

`VC.COM` and `VC.OVL` go together: `VcID` in `VCDATA.INC` must match, so rebuild both.

## File encoding

Sources are CRLF and contain CP866 bytes (box-drawing characters in strings and comments), so `file` reports them as `data`. View with `iconv -f cp866 -t utf-8 FILE`, search with `grep -a`, and never let a tool re-encode them or normalise line endings. `versions/4.99.10/` is UTF-8 with CRLF, with non-ASCII characters only in comments: write CP866 characters in code as hex bytes.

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

**4.99.09 and 4.99.10 segments.** `.CODE` is the main code. `.CODE Subs` holds shared helpers, grouped with `_DATA` and `CONST` in `Dgroup`, so helper code, static data and the stack share one 64K limit, which is nearly full. `tools/check_segments.py` fails the build when it overflows.

**Editor.** `VCEDIT.INC` in 4.99.09 is disabled by `COMMENT |` blocks. In 4.99.10 it is a port of the 4.05 editor; its state and line buffers are the `Ed*` fields, `EditBuf` and `UndoBuf` of `MainDat`, the text lies in `WorkBuffer`. `BasAdr` returns `ES` = `ScreenBuf`, not `MainDat`: save `ES` around it.

**Help.** 4.99.09 has no help viewer; `VCHELP.INC` is new. `tools/vchelp.py` makes `VC.HLP` from `VCHELP.TXT`. Topics are found by number, so their order must follow the `*_H` constants in `VCDATA.INC`.

**Moving procedures between segments.** Some procedures have no `RET` and run on into the next one (`SetTreeCursor` into `FindTreeCursor`), which no assembler reports. Check both neighbours.
