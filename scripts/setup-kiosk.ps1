# Sets up an Echo Show running LineageOS as a MuseRooms kiosk, in one go. For Windows; the same
# steps and checks as setup-kiosk.sh, which is for macOS and Linux. Change both together.
#
#   powershell -ExecutionPolicy Bypass -File setup-kiosk.ps1
#   powershell -ExecutionPolicy Bypass -File setup-kiosk.ps1 -Apk <muserooms.apk>   an APK of your own
#
# Connect the Echo Show by USB with USB debugging and "Rooted debugging" on, and run it. See
# setup-kiosk.sh for what it does. It changes nothing unless every check passes, installs only what
# it has checked, and stops at the first step that fails. To undo the kiosk, see docs/manual.md.
#
# Written for Windows PowerShell 5.1, which comes with Windows: ASCII only, and no double quotes in
# what is passed to adb, because 5.1 does not escape them.
param([string]$Apk)

$ErrorActionPreference = 'Stop'
$Pkg = 'io.github.muserooms'
$Owner = "$Pkg/.kiosk.KioskAdminReceiver"
$Overlays = 'MuseRoomsNoBars', 'MuseRoomsVolumePanel', 'MuseRoomsBtCoverArt'
$AppRepo = 'muserooms/android'
# SHA-256 of the certificate MuseRooms releases are signed with (docs/install.md of the app).
$AppCert = 'e901ffb4561804868e9d433bbaf5b4e73bc75b933afba733fa42d6f426b0cd18'
# Filled in by scripts/stamp-setup.sh when a release is made: the tag, and name=sha256 per overlay.
$Release = ''
$OverlaySums = ''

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
function ConvertTo-Sha($data) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($data)) -replace '-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}
# Not Get-FileHash: 5.1 cannot find it when it is started from PowerShell 7.
function Get-Sha([string]$file) {
    $stream = [IO.File]::OpenRead($file)
    try { return ConvertTo-Sha $stream } finally { $stream.Dispose() }
}

function Test-Installed { return (Invoke-Shell "pm path $Pkg") -match '^package:' }

# The package that owns the device, if any. Android 11's dpm cannot list owners.
function Get-Owner {
    $m = [regex]::Match((Invoke-Shell 'dumpsys device_policy'), '(?s)Device Owner:(.*?)User ID:')
    if (-not $m.Success) { return '' }
    return [regex]::Match($m.Groups[1].Value, '(?m)^\s*package=(\S+)').Groups[1].Value
}

function Get-FreeMb([string]$path) {
    $lines = @((Invoke-Shell "df -k $path") -split "`n")
    if ($lines.Count -lt 2) { return 0 }
    $cols = @($lines[1].Trim() -split '\s+')
    if ($cols.Count -lt 4 -or $cols[3] -notmatch '^\d+$') { return 0 }
    return [int][math]::Floor([long]$cols[3] / 1024)
}

# Never while a conversation is on: the last call or wake line must be a listening or an end.
function Test-InCall {
    if (-not (Test-Installed)) { return $false }
    $last = @((Invoke-Shell "dumpsys activity service $Pkg/$Pkg.service.MuseRoomsService") -split "`n" |
        Where-Object { $_ -match 'Z (call|wake) ' }) | Select-Object -Last 1
    if (-not $last) { return $false }
    return $last -notmatch ('wake listening|wake mic_muted|after_hangup|user_hangup|idle_timeout|end_word|' +
        'remote_stop|remote_end|overall_timeout|no_speech|back_button|phone_away')
}
function Assert-NoCall { if (Test-InCall) { throw 'A conversation may be on. Run this again after it ends.' } }

# SHA-256 of the certificate Android verified the installed MuseRooms against, from the package
# manager's own record (a binary file from Android 12 on). Empty when it cannot be read.
function Get-InstalledCert {
    $xml = Invoke-Shell 'abx2xml /data/system/packages.xml - 2>/dev/null || cat /data/system/packages.xml'
    $block = [regex]::Match($xml, '(?s)<package name="' + [regex]::Escape($Pkg) + '" .*?</package>').Value
    $index = [regex]::Match($block, '<cert index="(\d+)"').Groups[1].Value
    if (-not $index) { return '' }
    $hex = [regex]::Match($xml, '<cert index="' + $index + '" key="([0-9a-f]+)"').Groups[1].Value
    if (-not $hex -or $hex.Length % 2) { return '' }
    $bytes = New-Object byte[] ($hex.Length / 2)
    for ($i = 0; $i -lt $bytes.Length; $i++) { $bytes[$i] = [Convert]::ToByte($hex.Substring($i * 2, 2), 16) }
    return ConvertTo-Sha $bytes
}

