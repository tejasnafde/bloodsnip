# Bloodsnip

A small screenshot tool for Windows 11, written in [Blood](https://blood-lang.org).

[![Windows](https://github.com/tejasnafde/bloodsnip/actions/workflows/windows.yml/badge.svg?branch=main)](https://github.com/tejasnafde/bloodsnip/actions/workflows/windows.yml)

![The editor with an arrow, a box, a pen line, text and a number drawn on a picture](docs/editor.png)

It waits in the tray. Press **Ctrl+Alt+S**, drag over an area, and paste: the picture is on the clipboard
when the mouse button comes up. A small preview stays for about six seconds. Click it to draw on the picture,
then copy it again or save it as a PNG. Nothing is saved unless you ask.

**Early work.** Expect rough edges.

## Download

Get `bloodsnip.exe` from the [releases page](https://github.com/tejasnafde/bloodsnip/releases) and run it. There is no
installer. The build is not signed, so Windows may warn you before it starts. It needs Microsoft's Visual C++
runtime, which many PCs already have.

To quit, right-click the tray icon.

## Keys

| Where | Key | What |
|---|---|---|
| Anywhere | Ctrl+Alt+S | Starts choosing an area |
| Anywhere | Print Screen | The same, after you turn it on (see below) |
| Choosing | Enter | Takes all screens |
| Choosing | Esc or right click | Stops |
| Editor | Ctrl+C | Copies the picture and closes the editor |
| Editor | Ctrl+S | Saves a PNG in Pictures\Screenshots |
| Editor | Ctrl+Z | Undoes the last step |

The editor has arrows, boxes, a pen, text, blur, numbers and a crop.

### Print Screen

Windows 11 opens its own Snipping Tool with this key. To give the key to Bloodsnip, right-click the tray icon and
choose **Use Print Screen**. Choose it again to give the key back. This switches the same setting as Settings >
Accessibility > Keyboard, and it stays switched after Bloodsnip quits, so give the key back before you remove Bloodsnip.

## Limits

- **Blur is not a safe way to hide a secret.** Cut it off, or cover it.
- It takes areas and whole screens. It does not pick a window, scroll, or record video.
- The next picture you open in the editor replaces the one that is there.

## What was tested

On one Windows 11 26H2 laptop with two screens, at 100% and 125% scale. A script moved the mouse pointer and
pressed the keys:

- **Use Print Screen** in the tray menu, clicked on and off twice. The key opened Bloodsnip while it was on, and the
  Snipping Tool while it was off.
- Ctrl+Alt+S, Esc, Enter, and dragging on each screen and across both. The pixels on the clipboard matched the screen.
- The preview, and opening the editor from it.
- Arrow, box, pen, text, number, blur, crop and undo, and copying the result.
- Saving a PNG. Its pixels matched the editor.
- Quitting. It used 5 MB of private memory after five pictures.

For every change, Windows Server 2025 in CI takes a picture, compares it with the screen, draws an arrow, saves
and copies it, and looks for leaks.

**Not tested:** the editor on a scaled screen, the Move tool, the rest of the tray menu, stopping with a right click,
and "Start with Windows".

## Build

You need Blood 0.0.23, Clang, the Visual Studio C++ build tools and a Windows SDK.

    blood pkg fetch
    blood test
    blood build snip.main -o bloodsnip.exe

No C is involved. `tools/check-win32.py` compares the Windows calls with the mingw-w64 headers.
See [CONTRIBUTING.md](CONTRIBUTING.md) for the other checks, and what CI proves.

## Licence

MIT. Marks, painting, undo and the PNG writer come from [clottr](THIRD-PARTY.md), also MIT.
