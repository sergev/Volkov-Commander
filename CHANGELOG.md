# Changelog

Functional changes shipped on top of the original VC releases.
Pure refactors, renames, comments, and CI/tooling work are not listed here
— see the git log for those.

## 4.99.10, December 29, 2026

Starts from 4.99.09 with the fixes below.

- Internal editor (F4), from 4.05, with long file names
- The menu and extension files can be edited from the pull-down menu, with
  hints about their format
- Help (F1), with the text of 4.05 brought up to date
- Long file names are shown by default; Ctrl-N switches them
- The notice about a test version at the start is gone
- Released as a ZIP file with settings, menus, extension files and texts
- A drive in `VC.INI` that does not exist is replaced by the current one, instead
  of a request for a diskette at the start
- Find File finds nothing on drives whose driver returns paths without a
  trailing backslash: fixed
- A new file could not be saved on a drive whose long names come from DOSLFN,
  such as C: of MS-DOS 7.1: fixed in the editor, for `VC.INI` and for the
  directory tree.

## 4.99.09, as continued in ddanila/vc

- Bugfix for ^C mapping in DOSInput
- Bugfix for extended keyboard detection (no more hang on PC/XT-class machines)
