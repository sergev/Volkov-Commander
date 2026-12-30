# Testing

## In an emulator

```sh
make test-kvikdos-4.99.10                     # all groups, in parallel
make check-test_viewer                     # one group
```

The tests are C programs, `tests/test_*.c`, that link against
[kvikdos](https://github.com/ddanila/kvikdos), an emulator of the 8086 and of
DOS calls. They start `VC.COM`, press keys, and read the text screen and the
files. `setup_fixtures()` in `tests/test_common.h` makes a temporary directory
from `tests/fixtures/` for each. Programs and coverage dumps go to `build/`.

kvikdos has no long file names.

## With long file names

```sh
make test-lfn
tests/lfn/run.py copy rename               # those with this in their name
```

These run under MS-DOS 7.1 in [neo-dos](https://github.com/sergev/neo-dos),
without a window. Each test types keys, waits for texts on the screen, and
compares the files on the host byte for byte. They need `neo-test` (made by
`make` in neo-dos, expected beside this repository or named by `NEO_TEST`) and
an installed disk (`~/.msdos/c.vhd` or `NEODOS_DISK`), which is copied, never
written. Without them the tests are skipped.

The tests of `test_package.py` use the ZIP file that `make package` makes.

`make test` runs both suites.

## The version 4.05 as reference

```sh
./build.sh 4.05                            # with TASM, in QEMU
make test-kvikdos-4.05
make check-test_editor VERSION=4.05
```

The tests named `*_contract` and `test_select_filter` run only against 4.05.

## Under real DOS

`make test-qemu-4.99.10` boots a small DOS in QEMU and checks a few screens.

## Second assembler

`./build.sh 4.99.10` builds the sources with Turbo Assembler and Turbo Link,
which run under DOS in QEMU; the result is in `build/4.99.10-tasm/`. The sources
must assemble with both. It needs `nasm`, `qemu` and `mtools`, or Docker.

## Differences from 4.05 the tests branch on

These are the recurring places `test_is_vc_499()` (or its Makefile
equivalent) triggers a different code path. Useful context when
adding new tests:

* **Numpad scancodes leak to cmdline.** Gray-* / Numpad-+ / Numpad--
  reach the command line as literal characters instead of "invert
  selection" / "select by pattern" / "deselect by pattern". Tests
  use Insert toggling for deselect and skip the pattern-based group.
* **Dropdown layout changes.** The Left/Right "view mode" dropdown
  inserts `Description` and `Quick view` above `Tree`, so position-
  based DOWN×N walks land on the wrong item. Tests use letter
  hotkeys (`type_string("t")` for Tree, `"b"` for Brief).
* **F3/F4 open a confirmation dialog.** "View the file: …" /
  "Edit the file: …" appears before the viewer/editor opens. Tests
  Enter-confirm if the dialog is detected.
* **Help viewer hyperlinks are unstable.** F7 search, Tab+Enter on
  links, and ESC-after-link reliably tear VC down under the
  overlay. The deep help-traversal subtests skip under 4.99.10.
* **Ctrl+I (= Tab) is unbound.** 4.05 binds it to "insert selected
  filenames"; 4.99 treats it as a plain Tab and switches the active
  panel. The corresponding subtest skips under 4.99.10.
* **Single ESC closes help.** 4.05 needs two; under 4.99 the second
  ESC at the panels exits VC. Tests gate the second ESC.

If 4.99 ever gains a binding that lets one of these subtests run as
written, the gate is a local `if (test_is_vc_499())` and is
straightforward to flip.
