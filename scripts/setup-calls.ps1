# Lets an Echo Show 5 (1st generation) take the iPhone's calls. For Windows; the same steps and checks
# as setup-calls.sh, which is for macOS and Linux. Change both together.
#
#   powershell -ExecutionPolicy Bypass -File setup-calls.ps1          set it up
#   powershell -ExecutionPolicy Bypass -File setup-calls.ps1 -Undo    put everything back
#
# Run setup-kiosk.ps1 first. Connect the Echo Show by USB with USB debugging and "Rooted debugging" on.
# See setup-calls.sh for what it does. scripts/calls-device.sh does the part on the device.
#
# Written for Windows PowerShell 5.1, which comes with Windows: ASCII only, and no double quotes in
# what is passed to adb, because 5.1 does not escape them.
param([switch]$Undo)

$ErrorActionPreference = 'Stop'
$Pkg = 'io.github.muserooms'
$Files = 'calls-device.sh', 'callaudio', 'callaudio.rc', 'MuseRoomsHfpClient.apk', 'MuseRoomsVoiceCapable.apk', 'MuseRoomsPbapClient.apk'
$DeviceTmp = '/data/local/tmp/muserooms-calls'
# Filled in by scripts/stamp-setup.sh when a release is made: the tag, and name=sha256 per file.
$Release = ''
$FileSums = ''

$script:Problems = 0
$script:AdbCode = 0
$script:AdbExe = $null
$script:Rooted = $false
$tmp = $null
$rc = 0

function Step($text) { Write-Host "== $text" }
function Ok($text) { Write-Host "  OK  $text" }
function Ng($text) { Write-Host "  NG  $text"; $script:Problems++ }
function Stop-IfProblems {
    if ($script:Problems -gt 0) {
        throw "$($script:Problems) problem(s) above. Nothing was changed: fix them and run this again."
    }
}

# Runs adb and returns its output as one string; the exit code is left in $script:AdbCode.
function Invoke-Adb {
    $ErrorActionPreference = 'Continue'   # 5.1 turns what a program writes to stderr into errors
    $out = & $script:AdbExe @args 2>$null
    $script:AdbCode = $LASTEXITCODE
    return ((@($out) | ForEach-Object { "$_" }) -join "`n").Replace("`r", '').Trim()
}
# -n: adb must not read the answer typed for this script.
function Invoke-Shell([string]$command) { return Invoke-Adb shell -n $command }
function Get-Prop([string]$name) { return Invoke-Shell "getprop $name" }

# HTTPS only, redirects included.
function Get-File([string]$file, [string]$url) {
    $ErrorActionPreference = 'Continue'
    & $script:CurlExe --proto '=https' --proto-redir '=https' --tlsv1.2 -fsSL -o $file $url
    return $LASTEXITCODE -eq 0
}
# Not Get-FileHash: 5.1 cannot find it when it is started from PowerShell 7.
function Get-Sha([string]$file) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $stream = [IO.File]::OpenRead($file)
    try { return ([BitConverter]::ToString($sha.ComputeHash($stream)) -replace '-', '').ToLowerInvariant() }
    finally { $stream.Dispose(); $sha.Dispose() }
}

# Runs the device's part. Its words are left in $script:Said; true when it succeeded.
function Test-OnDevice([string]$what) {
    $lines = @((Invoke-Shell "sh $DeviceTmp/calls-device.sh $what; echo exit=`$?") -split "`n")
    $script:Said = ($lines | Where-Object { $_ -notmatch '^exit=\d+$' }) -join "`n"
    return $lines[-1] -ceq 'exit=0'
}

# Whether Developer options > Rooted debugging is on, as the service behind it says.
function Test-RootSetting { return (Invoke-Shell 'service call adbroot_service 2') -match '00000000 00000001' }

