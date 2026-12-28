# Copyright (c) 2026 Atsushi Nakamura
# From https://github.com/nuitsjp/echo-muse, under the MIT License (the same terms as LICENSE).

param(
    # Leave it out to be asked with the input hidden, which keeps the token out of the history.
    [Parameter(Position = 0)]
    [string]$SdkToken,

    [switch]$OpenPairing,

    [string]$AdbPath
)

$ErrorActionPreference = 'Stop'
if (-not $SdkToken) {
    $secure = Read-Host -Prompt 'SDK token (mgst_..., input hidden)' -AsSecureString
    $SdkToken = [System.Net.NetworkCredential]::new('', $secure).Password
}
$trimmed = $SdkToken.Trim()
if ($trimmed -notmatch '^mgst_[A-Za-z0-9_-]{42}[AEIMQUYcgkosw048]$') {
    throw "Invalid SDK token format. Specify the 48-character mgst_... token issued at gadgets.muse.ai."
}

$adb = $null
if ($AdbPath) {
    if (-not (Test-Path -LiteralPath $AdbPath)) {
        throw "The specified adb was not found: $AdbPath"
    }
    $adb = (Resolve-Path -LiteralPath $AdbPath).Path
} else {
    $adbCmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($adbCmd) {
        $adb = $adbCmd.Source
    } else {
        $candidates = @(
            'C:\echo-unlock\platform-tools\adb.exe',
            $(if ($env:ANDROID_HOME) { Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe' }),
            $(if ($env:ANDROID_SDK_ROOT) { Join-Path $env:ANDROID_SDK_ROOT 'platform-tools\adb.exe' }),
            $(if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe' }),
            'C:\android-sdk\platform-tools\adb.exe'
        ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
        $adb = $candidates | Select-Object -First 1
    }
}
if (-not $adb) {
    throw "adb.exe was not found. Check C:\echo-unlock\platform-tools\adb.exe or Android SDK platform-tools, or specify its path with -AdbPath."
}

Write-Host "Sending the SDK token to MuseRooms on the Echo Show 5..."
$out = (& $adb shell "am broadcast --include-stopped-packages -a io.github.muserooms.ACTION_SET_TOKEN -n io.github.muserooms/io.github.muserooms.service.AdminCommandReceiver --es token '$trimmed'") -join "`n"
Write-Host $out
if ($out -notmatch 'result=0' -or $out -notmatch 'data="OK:') {
    throw "Failed to set the SDK token. Make sure MuseRooms is installed: $out"
}

if ($OpenPairing) {
    & $adb shell "am start -n io.github.muserooms/io.github.muserooms.ui.MainActivity" | Out-Null
    Write-Host "Opening BLE pairing (10 minutes)..."
    $pout = (& $adb shell "am broadcast --include-stopped-packages -a io.github.muserooms.ACTION_START_PAIRING -n io.github.muserooms/io.github.muserooms.service.AdminCommandReceiver") -join "`n"
    Write-Host $pout
    if ($pout -notmatch 'result=0' -or $pout -notmatch 'data="OK:') {
        throw "Failed to open BLE pairing: $pout"
    }
}
