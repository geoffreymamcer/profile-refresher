# Run by GitHub Actions after the installer is built (Windows PowerShell 5.1).
# Installs silently, starts the installed app, checks the window and the task list,
# saves screenshots into publish\screenshots, then uninstalls.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms, System.Drawing

$shots = Join-Path $PWD 'publish\screenshots'
New-Item -ItemType Directory -Force $shots | Out-Null
function Shot($name) {
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $bmp.Save((Join-Path $shots "$name.png")); $g.Dispose(); $bmp.Dispose()
}

try { Set-DisplayResolution -Width 1920 -Height 1080 -Force | Out-Null } catch { Write-Host "Resolution not changed: $_" }

# --- Install ---
$setup = Join-Path $PWD 'publish\ProfileRefresher-Setup.exe'
$log = Join-Path $PWD 'publish\install.log'
$p = Start-Process $setup -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=`"$log`"" -Wait -PassThru
if ($p.ExitCode -ne 0) { throw "Installer exit code $($p.ExitCode)" }

$dir = Join-Path $env:LOCALAPPDATA 'Programs\ProfileRefresher'
foreach ($f in 'ProfileRefresher.exe', 'extension\manifest.json', 'extension\chats.js', 'unins000.exe') {
    if (!(Test-Path (Join-Path $dir $f))) { throw "Missing after install: $f" }
}
$startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Browser Profile Refresher.lnk'
if (!(Test-Path $startMenu)) { throw 'Start Menu shortcut missing' }
Write-Host "Installed to $dir"

