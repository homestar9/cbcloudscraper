<#
.SYNOPSIS
    Check that the built package zip holds the complete Windows helper.

.DESCRIPTION
    The helper in bin\win64 is not in Git, so nothing else notices when a package is built
    without it. The build already checks that every file in the zip matches the project file.
    It cannot know which files should be in the zip. This script checks that:

      - the helper is built,
      - the zip holds every file under bin\win64 (an ignore pattern in box.json can leave one out),
      - the zip holds nothing else under bin.

    release.json runs this script as the beforePublish command, so a release publishes nothing
    when the check fails. A practice run (--dryRun) does not run it. Run it by hand after one:

        box run-script package:check
#>
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$BinDir   = Join-Path $RepoRoot "bin\win64"
$Package  = Get-Content (Join-Path $RepoRoot "box.json") -Raw | ConvertFrom-Json
$Zip      = Join-Path $RepoRoot ".artifacts\$($Package.slug)\$($Package.version)\$($Package.slug)-$($Package.version).zip"

if (-not (Test-Path (Join-Path $BinDir "cbcloudscraper.exe"))) {
    throw "The helper is not built. Run build\build-binary.ps1 first."
}
if (-not (Test-Path $Zip)) {
    throw "No package zip at $Zip. Run 'box release package' first."
}

# The zip's files under bin/. Folder entries end with a slash and are skipped.
Add-Type -AssemblyName System.IO.Compression.FileSystem
$Archive = [System.IO.Compression.ZipFile]::OpenRead($Zip)
try {
    $Zipped = @($Archive.Entries | ForEach-Object { $_.FullName.Replace("\", "/") } |
        Where-Object { $_.StartsWith("bin/") -and -not $_.EndsWith("/") })
}
finally {
    $Archive.Dispose()
}

$Built = @(Get-ChildItem -Path $BinDir -Recurse -File -Force | ForEach-Object {
    "bin/win64/" + $_.FullName.Substring($BinDir.Length + 1).Replace("\", "/")
})

$Problems = @(Compare-Object -ReferenceObject $Built -DifferenceObject $Zipped -CaseSensitive | ForEach-Object {
    if ($_.SideIndicator -eq "<=") { "missing from the zip: $($_.InputObject)" }
    else { "in the zip but not in bin\win64: $($_.InputObject)" }
})

if ($Problems.Count) {
    $Problems | Select-Object -First 20 | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
    throw "The package zip does not hold the same helper files as bin\win64 ($($Problems.Count) problems). Nothing should be published."
}

Write-Host "Checked: the package zip holds all $($Built.Count) helper files." -ForegroundColor Green
