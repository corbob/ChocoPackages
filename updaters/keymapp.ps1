$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent

$chocoPackage = 'keymapp'
$chocoSource = 'https://community.chocolatey.org/api/v2/'
$releaseNotesSource = 'https://oryx.nyc3.cdn.digitaloceanspaces.com/keymapp/keymapp-windows.json'
$latestDownload = 'https://downloads.zsa.io/keymapp/latest/windows-x64'

$Latest = Invoke-RestMethod $releaseNotesSource
$Current = choco search $chocoPackage --exact -r --source $chocoSource --include-headers | ConvertFrom-Csv -Delimiter '|'

# The JSON's version lags behind the real latest release, and the "latest" link moves on each release,
# so pin the package to the versioned installer that the link currently redirects to.
$latestAsset = (Invoke-WebRequest $latestDownload -Method Head).BaseResponse.RequestMessage.RequestUri.AbsoluteUri
$latestVersion = [version]([regex]::Match($latestAsset, 'Keymapp_(\d+(?:\.\d+)+)_x64-setup\.exe$').Groups[1].Value)

if ($null -eq $Current) {
    $Current = [pscustomobject]@{Version = '0.0.0' }
}

if ([version]($Current.Version) -lt $latestVersion) {
    $toolsDir = Join-Path $repoRoot "packages\$chocoPackage"
    $downloadedFile = New-TemporaryFile
    [System.Net.WebClient]::new().DownloadFile($latestAsset, $downloadedFile)
    $nuspec = Get-ChildItem $toolsDir -Recurse -Filter '*.nuspec' | Select-Object -ExpandProperty FullName
    $install = Get-ChildItem $toolsDir -Recurse -Filter 'chocolateyinstall.ps1' | Select-Object -ExpandProperty FullName
    $checksums = Get-FileHash $downloadedFile -Algorithm SHA256
    Remove-Item $downloadedFile -Force
    $replacements = @(
        @{
            toReplace   = '[[VERSION]]'
            replaceWith = $latestVersion
            file        = $nuspec
        },
        @{
            toReplace   = '[[RELEASE_NOTES]]'
            replaceWith = $latest.releaseNotes
            file        = $nuspec
        },
        @{
            toReplace   = '[[URL]]'
            replaceWith = $latestAsset
            file        = $install
        },
        @{
            toReplace   = '[[CHECKSUM]]'
            replaceWith = ($checksums | Where-Object algorithm -eq SHA256).hash
            file        = $install
        }
    )
    foreach ($currReplacement in $replacements) {
        (Get-Content $currReplacement.file).Replace($currReplacement.toReplace, $currReplacement.replaceWith) | Set-Content $currReplacement.file
    }

    choco pack $nuspec --output-directory "'$repoRoot\updatedPackages'"
    if ($LASTEXITCODE -ne 0) {
        Get-Content $nuspec
        throw "choco pack failed for $chocoPackage with exit code $LASTEXITCODE"
    }
}
