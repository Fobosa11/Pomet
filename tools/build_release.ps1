# Pomet — сборка релизных артефактов (Windows PowerShell 5+).
#
#   .\tools\build_release.ps1                # всё: apk, aab, windows, web
#   .\tools\build_release.ps1 -Targets apk   # только APK
#
# Требуется: Godot 4.7.2, JDK 17, Android SDK (build-tools 34, platform 34).
# Пути берутся из Tools\paths.ps1 или из переменных окружения GODOT_BIN / JAVA_HOME / ANDROID_HOME.

param(
    [string[]]$Targets = @('apk', 'aab', 'windows', 'web'),
    [switch]$Debug
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Find-Godot {
    if ($env:GODOT_BIN -and (Test-Path $env:GODOT_BIN)) { return $env:GODOT_BIN }
    $candidates = @(
        'C:\Users\user\Tools\Godot\4.7.2\godot.exe',
        "$env:LOCALAPPDATA\Programs\Godot\godot.exe"
    )
    foreach ($c in $candidates) { if (Test-Path $c) { return $c } }
    throw 'Godot not found. Set GODOT_BIN.'
}

$godot = Find-Godot
$build = Join-Path $root 'build'
New-Item -ItemType Directory -Force $build | Out-Null

Write-Host "Godot: $godot"
Write-Host "Project: $root"

function Get-GodotVersion {
    $raw = (& $godot --version | Out-String).Trim()
    # "4.7.2.stable.official.ed1daf0bf" -> "4.7.2.stable"
    $parts = $raw.Split('.')
    if ($parts.Count -ge 4) { return ($parts[0..3] -join '.') }  # 4.7.2.stable
    return $raw
}

# --- Android gradle template (installs once) -------------------------------
function Install-AndroidTemplate {
    $version = Get-GodotVersion
    $marker = Join-Path $root 'android\.build_version'
    if (Test-Path $marker) {
        $current = (Get-Content -LiteralPath $marker -Raw)
        if ($null -ne $current -and $current.Trim() -eq $version) {
            Write-Host "Android template: already installed ($version)"
            return
        }
    }
    # The templates folder is named like "4.7.2.stable"; match by prefix.
    $templates = Join-Path $env:APPDATA 'Godot\export_templates'
    $dir = Get-ChildItem -LiteralPath $templates -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name.StartsWith($version) } | Select-Object -First 1
    if ($null -eq $dir) { throw "Godot export templates not found in $templates (looked for $version)" }
    $zip = Join-Path $dir.FullName 'android_source.zip'
    if (-not (Test-Path $zip)) { throw "android_source.zip not found: $zip" }
    Write-Host "Android template: unpacking $version..."
    Remove-Item (Join-Path $root 'android') -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Force (Join-Path $root 'android\build') | Out-Null
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $root 'android\build') -Force
    Set-Content -LiteralPath $marker -Value $version -Encoding ascii -NoNewline
    Set-Content -LiteralPath (Join-Path $root 'android\build\.gdignore') -Value '' -Encoding ascii
    Write-Host "Android template: installed"
}

function Set-AndroidPreset([bool]$gradle, [int]$format) {
    $preset = Join-Path $root 'export_presets.cfg'
    $text = Get-Content $preset -Raw
    $text = $text -replace 'gradle_build/use_gradle_build=\w+', "gradle_build/use_gradle_build=$($gradle.ToString().ToLower())"
    $text = $text -replace 'gradle_build/export_format=\d', "gradle_build/export_format=$format"
    $text = $text -replace 'gradle_build/compress_native_libraries=\w+', "gradle_build/compress_native_libraries=$($gradle.ToString().ToLower())"
    [System.IO.File]::WriteAllText($preset, $text, (New-Object System.Text.UTF8Encoding($false)))
}

# Ключ подписи берём из build/keys/ или из окружения. В репозитории паролей нет.
function Use-ReleaseKeystore {
    $ks = Join-Path $root 'build\keys\pomet-release.keystore'
    if (-not (Test-Path $ks)) {
        Write-Warning "Release keystore not found: $ks — APK will be unsigned."
        return
    }
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $ks
    if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER) {
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'pomet'
    }
    if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD) {
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = 'pometrelease'
    }
}

function Invoke-Godot($arguments) {
    $out = Join-Path $env:TEMP "pomet_build_out.txt"
    $err = Join-Path $env:TEMP "pomet_build_err.txt"
    $p = Start-Process -FilePath $godot -ArgumentList $arguments -NoNewWindow -Wait -PassThru `
        -RedirectStandardOutput $out -RedirectStandardError $err
    if ($p.ExitCode -ne 0) {
        Get-Content $err | Select-Object -Last 20 | Write-Host
        throw "Godot export failed (exit $($p.ExitCode)): $($arguments -join ' ')"
    }
    Get-Content $out | Select-String -Pattern 'DONE|ERROR' | Select-Object -Last 3 | Out-Null
}

foreach ($target in $Targets) {
    switch ($target) {
        'apk' {
            Write-Host '=== Android APK (template-based, fast) ==='
            Set-AndroidPreset $false 0
            Use-ReleaseKeystore
            $kind = if ($Debug) { '--export-debug' } else { '--export-release' }
            $name = if ($Debug) { 'Pomet-debug.apk' } else { 'Pomet-release.apk' }
            Invoke-Godot @('--headless', '--path', '.', $kind, 'Android', "build/$name")
            Get-Item "build/$name" | Select-Object Name, @{n='MB'; e={[math]::Round($_.Length/1MB,1)}}
        }
        'aab' {
            Write-Host '=== Android AAB (gradle, for Play) ==='
            Install-AndroidTemplate
            $env:JAVA_HOME = if ($env:JAVA_HOME) { $env:JAVA_HOME } else { 'C:\Users\user\Tools\jdk-17.0.21.1+2' }
            if (-not $env:ANDROID_HOME) { $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk" }
            $env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
            Set-AndroidPreset $true 1
            Use-ReleaseKeystore
            $kind = if ($Debug) { '--export-debug' } else { '--export-release' }
            $name = if ($Debug) { 'Pomet-debug.aab' } else { 'Pomet-release.aab' }
            Invoke-Godot @('--headless', '--path', '.', $kind, 'Android', "build/$name")
            Get-Item "build/$name" | Select-Object Name, @{n='MB'; e={[math]::Round($_.Length/1MB,1)}}
        }
        'windows' {
            Write-Host '=== Windows x86_64 ==='
            New-Item -ItemType Directory -Force build\windows | Out-Null
            Invoke-Godot @('--headless', '--path', '.', '--export-release', 'Windows', 'build/windows/Pomet.exe')
            Get-Item build\windows\Pomet.exe | Select-Object Name, @{n='MB'; e={[math]::Round($_.Length/1MB,1)}}
        }
        'web' {
            Write-Host '=== Web (single-threaded) ==='
            New-Item -ItemType Directory -Force build\web | Out-Null
            Invoke-Godot @('--headless', '--path', '.', '--export-release', 'Web', 'build/web/index.html')
            Get-ChildItem build\web | Measure-Object -Property Length -Sum |
                Select-Object @{n='Files'; e={$_.Count}}, @{n='MB'; e={[math]::Round($_.Sum/1MB,1)}}
        }
        default { Write-Warning "Unknown target: $target" }
    }
}

# restore presets to a neutral state (APK template, no gradle)
Set-AndroidPreset $false 0
Write-Host 'Build finished. Artifacts in .\build\'
