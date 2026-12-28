# Makes the versions of the game that can be sent to people, as zips in build/.
#
#   powershell -ExecutionPolicy Bypass -File tools/build.ps1 -Godot "C:\path\to\Godot_console.exe"
#
# Needs Godot's export templates (Editor > Manage Export Templates). -Godot can be left out if
# "godot" is a command, or if the GODOT environment variable holds the path.
param(
    [string]$Godot = $(if ($env:GODOT) { $env:GODOT } else { "godot" }),
    [ValidateSet("windows", "linux", "web")]
    [string[]]$Only = @("windows", "web")
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$presets = @{
    windows = @{ Name = "Windows Desktop"; File = "BotCh.exe" }
    linux   = @{ Name = "Linux"; File = "BotCh.x86_64" }
    web     = @{ Name = "Web"; File = "index.html" }
}
$project = Split-Path $PSScriptRoot -Parent
$build = Join-Path $project "build"
$version = [regex]::Match(
    (Get-Content (Join-Path $project "project.godot") -Raw), 'config/version="([^"]+)"'
).Groups[1].Value

if (-not (Get-Command $Godot -ErrorAction SilentlyContinue)) {
    throw "Can't find Godot at '$Godot'. Pass its path with -Godot."
}

# Runs Godot and stops at any error, as it can print one and still say that all went well
function Invoke-Godot([string[]]$Arguments, [switch]$AllowErrors) {
    $ErrorActionPreference = "Continue"
    $output = & $Godot --headless --path $project @Arguments 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $errors = $output -match "^\s*(SCRIPT |SHADER |USER )?ERROR:"
    if (-not $AllowErrors -and ($code -ne 0 -or $errors)) {
        $output | Out-Host
        throw "Godot failed: $Arguments"
    }
}

# Compress-Archive in Windows PowerShell writes paths that other systems can't unpack
function New-Zip([string]$Folder, [string]$Path) {
    if (Test-Path $Path) { Remove-Item $Path }
    $zip = [IO.Compression.ZipFile]::Open($Path, "Create")
    try {
        foreach ($file in Get-ChildItem $Folder -Recurse -File) {
            $name = $file.FullName.Substring($Folder.Length + 1).Replace("\", "/")
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $name)
        }
    }
    finally { $zip.Dispose() }
}

# The very first import complains about files it only finds later
Invoke-Godot @("--import") -AllowErrors
foreach ($target in $Only) {
    # Start empty, so nothing from an older version is left
    $folder = Join-Path $build $target
    if (Test-Path $folder) { Remove-Item $folder -Recurse -Force }
    New-Item -ItemType Directory -Force $folder | Out-Null

    $preset = $presets[$target]
    Invoke-Godot @("--export-release", $preset.Name, (Join-Path $folder $preset.File))
    Invoke-Godot @("-s", "tools/write_licences.gd", "--", (Join-Path $folder "licences"))

    $zip = Join-Path $build "BotCh-$version-$target.zip"
    New-Zip $folder $zip
    Write-Host ("Made {0} ({1:n0} MB)" -f $zip, ((Get-Item $zip).Length / 1MB))
}
