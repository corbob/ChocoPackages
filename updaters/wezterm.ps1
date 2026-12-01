$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
. (Join-Path $repoRoot 'GitHubApi.ps1')

$chocoPackage = 'wezterm'
$chocoSource = 'https://community.chocolatey.org/api/v2/'

$Latest = Invoke-GitHubApi 'https://api.github.com/repos/wez/wezterm/releases/latest'
$Current = choco search $chocoPackage --exact -r --source $chocoSource --include-headers | ConvertFrom-Csv -Delimiter '|'
$latestVersion = [version](($Latest.tag_name -split '-')[0..1] -join '.')

if ($null -eq $Current) {
    $Current = [pscustomobject]@{Version = '0.0.0' }
}

if ([version]($Current.Version) -lt $latestVersion) {
    $toolsDir = "$repoRoot/packages/$chocoPackage"
    $nuspec = Get-ChildItem $toolsDir -Recurse -Filter '*.nuspec' | Select-Object -ExpandProperty FullName
    $replacements = @(
        @{
            toReplace   = '[[VERSION]]'
            replaceWith = $latestVersion
            file        = $nuspec
        }
    )

    foreach ($currReplacement in $replacements) {
        (Get-Content $currReplacement.file).Replace($currReplacement.toReplace, $currReplacement.replaceWith) | Set-Content $currReplacement.file -Encoding UTF8
    }

    choco pack $nuspec --output-directory "'$repoRoot/updatedPackages'"
    if ($LASTEXITCODE -ne 0) {
        throw "choco pack failed for $chocoPackage with exit code $LASTEXITCODE"
    }
}
