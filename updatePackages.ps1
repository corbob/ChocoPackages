$ErrorActionPreference = 'Stop'
$FailedPackages = @()
Get-ChildItem "$PSScriptRoot/updaters/*.ps1" | % {
	$pkg = $_
	Write-Host "Running $($pkg.Name)"
	try {
		& $pkg
	} catch {
		Write-Warning $_
		$FailedPackages += $pkg
	}
}

if($FailedPackages.Count -ne 0) {
	throw "Packages failed to build: $FailedPackages"
}
