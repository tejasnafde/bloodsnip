<#
Starts the screenshot tool, measures it while it waits, takes a picture of a known area, compares
it with the screen, draws an arrow on it, saves it and copies it. Then it quits.
#>
param(
    [Parameter(Mandatory)] [string]$Exe,
    [int]$Seconds = 60,
    [string]$Pictures = ''
)
$ErrorActionPreference = 'Stop'

Add-Type @'
using System;
using System.Runtime.InteropServices;
public struct Rect { public int Left, Top, Right, Bottom; }
public static class Win {
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out Rect rect);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hwnd, uint msg, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] public static extern bool IsClipboardFormatAvailable(uint format);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern uint GetGuiResources(IntPtr process, uint kind);
}
'@

Add-Type -AssemblyName System.Windows.Forms, System.Drawing

$app = Start-Process $Exe -PassThru
$null = $app.Handle
Start-Sleep 5
if ($app.HasExited) { throw "The tool stopped by itself with code $($app.ExitCode)" }
$overlay = [Win]::FindWindow('Bloodsnip', 'Bloodsnip')
$preview = [Win]::FindWindow('Bloodsnip window', 'Bloodsnip preview')
$editor = [Win]::FindWindow('Bloodsnip window', 'Bloodsnip editor')
if ($overlay -eq [IntPtr]::Zero -or $preview -eq [IntPtr]::Zero -or $editor -eq [IntPtr]::Zero) { throw 'A window is missing' }

function Send($to, $message, $w = 0, $l = 0) { $null = [Win]::PostMessage($to, $message, [IntPtr]$w, [IntPtr]$l) }
function At($x, $y) { $y * 65536 + $x }

function Measure-App {
    $app.Refresh()
    [pscustomobject]@{
        PrivateMB = [math]::Round($app.PrivateMemorySize64 / 1MB, 1)
        CpuMs     = $app.TotalProcessorTime.TotalMilliseconds
        Handles   = $app.HandleCount
        Gdi       = [Win]::GetGuiResources($app.Handle, 0)
        User      = [Win]::GetGuiResources($app.Handle, 1)
    }
}

