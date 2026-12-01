$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
. (Join-Path $repoRoot 'GitHubApi.ps1')

$chocoPackage = 'yazi'
$chocoSource = 'https://community.chocolatey.org/api/v2/'
$GitHubUser = "sxyazi"
$GitHubRepo = "yazi"
$AssetPattern = "yazi-x86_64-pc-windows-msvc.zip"
$assetExtension = "zip"

$Latest = Invoke-GitHubApi "https://api.github.com/repos/$GitHubUser/$GitHubRepo/releases/latest"
$Current = choco search $chocoPackage --exact -r --source $chocoSource --include-headers | ConvertFrom-Csv -Delimiter '|'

$latestVersion = [version]($Latest.tag_name -replace 'v', '')

if ($null -eq $Current) {
    $Current = [pscustomobject]@{Version = '0.0.0' }
}
if ([version]($Current.Version) -lt $latestVersion) {
    $toolsDir = Join-Path $repoRoot "packages\$chocoPackage"
    $latestAsset = $latest.assets | Where-Object name -match $AssetPattern
    [System.Net.WebClient]::new().DownloadFile($latestAsset.browser_download_url, "$toolsDir\tools\$chocoPackage.$assetExtension")
    $nuspec = Get-ChildItem $toolsDir -Recurse -Filter '*.nuspec' | Select-Object -ExpandProperty FullName
    $install = Get-ChildItem $toolsDir -Recurse -Filter 'chocolateyinstall.ps1' | Select-Object -ExpandProperty FullName
    $checksums = Get-FileHash "$toolsDir\tools\$chocoPackage.$assetExtension" -Algorithm SHA256
    $replacements = @(
        @{
            toReplace   = '[[VERSION]]'
            replaceWith = $latestVersion
            file        = $nuspec
        },
        @{
            toReplace   = '[[URL]]'
            replaceWith = $LatestAsset.browser_download_url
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
        throw "choco pack failed for $chocoPackage with exit code $LASTEXITCODE"
    }
}
