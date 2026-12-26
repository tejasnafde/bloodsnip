# Bloodsnip

A small screenshot tool for Windows 11, written in [Blood](https://blood-lang.org).

Press **Print Screen** or **Ctrl+Alt+S**, drag, and paste: the picture is on the clipboard when the
mouse button comes up. A small preview stays for six seconds. Click it to draw on the picture.

**Early work.** Windows CI takes a picture, compares it with the screen, draws an arrow, saves and
copies it. It runs on Windows Server 2025 with one screen. Nobody has used it on Windows 11 yet, on
several screens, or on a scaled one.

## Keys

| Where | Key | What |
|---|---|---|
| Choosing | Enter | Takes all screens |
| Choosing | Esc or right click | Stops |
| Editor | Ctrl+C | Copies the picture and closes the editor |
| Editor | Ctrl+S | Saves a PNG in Pictures\Screenshots |
| Editor | Ctrl+Z | Undoes the last step |

The editor has arrows, boxes, a pen, text, blur, numbers and a crop. **Blur is not a safe way to hide
a secret**: cut it off, or cover it.

Print Screen stays with another program that took it first. Ctrl+Alt+S works either way.

## Build

You need Blood 0.0.23, Clang, the Visual Studio C++ build tools and a Windows SDK.

    blood test
    blood build snip.main -o bloodsnip.exe

No C is involved. `tools/check-win32.py` compares the Windows calls with the mingw-w64 headers.

## Licence

MIT. Marks, painting, undo and the PNG writer come from [clottr](THIRD-PARTY.md), also MIT.
