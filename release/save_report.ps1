# Buckshot Roulette VR - save a playtest report WITHOUT starting the game (for when the game crashes at start or will not start).
# Started by "BRVR - save playtest report.bat" in the game folder. It does what the pause menu's "Save report" does:
# the newest 20 game logs, the VR mod's settings, the Windows crash entries of the game (last 14 days) and a little system info
# go into a zip on the Desktop, in the folder "Buckshot VR playtest", with a notes file next to it. Nothing is sent anywhere.
$ErrorActionPreference = 'SilentlyContinue'
$data = Join-Path $env:APPDATA 'Godot\app_userdata\Buckshot Roulette'
$stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
$desk = [Environment]::GetFolderPath('Desktop')
if (-not $desk) { $desk = $env:USERPROFILE }
$out = Join-Path $desk 'Buckshot VR playtest'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$tmp = Join-Path $env:TEMP "BRVR-report_$stamp"
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'logs') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'vr_mod') | Out-Null

if (-not (Test-Path $data)) {
    Write-Host "The game's data folder was not found: $data"
    Write-Host "Has the game been started at least once on this PC?"
    exit 1
}
Get-ChildItem (Join-Path $data 'logs') -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 20 |
    ForEach-Object { Copy-Item $_.FullName -Destination (Join-Path $tmp 'logs') }
Get-ChildItem (Join-Path $data 'vr_mod') -File | Where-Object { $_.Extension -eq '.cfg' -or $_.Extension -eq '.txt' } |
    ForEach-Object { Copy-Item $_.FullName -Destination (Join-Path $tmp 'vr_mod') }

$evFile = Join-Path $tmp 'windows_crash_events.txt'
$ev = Get-WinEvent -FilterHashtable @{LogName = 'Application'; StartTime = (Get-Date).AddDays(-14)} |
    Where-Object { ($_.ProviderName -eq 'Application Error' -or $_.ProviderName -eq 'Windows Error Reporting' -or $_.ProviderName -eq 'Application Hang') -and $_.Message -like '*Buckshot*' } |
    Select-Object -First 30
if ($ev) { $ev | Format-List TimeCreated, ProviderName, Id, Message | Out-File -Encoding utf8 -Width 400 $evFile }
else { 'No Application Error entries of the game in the last 14 days.' | Out-File -Encoding utf8 $evFile }

$os = (Get-CimInstance Win32_OperatingSystem).Caption
$gpu = (Get-CimInstance Win32_VideoController | ForEach-Object { $_.Name }) -join ', '
@(
    'Buckshot Roulette VR playtest report (saved OUTSIDE the game, with "BRVR - save playtest report.bat")',
    "saved: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') (UTC $((Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss')))",
    "OS: $os $([Environment]::OSVersion.Version)",
    "GPU: $gpu"
) | Out-File -Encoding utf8 (Join-Path $tmp 'system.txt')

$zipName = "BRVR-report_$stamp.zip"
$zip = Join-Path $out $zipName
Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $zip -Force

$marks = @()
$mf = Join-Path $data 'vr_mod\playtest_marks.txt'
if (Test-Path $mf) { $marks = Get-Content $mf | Select-Object -Last 20 }
$notes = @(
    'BUCKSHOT ROULETTE VR - PLAYTEST NOTES',
    "Send this file together with $zipName",
    '',
    'Your name (or Discord):',
    'Headset and connection (Virtual Desktop / Link cable / Air Link / SteamVR):',
    'What you played (single player / multiplayer host / multiplayer guest):',
    'Were the other players in VR with this mod? (yes / no / some):',
    'Did the game crash or freeze? About when, and what were you doing:',
    '',
    'MARKS - the newest marks you made (right stick click / pause menu Mark). Write what happened at each:'
)
if ($marks.Count -eq 0) { $notes += '  (no marks found)' }
foreach ($m in $marks) { $notes += ''; $notes += $m; $notes += '  What happened:'; $notes += '  What you expected:' }
$notes += ''
$notes += 'OTHER THINGS YOU NOTICED (odd, uncomfortable, confusing, too hard, nice) - roughly when:'
$notes += '-'
$notes | Out-File -Encoding utf8 (Join-Path $out "BRVR-notes_$stamp.txt")

Remove-Item -Recurse -Force $tmp
if (Test-Path $zip) {
    Write-Host ''
    Write-Host "Saved: $zip"
    Write-Host "Fill in BRVR-notes_$stamp.txt next to it, then send both files."
    Start-Process explorer.exe $out
} else {
    Write-Host 'The report could not be saved.'
}
