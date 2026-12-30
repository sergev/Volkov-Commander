# Volkov Commander 4.99.10

Volkov Commander is a two-panel file manager for DOS, written in assembly
language by Vsevolod Volkov. This repository develops a new version, 4.99.10,
that joins the best of his last two:

| | Long file names | Internal editor |
| --- | --- | --- |
| 4.05, the last release | no | yes |
| 4.99.09, the last alpha | yes | no |
| **4.99.10** | **yes** | **yes** |

## Status

**Released:
[vc49910.zip](https://github.com/sergev/Volkov-Commander/releases/download/v4.99.10/vc49910.zip)**,
see [Releases](https://github.com/sergev/Volkov-Commander/releases). Unpack it
into a directory of a DOS disk and start `VC`; `VCINFO.TXT` has the details.

It has been tested only in emulators. Keep copies of your files.

- [x] The sources of 4.99.09 build natively on macOS and Linux and pass their tests
- [x] Tests with long file names, under MS-DOS 7.1
- [x] Internal editor, ported from 4.05
- [x] Editing of the menu and extension files from the menu, with hints
- [x] Help: the viewer and its text
- [x] Release

Known gaps: state in EMS and the mouse in the editor are not tested, and there
is no dialog for the screen saver. [CHANGELOG.md](CHANGELOG.md) lists what
changed.

## Building

You need `make`, Python 3 and a C compiler for the tests. The assembler,
[JWasm](https://github.com/Baron-von-Riedesel/JWasm), is included for macOS
on Apple Silicon and Linux on x86-64.

```sh
git clone --recurse-submodules https://github.com/sergev/Volkov-Commander.git
cd Volkov-Commander
make            # VC.COM, VC.OVL and VC.HLP in build/4.99.10
make test       # test suite, in an emulator
make package    # the ZIP file of a release, build/vc49910.zip
```

Everything generated goes to `build/`. Long file names need a DOS that
provides them: a DOS box of Windows 9x, MS-DOS 7.1 with the DOSLFN driver, or
DOSBox-X. Elsewhere names are 8.3.

[TESTING.md](TESTING.md) describes the tests and the second build with
Borland's Turbo Assembler.

## Layout

- `versions/4.99.10/`: the sources of the new version
- `package/`: the other files of a release: settings, menus, texts
- `versions/4.05/`, `versions/4.99.09/`: the original sources, kept unchanged
- `archives/`: the original ZIP files they come from, and `vc005.zip`, an early
  build without sources
- `tests/`, `tools/`, `third_party/`: tests, build scripts, assemblers and the
  emulator

The `master` branch holds only the original sources and is frozen.

## Authors

**Vsevolod Volkov** wrote Volkov Commander, including everything in
`versions/4.05/`, `versions/4.99.09/` and `archives/`.

4.99.10 starts from the work on 4.99.09 in
[ddanila/vc](https://github.com/ddanila/vc) by Danila Sukharev, Vlad Gnatov
and arkdevil: compile and bug fixes, JWasm support, comments, the build
pipeline and the tests.

## Historical context

In correspondence with Danila Sukharev on May 1, 2026, Vsevolod Volkov
described the origin of Volkov Commander:

> Initially, the program was conceived simply as a joke: a tiny assembler
> program that looked like NC 3.0, whose only function was to list directory
> contents. Then, in my spare time, I added individual functions: copying,
> viewing, and so on. After a while, I had something usable. Moreover, on those
> PC/XT-class computers, the program ran significantly faster and took up less
> precious RAM. I began developing it for my own use. Other users noticed the
> program, and it began to spread around the world. Back then, it didn't have
> its own name. Users came up with the name Volkov Commander.

## License

The original license is in [versions/4.99.10/LICENSE.TXT](versions/4.99.10/LICENSE.TXT).
It allows redistribution and use, modified or not, under two conditions
that amount to keeping the copyright notice.