# --- Fake "newer release" for the update test below ---
$port = 47899
$server = Start-Process powershell -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass',
    '-File', (Join-Path $PSScriptRoot 'fake-release-server.ps1'), '-Port', $port, '-SetupPath', "`"$setup`"", '-Version', '99.0.0'
Start-Sleep 3
$env:PROFILEREFRESHER_UPDATE_TEST_URL = "http://localhost:$port/release.json"

# --- Start the installed app (with no .NET on the PATH, to prove it brings its own) ---
$env:DOTNET_ROOT = $null
$app = Start-Process (Join-Path $dir 'ProfileRefresher.exe') -PassThru
$deadline = (Get-Date).AddSeconds(40)
do { Start-Sleep 1; $app.Refresh() } until ($app.HasExited -or $app.MainWindowHandle -ne 0 -or (Get-Date) -gt $deadline)
if ($app.HasExited) { throw "App exited at startup (code $($app.ExitCode))" }
if ($app.MainWindowHandle -eq 0) { Shot 'no-window'; throw 'App window did not appear' }
Start-Sleep 4
$app.Refresh()
Write-Host "Window title: $($app.MainWindowTitle)"
if ($app.MainWindowTitle -notlike '*Browser Profile Refresher*') { Shot 'wrong-window'; throw 'Unexpected window title' }
Shot '1-start'

# --- Task list ---
$AE = [System.Windows.Automation.AutomationElement]
$root = $AE::FromHandle($app.MainWindowHandle)
function Find($id) {
    $c = New-Object System.Windows.Automation.PropertyCondition($AE::AutomationIdProperty, $id)
    $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $c)
}
$combo = Find 'TaskCombo'
if (!$combo) { throw 'Task list not found' }
$ec = $combo.GetCurrentPattern([System.Windows.Automation.ExpandCollapsePattern]::Pattern)
$ec.Expand(); Start-Sleep 2
Shot '2-task-list'
$itemCond = New-Object System.Windows.Automation.PropertyCondition($AE::ControlTypeProperty, [System.Windows.Automation.ControlType]::ListItem)
$items = @($combo.FindAll([System.Windows.Automation.TreeScope]::Descendants, $itemCond))
$shown = @()
foreach ($i in $items) {
    Write-Host ("  task item: '{0}' offscreen={1} enabled={2}" -f $i.Current.Name, $i.Current.IsOffscreen, $i.Current.IsEnabled)
    if ($i.Current.IsEnabled) { $shown += $i.Current.Name }
}
$expected = 'Refresh one tab', "Post I'm hosting in the global chat", 'Autopilot mode'
if (($shown -join '|') -ne ($expected -join '|')) { throw "Task list is '$($shown -join '|')', expected '$($expected -join '|')'" }

$auto = $items | Where-Object { $_.Current.Name -eq 'Autopilot mode' }
$auto.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern).Select()
$ec.Collapse(); Start-Sleep 2
Shot '3-autopilot'
foreach ($id in 'GameGuardCheck', 'GameAppsBox', 'AutoRefreshCheck', 'AutoRefreshMinutesBox', 'FocusModeRadio', 'MultitaskModeRadio', 'ReplyList', 'HostingEveryBox', 'TelegramCheck', 'TabMatchBox', 'StartButton', 'LogList') {
    $e = Find $id
    if (!$e -or $e.Current.IsOffscreen -and $id -in 'StartButton', 'LogList') { throw "Autopilot: '$id' not available" }
}
Write-Host 'Autopilot settings are shown.'

# --- Open all profiles with the extension ---
# A fake Chrome data folder: "Profile 7" has our extension (loaded from the installed folder), "Profile 8" doesn't.
$chromeExe = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe") |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if ($chromeExe) {
    Get-Process chrome -ErrorAction SilentlyContinue | Stop-Process -Force
    $ud = Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data'
    New-Item -ItemType Directory -Force (Join-Path $ud 'Profile 7'), (Join-Path $ud 'Profile 8'), (Join-Path $ud 'Profile 9') | Out-Null
    @{ profile = @{ info_cache = @{ 'Profile 7' = @{ name = 'test-a' }; 'Profile 8' = @{ name = 'test-without' }; 'Profile 9' = @{ name = 'test-b' } } } } |
        ConvertTo-Json -Depth 5 | Set-Content (Join-Path $ud 'Local State') -Encoding UTF8
    $extDir = Join-Path $dir 'extension'
    @{ extensions = @{ settings = @{ abcdefghijklmnopabcdefghijklmnop = @{ path = $extDir; location = 4; state = 1 } } } } |
        ConvertTo-Json -Depth 6 | Set-Content (Join-Path $ud 'Profile 7\Secure Preferences') -Encoding UTF8
    Copy-Item (Join-Path $ud 'Profile 7\Secure Preferences') (Join-Path $ud 'Profile 9\Secure Preferences')
    '{}' | Set-Content (Join-Path $ud 'Profile 8\Secure Preferences') -Encoding UTF8

    # Site and a short wait between profiles (typed into the app's fields).
    (Find 'OpenSiteBox').GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue('example.com')
    (Find 'OpenGapBox').GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue('6')
    (Find 'OpenAllButton').GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
    # The first chrome.exe stays (it becomes the browser). A later one hands its profile over to the running
    # browser and exits at once, so the second profile is checked through the app's log instead.
    $logCond = New-Object System.Windows.Automation.PropertyCondition($AE::ControlTypeProperty, [System.Windows.Automation.ControlType]::ListItem)
    function OpenLog { @((Find 'LogList').FindAll([System.Windows.Automation.TreeScope]::Descendants, $logCond) |
        ForEach-Object { $_.Current.Name } | Where-Object { $_ -like '*Open all:*' }) }
    $a = $null
    $deadline = (Get-Date).AddSeconds(45)
    do {
        Start-Sleep 1
        $procs = @(Get-CimInstance Win32_Process -Filter "Name='chrome.exe'")
        if (!$a) { $a = $procs | Where-Object { $_.CommandLine -like '*--profile-directory=*Profile 7*' } | Select-Object -First 1 }
        $log = OpenLog
    } until (($a -and ($log -like '*opened test-b (2 of 2)*')) -or (Get-Date) -gt $deadline)
    Shot '4a-open-all'
    $log | ForEach-Object { Write-Host "  app log: $_" }
    if (!$a) { throw 'Open all did not open the first profile with the extension' }
    if (!($log -like '*opened test-b (2 of 2)*')) { throw 'Open all did not open the second profile' }
    if ($log -like '*test-without*') { throw 'Open all opened a profile without the extension' }
    if ($a.CommandLine -notlike '*https://example.com*') { throw "The site was not opened: $($a.CommandLine)" }
    $t = { param($line) [datetime]::ParseExact($line.Substring(0, 8), 'HH:mm:ss', $null) }
    $apart = ((& $t ($log -like '*opened test-b*')[0]) - (& $t ($log -like '*opened test-a*')[0])).TotalSeconds
    Write-Host "Open all launched: $($a.CommandLine)"
    Write-Host "Second profile opened $apart s after the first (wait set to 6 s; log has whole seconds)"
    if ($apart -lt 5) { throw 'Profiles were not opened with the wait in between' }
    Start-Sleep 6
    Get-Process chrome -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep 2
    # Bring the app back to the front for the update test.
    Add-Type -Name W -Namespace U -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);'
    [U.W]::SetForegroundWindow($app.MainWindowHandle) | Out-Null
} else {
    Write-Host 'Chrome is not installed on this machine: Open all test skipped.'
}

# --- Update: the banner appears, Update now installs it and the app comes back by itself ---
$banner = $null
$deadline = (Get-Date).AddSeconds(30)
do { Start-Sleep 1; $banner = Find 'UpdateNowButton' } until (($banner -and !$banner.Current.IsOffscreen) -or (Get-Date) -gt $deadline)
if (!$banner -or $banner.Current.IsOffscreen) { Shot 'no-update-banner'; throw 'Update banner did not appear' }
$title = Find 'UpdateTitle'
Write-Host "Update banner: $($title.Current.Name)"
if ($title.Current.Name -notlike '*v99.0.0*') { throw 'Update banner shows the wrong version' }
Shot '4-update-banner'

$oldPid = $app.Id
(Find 'UpdateNowButton').GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
if (!$app.WaitForExit(90000)) { Shot 'update-not-closing'; throw 'App did not close for the update' }
Write-Host 'App closed for the update.'

$exe = Join-Path $dir 'ProfileRefresher.exe'
$new = $null
$deadline = (Get-Date).AddSeconds(120)
do {
    Start-Sleep 2
    $new = Get-Process ProfileRefresher -ErrorAction SilentlyContinue |
        Where-Object { $_.Id -ne $oldPid -and $_.Path -eq $exe -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
} until ($new -or (Get-Date) -gt $deadline)
if (!$new) { Shot 'no-relaunch'; throw 'App did not start again after the update' }
Start-Sleep 4
Shot '5-after-update'
Write-Host "App started again after the update (pid $($new.Id))."
$app = $new

# --- Close and uninstall ---
$app.CloseMainWindow() | Out-Null
if (!$app.WaitForExit(15000)) { $app.Kill(); throw 'App did not close' }
Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
$u = Start-Process (Join-Path $dir 'unins000.exe') -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait -PassThru
if ($u.ExitCode -ne 0) { throw "Uninstaller exit code $($u.ExitCode)" }
Start-Sleep 3
if (Test-Path (Join-Path $dir 'ProfileRefresher.exe')) { throw 'App still there after uninstall' }
Write-Host 'Smoke test passed.'