# Whether Developer options > Rooted debugging is on, as the service behind it says.
function Test-RootSetting { return (Invoke-Shell 'service call adbroot_service 2') -match '00000000 00000001' }

try {
    # --- 1. Checks: nothing is changed until all of them pass ----------------------------------
    Step 'Checking before starting'
    if (-not $Release) {
        throw 'This is the source copy. Take setup-kiosk.ps1 from https://github.com/muserooms/echo/releases/latest'
    }
    if ($Apk) {
        if (-not (Test-Path -LiteralPath $Apk -PathType Leaf)) { throw "No file $Apk." }
        $Apk = (Resolve-Path -LiteralPath $Apk).ProviderPath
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
    elseif ($model -ceq 'cronos') { Ok 'Echo Show 5, 2nd generation (cronos)' }
    else { Ng "This is not an Echo Show 5 (it says '$model')." }
    # No other check, and no adb root, on a machine this script is not for.
    Stop-IfProblems

    $lineage = Get-Prop 'ro.lineage.version'
    if ($lineage) { Ok "LineageOS $lineage" } else { Ng 'The device does not run LineageOS.' }
    $api = Get-Prop 'ro.build.version.sdk'
    if ($api -match '^\d+$' -and [int]$api -ge 30) { Ok "Android API $api" }
    else { Ng "Android API $api is too old: MuseRooms needs Android 11 (API 30) or later." }
    if ((Get-Prop 'sys.boot_completed') -eq '1') { Ok 'The device has finished starting' }
    else { Ng 'The device is still starting: wait a little.' }
    if (Test-InCall) { Ng 'A conversation with Muse may be on: end it first.' } else { Ok 'No conversation is on' }

    $own = Get-Owner
    if ($own -ceq $Pkg) { Ok 'MuseRooms is already the device owner' }
    elseif ($own) { Ng "Another app manages the device ($own): remove it first." }
    else {
        $accounts = 0
        foreach ($m in [regex]::Matches((Invoke-Shell 'dumpsys account'), '(?m)^\s*Accounts: (\d+)')) {
            $accounts += [int]$m.Groups[1].Value
        }
        if ($accounts -eq 0) { Ok 'No account on the device' }
        else { Ng "The device has $accounts account(s): remove them in Settings > Accounts." }
    }
    $data = Get-FreeMb '/data'
    if ($data -ge 300) { Ok "Free space: $data MB" } else { Ng "Only $data MB is free on the device: 300 MB is needed." }
    $sys = Get-FreeMb '/'
    if ($sys -ge 5) { Ok "Free space in the system area: $sys MB" }
    else { Ng "Only $sys MB is free in the system area: 5 MB is needed." }

    $script:Rooted = $true
    $null = Invoke-Adb root
    # adb drops the connection for a moment here; with the setting on, wait until it is root.
    $uid = ''
    for ($i = 0; $i -lt 10; $i++) {
        Start-Sleep -Seconds 1
        $uid = Invoke-Shell 'id -u'
        if ($uid -eq '0' -or ($uid -and -not (Test-RootSetting))) { break }
    }
    if ($uid -eq '0') {
        Ok 'Rooted debugging is on'
        if (-not $Apk -and (Test-Installed)) {
            if ((Get-InstalledCert) -ceq $AppCert) { Ok 'The installed MuseRooms is a release build' }
            else { Ng 'The installed MuseRooms is not a release build and cannot be updated: uninstall it first (its pairing and settings are lost).' }
        }
    } else { Ng 'Rooted debugging is off: turn it on in Settings > System > Advanced > Developer options.' }
    Stop-IfProblems

    # --- 2. The files --------------------------------------------------------------------------
    Step 'Getting the files'
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('muserooms-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $tmp
    foreach ($o in $Overlays) {
        $want = [regex]::Match($OverlaySums, "(?:^| )$o=([0-9a-f]{64})(?: |$)").Groups[1].Value
        if (-not $want) { throw "This script has no checksum for $o.apk." }
        $file = Join-Path $tmp "$o.apk"
        $local = Join-Path $PSScriptRoot "$o.apk"
        if (Test-Path -LiteralPath $local) { Copy-Item -LiteralPath $local -Destination $file }
        else {
            Write-Host "Downloading $o.apk"
            if (-not (Get-File $file "https://github.com/muserooms/echo/releases/download/$Release/$o.apk")) {
                throw "Could not download $o.apk from GitHub."
            }
        }
        if ((Get-Sha $file) -cne $want) { throw "$o.apk is not the file of release $Release. Nothing was changed." }
    }
    Write-Host "The overlays are those of release $Release."

    $apkFile = $Apk
    if (-not $apkFile) {
        $json = Join-Path $tmp 'release.json'
        if (-not (Get-File $json "https://api.github.com/repos/$AppRepo/releases/latest")) {
            throw 'Could not reach GitHub for the newest MuseRooms.'
        }
        $prefix = "https://github.com/$AppRepo/releases/download/"
        $urls = @((Get-Content -LiteralPath $json -Raw | ConvertFrom-Json).assets |
            ForEach-Object { $_.browser_download_url } | Where-Object { $_.StartsWith($prefix, [StringComparison]::Ordinal) })
        $apkUrl = $urls | Where-Object { $_ -cmatch '/muse-rooms-v[0-9.]+\.apk$' } | Select-Object -First 1
        $sumsUrl = $urls | Where-Object { $_ -cmatch '/SHA256SUMS$' } | Select-Object -First 1
        if (-not $apkUrl -or -not $sumsUrl) { throw 'The newest MuseRooms release has no APK or SHA256SUMS.' }
        $name = $apkUrl.Substring($apkUrl.LastIndexOf('/') + 1)
        Write-Host "Downloading $name"
        $apkFile = Join-Path $tmp $name
        $sums = Join-Path $tmp 'SHA256SUMS'
        if (-not (Get-File $apkFile $apkUrl) -or -not (Get-File $sums $sumsUrl)) { throw 'Could not download MuseRooms.' }
        $want = ''
        foreach ($line in Get-Content -LiteralPath $sums) {
            if ($line -cmatch '^([0-9a-f]{64}) [ *](.+)$' -and $Matches[2] -ceq $name) { $want = $Matches[1] }
        }
        if (-not $want -or (Get-Sha $apkFile) -cne $want) { throw "$name does not match its SHA256SUMS. Nothing was changed." }
    }

    # --- 3. MuseRooms --------------------------------------------------------------------------
    $apkName = Split-Path $apkFile -Leaf
    Step "Installing $apkName"
    Assert-NoCall
    $had = Test-Installed
    $null = Invoke-Adb install -r -g $apkFile
    if ($script:AdbCode -ne 0) {
        throw 'adb install failed. If another MuseRooms (a build of your own) is on the device, uninstall it first.'
    }
    $cert = Get-InstalledCert
    if ($cert -ceq $AppCert) { Write-Host 'Installed. Signed with the MuseRooms release certificate.' }
    elseif ($Apk) {
        Write-Host "WARNING: $apkName is not signed with the MuseRooms release certificate. Going on, as you gave this file."
    } else {
        # A copy this run put there has never been started; one that was there before keeps its data.
        if (-not $had) { $null = Invoke-Adb uninstall $Pkg }
        throw "MuseRooms is not signed with the MuseRooms release certificate (found '$cert'). Stopped before giving it any control."
    }
    $null = Invoke-Shell "appops set $Pkg SYSTEM_ALERT_WINDOW allow"
    if ($script:AdbCode -ne 0) { throw 'Could not let MuseRooms show over other apps.' }

    # --- 4. Device owner -----------------------------------------------------------------------
    Step 'Making MuseRooms the device owner'
    if ($own -ceq $Pkg) { Write-Host 'Already the device owner.' }
    else {
        $out = Invoke-Shell "dpm set-device-owner $Owner 2>&1"
        if ($out -match 'Success') { Write-Host 'Done.' }
        elseif ($out -match 'ccount') {
            throw "The device has an account (Google or other): remove every account in Android's settings, then run this again."
        } else { throw "dpm set-device-owner failed: $out" }
    }

    # --- 5. Stock launcher ---------------------------------------------------------------------
    Step 'Turning off the stock launcher'
    if ((Invoke-Shell 'pm list packages -d') -match '(?m)^package:com\.android\.launcher3$') { Write-Host 'Already off.' }
    elseif ((Invoke-Shell 'pm path com.android.launcher3') -match '^package:') {
        $null = Invoke-Shell 'pm disable-user --user 0 com.android.launcher3'
        if ($script:AdbCode -ne 0) { throw 'Could not turn off the stock launcher.' }
        Write-Host 'Done.'
    } else { Write-Host 'No stock launcher on this device.' }

    # --- 6. System side, as root ---------------------------------------------------------------
    Step 'Setting up the system side (as root)'
    # The top button (key 116) as F12, which MuseRooms reads as "rest".
    $null = Invoke-Shell ('mkdir -p /data/system/devices/keylayout && ' +
        "printf 'key 116   F12\n' > /data/system/devices/keylayout/gating.kl && " +
        'chown -R system:system /data/system/devices && ' +
        'chmod 775 /data/system/devices /data/system/devices/keylayout && ' +
        'chmod 644 /data/system/devices/keylayout/gating.kl && restorecon -R /data/system/devices')
    if ($script:AdbCode -ne 0) { throw "Could not write the top button's key layout." }
    Write-Host 'Top button: rests the screen.'

    # The three static overlays in /system/product/overlay, replacing the ones of older versions.
    foreach ($o in $Overlays) {
        $null = Invoke-Adb push (Join-Path $tmp "$o.apk") "/data/local/tmp/$o.apk"
        if ($script:AdbCode -ne 0) { throw "Could not copy $o.apk to the device." }
    }
    $copy = 'mount -o rw,remount / || exit 1; rc=0; '
    foreach ($o in $Overlays) {
        $old = $o -replace '^MuseRooms', 'EchoMuse'
        $d = "/system/product/overlay/$o"
        $copy += "rm -rf /system/product/overlay/$old; " +
            "mkdir -p $d && cp /data/local/tmp/$o.apk $d/ && chmod 755 $d && chmod 644 $d/$o.apk && " +
            "chcon -R u:object_r:system_file:s0 $d || rc=1; rm -f /data/local/tmp/$o.apk; "
    }
    # The last remount is often busy; the restart below makes it read-only again.
    $null = Invoke-Shell ($copy + 'mount -o ro,remount / 2>/dev/null; exit $rc')
    if ($script:AdbCode -ne 0) { throw 'Could not put the overlays in /system/product/overlay.' }
    Write-Host "Overlays: no edge bars, no Android volume panel, cover art for the phone's music."

    # The bottom bar: LineageOS's own nohint overlay, through its navigation hint setting.
    $null = Invoke-Shell 'content insert --uri content://lineagesettings/system --bind name:s:navigation_bar_hint --bind value:s:0'
    if ($script:AdbCode -ne 0) { throw 'Could not turn off the navigation hint.' }
    # The part that hands cover art to apps is off on some builds.
    $null = Invoke-Shell 'pm enable com.android.bluetooth/.avrcpcontroller.AvrcpCoverArtProvider'

    # --- 7. Rooted debugging, restart ----------------------------------------------------------
    Step 'Finishing'
    $rootOff = $false
    if (-not [Console]::IsInputRedirected) {
        Write-Host 'The setup no longer needs Rooted debugging. Off is safer: with it on, an allowed computer can'
        Write-Host 'change anything on the Echo Show. USB debugging stays on either way.'
        $rootOff = (Read-Host 'Turn Rooted debugging off? [Y/n]') -notmatch '^\s*n'
    }
    Assert-NoCall
    if ($rootOff) {
        # LineageOS keeps the switch in this file and reads it when the device starts.
        $null = Invoke-Shell '[ ! -f /data/adbroot/enabled ] || printf 0 > /data/adbroot/enabled'
        if ($script:AdbCode -ne 0) { Write-Host 'WARNING: could not turn Rooted debugging off: turn it off in Developer options.' }
    }
    $null = Invoke-Adb reboot
    $script:Rooted = $false
    Write-Host 'Restarting the Echo Show. This takes a minute or two...'
    Start-Sleep -Seconds 10
    for ($i = 0; (Get-Prop 'sys.boot_completed') -ne '1'; $i++) {
        if ($i -ge 60) { throw 'Everything is set up, but the Echo Show did not come back over USB. Look at its screen.' }
        Start-Sleep -Seconds 3
    }
    if (-not $rootOff) { Write-Host 'Rooted debugging was left on. You can turn it off in Developer options.' }
    elseif ((Invoke-Shell 'service call adbroot_service 2') -match '00000000 00000000') {
        Write-Host 'Rooted debugging is off again. USB debugging stays on.'
    } else { Write-Host 'WARNING: Rooted debugging may still be on: turn it off in Developer options.' }
    if ((Get-Owner) -cne $Pkg) { throw 'MuseRooms is not the device owner after the restart.' }
    Write-Host ''
    Write-Host 'Done. On a new Echo Show, MuseRooms now shows its setup: add your SDK token and pair it with'
    Write-Host 'the Muse app.'
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    $rc = 1
} finally {
    if ($tmp -and (Test-Path -LiteralPath $tmp)) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    if ($script:Rooted) { $null = Invoke-Adb unroot }
}
exit $rc
