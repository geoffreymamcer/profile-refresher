# Checks GameGuard.GameInFront on a real desktop (run with pwsh 7 by GitHub Actions).
$ErrorActionPreference = 'Stop'
Add-Type -Path (Join-Path $PSScriptRoot '..\GameGuard.cs') -ReferencedAssemblies System.Diagnostics.Process, System.Linq, System.Collections, System.Runtime.InteropServices, System.Console, System.ComponentModel.Primitives
Add-Type -Name F -Namespace U -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();'

function Window($style, $state) {
    $code = "Add-Type -AssemblyName System.Windows.Forms; `$f = New-Object Windows.Forms.Form; `$f.Text = 'gg-test';" +
            " `$f.FormBorderStyle = '$style'; `$f.WindowState = '$state'; `$f.TopMost = `$true; [Windows.Forms.Application]::Run(`$f)"
    $p = Start-Process powershell -PassThru -ArgumentList '-NoProfile', '-Command', $code
    $deadline = (Get-Date).AddSeconds(20)
    do { Start-Sleep -Milliseconds 500; $p.Refresh() } until ($p.MainWindowHandle -ne 0 -or (Get-Date) -gt $deadline)
    Start-Sleep 1
    [U.F]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
    Start-Sleep 1
    return $p
}
$none = [System.Collections.Generic.List[string]]::new()
$fails = 0
function Check($name, $got, $wantGame) {
    $ok = ($null -ne $got) -eq $wantGame
    if (!$ok) { $script:fails++ }
    Write-Host ("{0} {1}: detected = '{2}'" -f ($(if ($ok) { 'PASS' } else { 'FAIL' }), $name, $got))
}

$p = Window 'None' 'Maximized'          # borderless full screen, like most games
Check 'borderless full-screen window' ([ProfileRefresher.GameGuard]::GameInFront($none)) $true
$p.Kill(); Start-Sleep 1

$p = Window 'Sizable' 'Maximized'       # a normal maximized window stops at the taskbar
Check 'normal maximized window' ([ProfileRefresher.GameGuard]::GameInFront($none)) $false

$list = [System.Collections.Generic.List[string]]::new(); $list.Add('powershell')
Check 'window of a program in the list' ([ProfileRefresher.GameGuard]::GameInFront($list)) $true
$p.Kill()

if ($fails) { throw "$fails game guard check(s) failed" }
Write-Host 'Game guard test passed.'
