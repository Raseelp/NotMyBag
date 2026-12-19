# Builds the signed app bundle for Google Play: build/NotMyBag.aab
# Run from the project folder:  powershell -ExecutionPolicy Bypass -File tools\build_release.ps1
# Asks for the upload key's password every time; it is never written to a file.
param(
    [string]$Keystore = "$env:USERPROFILE\Keys\notmybag-upload.jks",
    [string]$Godot = "$env:USERPROFILE\Desktop\Godot\Godot_v4.7.2-stable_win64_console.exe"
)
$project = Split-Path $PSScriptRoot -Parent
$out = Join-Path $project "build\NotMyBag.aab"
if (-not (Test-Path $Keystore)) { Write-Host "No upload key at $Keystore"; exit 1 }
$mine = -not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
if ($mine) {
    $secret = Read-Host "Upload key password" -AsSecureString
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = (New-Object System.Net.NetworkCredential("", $secret)).Password
}
try {
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $Keystore
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "upload"
    # Without this, Gradle's background helper keeps the window hanging after the build.
    $env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"
    if (Test-Path $out) { Remove-Item $out }
    & $Godot --headless --path $project --export-release "Play Store" $out
} finally {
    if ($mine) { $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $null }
}
if (Test-Path $out) { Write-Host ("Ready: {0} ({1:N1} MB)" -f $out, ((Get-Item $out).Length / 1MB)) }
else { Write-Host "The build failed. See the messages above."; exit 1 }
