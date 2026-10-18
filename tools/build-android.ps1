param(
    [Parameter(Mandatory=$true)][string]$FlutterRoot,
    [Parameter(Mandatory=$true)][string]$JavaRoot,
    [Parameter(Mandatory=$true)][string]$AndroidSdk,
    [Parameter(Mandatory=$true)][string]$SigningProperties
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
# Flutter native hooks currently need a space-free Windows working path.
$shortRoot = (New-Object -ComObject Scripting.FileSystemObject).GetFolder($repoRoot).ShortPath
$env:JAVA_HOME = (Resolve-Path $JavaRoot).Path
$env:ANDROID_HOME = (Resolve-Path $AndroidSdk).Path
$env:PROGRPG_SIGNING_PROPERTIES = (Resolve-Path $SigningProperties).Path
$env:FLUTTER_WINDOWS = 'false'
$flutter = Join-Path ((New-Object -ComObject Scripting.FileSystemObject).GetFolder((Resolve-Path $FlutterRoot).Path).ShortPath) 'bin/flutter.bat'
function Run-Flutter([string[]]$Arguments) {
    & $flutter @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Flutter failed: $($Arguments -join ' ')" }
}
Push-Location $shortRoot
try {
    Run-Flutter @('pub', 'get')
    Run-Flutter @('analyze', '--no-pub')
    Run-Flutter @('test', '--no-pub')
    # Regenerate release plugin registration, excluding device-test plugins.
    Run-Flutter @('build', 'apk', '--release')
    $apk = Join-Path $shortRoot 'build/app/outputs/flutter-apk/app-release.apk'
    $buildTools = Get-ChildItem (Join-Path $env:ANDROID_HOME 'build-tools') -Directory |
        Where-Object { Test-Path (Join-Path $_.FullName 'apksigner.bat') } |
        Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
    if (!$buildTools) { throw 'Android build-tools are missing.' }
    $verification = & (Join-Path $buildTools.FullName 'apksigner.bat') verify --print-certs $apk
    if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }
    $expected = (Get-Content android/signing-certificate.sha256 -Raw).Trim()
    if (!(($verification -join "`n").Contains("certificate SHA-256 digest: $expected"))) {
        throw 'Signing certificate changed. APK will not be published to releases.'
    }
    $version = (Select-String -Path pubspec.yaml -Pattern '^version: (.+)$').Matches[0].Groups[1].Value
    New-Item -ItemType Directory -Force releases | Out-Null
    $destination = Join-Path 'releases' "ProgRPG-$version.apk"
    Copy-Item -LiteralPath $apk -Destination $destination
    (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash |
        Set-Content "$destination.sha256"
    Write-Output "Verified APK: $destination"
    Write-Output 'Device install, upgrade, document-picker and lifecycle checks are still required before promotion.'
} finally { Pop-Location }
