param(
    [Parameter(Mandatory)] [ValidateSet('one-store')] [string] $Market,
    [Parameter(Mandatory)] [string] $AndroidJar,
    [Parameter(Mandatory)] [string] $GodotAar
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path "$PSScriptRoot/../..").Path
$output = "$project/build/store-sdk"
$temp = New-Item -ItemType Directory -Path "$output/$Market-$([guid]::NewGuid())" -Force
$variants = @{
    'one-store' = @{
        Source = 'OneStoreBilling.java'
        Manifest = 'AndroidManifest.xml'
        Artifact = 'com/onestorecorp/sdk/sdk-iap/21.04.00/sdk-iap-21.04.00.aar'
    }
}
$variant = $variants[$Market]

function Invoke-Checked {
    param([string] $Executable, [string[]] $Arguments)
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Executable exited with code $LASTEXITCODE" }
}

try {
    $sdkUrl = "https://repo.maven.apache.org/maven2/$($variant.Artifact)"
    Invoke-WebRequest -Uri $sdkUrl -OutFile "$temp/vendor.aar"
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    foreach ($archive in @{vendor = "$temp/vendor.aar"; godot = $GodotAar}.GetEnumerator()) {
        $zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $archive.Value).Path)
        try {
            [IO.Compression.ZipFileExtensions]::ExtractToFile(
                $zip.GetEntry('classes.jar'), "$temp/$($archive.Key).jar")
        } finally {
            $zip.Dispose()
        }
    }
    $classes = New-Item -ItemType Directory -Path "$temp/classes"
    $platform = (Resolve-Path $AndroidJar).Path
    Invoke-Checked javac @('--release', '17', '-classpath', "$platform;$temp/godot.jar;$temp/vendor.jar",
        '-d', $classes.FullName, "$PSScriptRoot/$($variant.Source)")
    Invoke-Checked jar @('cf', "$temp/classes.jar", '-C', $classes.FullName, '.')
    Copy-Item -LiteralPath "$PSScriptRoot/$($variant.Manifest)" -Destination "$temp/AndroidManifest.xml"
    Invoke-Checked jar @('cfM', "$temp/bridge.aar", '-C', $temp.FullName, 'classes.jar',
        '-C', $temp.FullName, 'AndroidManifest.xml')
    Move-Item -LiteralPath "$temp/bridge.aar" -Destination "$output/cctv-$Market-billing.aar" -Force
} finally {
    $resolved = (Resolve-Path -LiteralPath $temp.FullName).Path
    if ($resolved.StartsWith("$output\", [StringComparison]::OrdinalIgnoreCase) -or
        $resolved.StartsWith("$($output.Replace('/', '\'))\", [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