try {
    # --- 1. Checks: nothing is changed until all of them pass ----------------------------------
    Step 'Checking before starting'
    if (-not $Release) {
        throw 'This is the source copy. Take setup-calls.ps1 from https://github.com/muserooms/echo/releases/latest'
    }
    # curl.exe, not curl: in Windows PowerShell curl is another command.
    $curlName = if ($env:OS -eq 'Windows_NT') { 'curl.exe' } else { 'curl' }
    $found = Get-Command $curlName -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { $script:CurlExe = $found.Source; Ok 'curl' }
    else { Ng 'curl was not found: it comes with Windows 10 (1803) and later.' }

    if ($env:ADB) { $script:AdbExe = $env:ADB }
    else {
        $found = Get-Command adb -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { $script:AdbExe = $found.Source }
        elseif ($env:LOCALAPPDATA) {
            $sdkAdb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
            if (Test-Path -LiteralPath $sdkAdb) { $script:AdbExe = $sdkAdb }
        }
    }
    if ($script:AdbExe) { Ok 'adb' }
    else { Ng 'adb was not found: run "winget install Google.PlatformTools", open a new PowerShell window, and run this again.' }
    Stop-IfProblems

    $states = @((Invoke-Adb devices) -split "`n" | Select-Object -Skip 1 |
        Where-Object { $_ -match "`t" } | ForEach-Object { ($_ -split "`t")[1].Trim() })
    $state = if ($states.Count) { Invoke-Adb get-state } else { '' }
    if ($states.Count -eq 0) {
        Ng 'No device is connected: check the USB cable, that USB debugging is on, and the USB driver.'
    } elseif ($states.Count -gt 1 -and -not $env:ANDROID_SERIAL) {
        Ng "$($states.Count) devices are connected: leave only the Echo Show, or set ANDROID_SERIAL."
    } elseif ($state -ne 'device') {
        if ($states -match 'unauthorized') {
            Ng 'The Echo Show has not allowed this computer: allow USB debugging on its screen.'
        } else { Ng "The device is not ready (it says '$($states -join ' ')'): start LineageOS on it." }
    } else { Ok 'One device is connected, and USB debugging is allowed' }
    Stop-IfProblems

    $model = Get-Prop 'ro.product.device'
    if ($model -ceq 'checkers') { Ok 'Echo Show 5, 1st generation (checkers)' }
    elseif ($model -ceq 'cronos') { Ng 'Calls work on the 1st generation (checkers) only. This is the 2nd (cronos).' }
    else { Ng "This is not an Echo Show 5 (it says '$model')." }
    # No other check, and no adb root, on a machine this script is not for.
    Stop-IfProblems
    if ((Get-Prop 'sys.boot_completed') -eq '1') { Ok 'The device has finished starting' }
    else { Ng 'The device is still starting: wait a little.' }
    Stop-IfProblems

    $script:Rooted = $true
    $null = Invoke-Adb root
    # adb drops the connection for a moment here; with the setting on, wait until it is root.
    $uid = ''
    for ($i = 0; $i -lt 10; $i++) {
        Start-Sleep -Seconds 1
        $uid = Invoke-Shell 'id -u'
        if ($uid -eq '0' -or ($uid -and -not (Test-RootSetting))) { break }
    }
    if ($uid -eq '0') { Ok 'Rooted debugging is on' }
    else { Ng 'Rooted debugging is off: turn it on in Settings > System > Advanced > Developer options.' }
    Stop-IfProblems

    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('muserooms-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $tmp
    foreach ($f in $Files) {
        $want = [regex]::Match($FileSums, '(?:^| )' + [regex]::Escape($f) + '=([0-9a-f]{64})(?: |$)').Groups[1].Value
        if (-not $want) { throw "This script has no checksum for $f." }
        $file = Join-Path $tmp $f
        $local = Join-Path $PSScriptRoot $f
        if (Test-Path -LiteralPath $local) { Copy-Item -LiteralPath $local -Destination $file }
        elseif (-not (Get-File $file "https://github.com/muserooms/echo/releases/download/$Release/$f")) {
            throw "Could not download $f from GitHub."
        }
        if ((Get-Sha $file) -cne $want) { throw "$f is not the file of release $Release. Nothing was changed." }
    }
    Ok "The files are those of release $Release"
    # Only into the folder for temporary files, which is emptied again.
    $null = Invoke-Shell "rm -rf $DeviceTmp && mkdir -p $DeviceTmp"
    if ($script:AdbCode -ne 0) { throw 'Could not copy to the device.' }
    foreach ($f in $Files) {
        $null = Invoke-Adb push (Join-Path $tmp $f) "$DeviceTmp/$f"
        if ($script:AdbCode -ne 0) { throw "Could not copy $f to the device." }
    }
    $good = Test-OnDevice $(if ($Undo) { 'check-undo' } else { 'check' })
    Write-Host $script:Said
    if (-not $good) { throw 'See NG above. Nothing was changed: fix it and run this again.' }

    # --- 2. The device -------------------------------------------------------------------------
    $asks = -not [Console]::IsInputRedirected
    if ($asks -and -not $Undo) {
        Write-Host "This changes Android's Bluetooth on the Echo Show. If something goes wrong, Bluetooth or the sound"
        Write-Host 'may stop until you run this with -Undo. You do this at your own risk.'
        if ((Read-Host 'Go on? [y/N]') -notmatch '^\s*y') { throw 'Stopped. Nothing was changed.' }
    }
    if ($Undo) { Step 'Putting everything back' } else { Step 'Setting up calls (as root)' }
    $good = Test-OnDevice $(if ($Undo) { 'undo' } else { 'install' })
    Write-Host ($script:Said -replace '--undo', '-Undo')
    if (-not $good) { throw 'See above.' }

    # --- 3. Rooted debugging, restart ----------------------------------------------------------
    Step 'Finishing'
    $rootOff = $false
    if ($asks) {
        Write-Host 'The setup no longer needs Rooted debugging. Off is safer: with it on, an allowed computer can'
        Write-Host 'change anything on the Echo Show. USB debugging stays on either way.'
        $rootOff = (Read-Host 'Turn Rooted debugging off? [Y/n]') -notmatch '^\s*n'
    }
    if ($rootOff) {
        # LineageOS keeps the switch in this file and reads it when the device starts.
        $null = Invoke-Shell '[ ! -f /data/adbroot/enabled ] || printf 0 > /data/adbroot/enabled'
        if ($script:AdbCode -ne 0) { Write-Host 'WARNING: could not turn Rooted debugging off: turn it off in Developer options.' }
    }
    $null = Invoke-Adb reboot
    Write-Host 'Restarting the Echo Show. This takes a minute or two...'
    Start-Sleep -Seconds 10
    for ($i = 0; (Get-Prop 'sys.boot_completed') -ne '1'; $i++) {
        if ($i -ge 60) { throw 'The Echo Show did not come back over USB. Look at its screen.' }
        Start-Sleep -Seconds 3
    }
    if ((Invoke-Shell "pm path $Pkg") -notmatch '^package:') { throw 'MuseRooms is not there after the restart.' }
    if ($Undo) { Write-Host 'Done. Calls stay on the iPhone again.' }
    else {
        Step 'Checking after the restart'
        for ($i = 1; -not (Test-OnDevice 'status'); $i++) {
            if ($i -ge 10) {
                Write-Host $script:Said
                throw 'Calls are not ready. Run this again with -Undo to put everything back.'
            }
            Start-Sleep -Seconds 6
        }
        Write-Host $script:Said
        Write-Host ''
        Write-Host 'Done. If the iPhone is not connected, connect it in its Bluetooth settings. For the names of callers,'
        Write-Host 'turn on "Sync Contacts" for the Echo Show there. Then call the iPhone to try it.'
    }
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    $rc = 1
} finally {
    if ($tmp -and (Test-Path -LiteralPath $tmp)) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    if ($script:Rooted) { $null = Invoke-Shell "rm -rf $DeviceTmp"; $null = Invoke-Adb unroot }
}
exit $rc