function Get-Screen($x, $y, $w, $h) {
    $image = New-Object System.Drawing.Bitmap $w, $h
    [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($x, $y, 0, 0, $image.Size)
    $image
}

function Save-Picture($name, $window) {
    if (-not $Pictures) { return }
    $r = New-Object Rect
    $null = [Win]::GetWindowRect($window, [ref]$r)
    (Get-Screen $r.Left $r.Top ($r.Right - $r.Left) ($r.Bottom - $r.Top)).Save((Join-Path (Get-Location) "$Pictures\$name.png"))
}

# This script owns the clipboard for a while, and Windows waits for the old owner before it lets the
# next program in. So the script must keep answering messages while it waits.
function Wait-Answering([int]$seconds) {
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    while ($clock.ElapsedMilliseconds -lt $seconds * 1000) {
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 10
    }
}

function Count-Differences($a, $b) {
    $n = 0
    for ($y = 0; $y -lt $a.Height; $y += 3) { for ($x = 0; $x -lt $a.Width; $x += 3) {
        if (($a.GetPixel($x, $y).ToArgb() -band 0xFFFFFF) -ne ($b.GetPixel($x, $y).ToArgb() -band 0xFFFFFF)) { $n++ }
    } }
    $n
}

$before = Measure-App
Start-Sleep $Seconds
$idle = Measure-App
$cpuPercent = ($idle.CpuMs - $before.CpuMs) / ($Seconds * 10)
Write-Host ('smoke: idle {0} MB private, {1:N3}% of one core' -f $idle.PrivateMB, $cpuPercent)

# Only the desktop may be in the pictures, which are public.
(New-Object -ComObject Shell.Application).MinimizeAll()
Start-Sleep 2
# A small window with known colours to take a picture of.
$form = New-Object System.Windows.Forms.Form -Property @{ FormBorderStyle = 'None'; StartPosition = 'Manual'; Left = 80; Top = 80; Width = 460; Height = 340; TopMost = $true; BackColor = 'White' }
$label = New-Object System.Windows.Forms.Label -Property @{ Text = 'Bloodsnip test'; Left = 60; Top = 60; Width = 260; Height = 40; BackColor = 'LightSkyBlue'; Font = (New-Object System.Drawing.Font 'Segoe UI', 18) }
$form.Controls.Add($label)
$form.Show()
[System.Windows.Forms.Application]::DoEvents()
Start-Sleep 1
[System.Windows.Forms.Application]::DoEvents()
$want = Get-Screen 100 100 400 300
if (($want.GetPixel(5, 5).ToArgb() -band 0xFFFFFF) -ne 0xFFFFFF) { throw 'The test window is not in front' }

[System.Windows.Forms.Clipboard]::Clear()
Send $overlay 0x0312 2
Start-Sleep 3
if (-not [Win]::IsWindowVisible($overlay)) { throw 'The hotkey did not open the overlay' }
Send $overlay 0x0201 1 (At 100 100)
Send $overlay 0x0200 1 (At 300 250)
Send $overlay 0x0200 1 (At 499 399)
Start-Sleep 1
Save-Picture 'overlay' $overlay
$clock = [System.Diagnostics.Stopwatch]::StartNew()
Send $overlay 0x0202 0 (At 499 399)
# 8 is CF_DIB. The clipboard was empty, so this waits for the whole picture.
while (-not [Win]::IsClipboardFormatAvailable(8) -and $clock.ElapsedMilliseconds -lt 5000) {
    [System.Windows.Forms.Application]::DoEvents()
}
if ($clock.ElapsedMilliseconds -ge 5000) { throw 'The picture did not reach the clipboard' }
Write-Host "smoke: on the clipboard $($clock.ElapsedMilliseconds) ms after the button came up"
Wait-Answering 1
if ([Win]::IsWindowVisible($overlay) -or -not [Win]::IsWindowVisible($preview)) { throw 'The preview should follow the overlay' }
# A timer that is not the preview's own must not close it.
Send $preview 0x0113 99
Wait-Answering 1
if (-not [Win]::IsWindowVisible($preview)) { throw 'A foreign timer closed the preview' }
$got = [System.Windows.Forms.Clipboard]::GetImage()
# The preview only stays for a few seconds.
Send $preview 0x0202
Wait-Answering 2
if (-not [Win]::IsWindowVisible($editor)) { throw 'A click on the preview did not open the editor' }
if (-not $got) { throw 'There is no picture on the clipboard' }
if ($got.Width -ne 400 -or $got.Height -ne 300) { throw "The picture is $($got.Width) x $($got.Height)" }
$wrong = Count-Differences $want $got
if ($wrong) { throw "$wrong of the pixels that were compared differ from the screen" }
Write-Host 'smoke: the picture on the clipboard is what the screen showed'

# The arrow tool is chosen at the start. The picture lies in the middle, under the bar.
Send $editor 0x0201 1 (At 260 300)
Send $editor 0x0200 1 (At 420 180)
Send $editor 0x0202 0 (At 420 180)
Wait-Answering 1
Save-Picture 'editor' $editor
$folder = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'Screenshots'
Send $editor 0x0102 19
Wait-Answering 2
$file = Get-ChildItem $folder -Filter 'Screenshot *.png' -ErrorAction SilentlyContinue | Select-Object -Last 1
if (-not $file) { throw 'Nothing was saved' }
$saved = [System.Drawing.Image]::FromFile($file.FullName)
if ($saved.Width -ne 400 -or $saved.Height -ne 300) { throw "The saved picture is $($saved.Width) x $($saved.Height)" }
$marked = Count-Differences $want $saved
if (-not $marked) { throw 'The arrow is not in the saved picture' }
Write-Host "smoke: saved $($file.Name), $($file.Length) bytes, with the arrow"
Send $editor 0x0102 3
Wait-Answering 2
if ([Win]::IsWindowVisible($editor)) { throw 'Copying did not close the editor' }
if (Count-Differences $saved ([System.Windows.Forms.Clipboard]::GetImage())) { throw 'The copied picture is not the saved one' }

# Windows makes some objects of its own for the first editor. A leak grows with every picture.
$used = Measure-App
foreach ($i in 1..5) {
    Send $overlay 0x0312 2
    Wait-Answering 1
    Send $overlay 0x0201 1 (At 100 100)
    Send $overlay 0x0200 1 (At 499 399)
    Send $overlay 0x0202 0 (At 499 399)
    Wait-Answering 1
    if (-not [Win]::IsWindowVisible($preview)) { throw "Picture $i has no preview" }
    Send $preview 0x0202
    Wait-Answering 1
    if (-not [Win]::IsWindowVisible($editor)) { throw "Picture $i did not open the editor" }
    Send $editor 0x0201 1 (At 260 300)
    Send $editor 0x0200 1 (At 420 180)
    Send $editor 0x0202 0 (At 420 180)
    Send $editor 0x0102 3
    Wait-Answering 1
    if ([Win]::IsWindowVisible($editor)) { throw "Picture $i did not close the editor" }
}
$form.Close()

$more = Measure-App
Write-Host "smoke: after one picture $($used.PrivateMB) MB private, after six $($more.PrivateMB) MB"
$before, $idle, $used, $more | Format-Table | Out-String | Write-Host
Send $overlay 0x0010
if (-not $app.WaitForExit(5000)) { $app.Kill(); throw 'The tool did not quit' }
if ($app.ExitCode -ne 0) { throw "The tool quit with code $($app.ExitCode)" }
if ($idle.PrivateMB -gt 10) { throw "Idle memory is $($idle.PrivateMB) MB; the limit is 10" }
if ($cpuPercent -gt 0.1) { throw 'Idle CPU is above 0.1% of one core' }
if ($more.Gdi - $used.Gdi -gt 1 -or $more.User - $used.User -gt 1) { throw 'The tool leaks GDI or USER objects' }
if ($more.PrivateMB - $used.PrivateMB -gt 1) { throw 'The tool leaks memory' }
Write-Host 'smoke: ok'
