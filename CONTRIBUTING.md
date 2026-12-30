# Contributing

Bug reports and small pull requests are welcome. For a big change, open an issue first.

## Tools

- [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23)
- To build on Windows: Clang, the Visual Studio C++ build tools and a Windows SDK

## Check, test, build

From the root of the repo:

```powershell
blood pkg fetch
blood check
blood test
blood build snip.main -o bloodsnip.exe
```

`blood pkg fetch` gets Blood's PNG reader, which only a test uses. The first three commands also work on a Mac.

If you change a declaration in `lib/winapi`, compare it with the Windows headers. This needs Python and clang++, and a shell such as Git Bash:

```sh
tools/fetch-reference.sh
python tools/check-win32.py reference/mingw-w64/mingw-w64-headers clang++
```

`tools/smoke.ps1 -Exe bloodsnip.exe` takes pictures of a test window, draws, saves and copies. It minimises your windows, replaces the clipboard and leaves a PNG in Pictures\Screenshots. Quit any running Bloodsnip first.

`lib/core` comes unchanged from [clottr](THIRD-PARTY.md). Please keep it that way, and put changes in the other folders.

## What CI proves

Every pull request runs all of the above on a Windows Server 2025 machine with one screen. It proves that the code builds, that the unit tests pass, that the declarations match the headers, that a picture on the clipboard equals the screen, that an arrow is drawn, saved and copied, and that idle use and leaks stay under the limits in `tools/smoke.ps1`.

It does not prove that it works on Windows 11, on several screens or on a scaled one. The script posts messages to the windows, so real keys and a real mouse are not covered either. Say in the pull request what you tried yourself.
