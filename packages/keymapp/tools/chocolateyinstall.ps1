$ErrorActionPreference = 'Stop'
$toolsDir   = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"
$fileLocation = '[[URL]]'
$downloaded = Get-ChocolateyWebFile -PackageName $env:ChocolateyPackageName -FileFullPath "$toolsDir/keymapp.exe" -Url $fileLocation -checksum '[[CHECKSUM]]' -checksumType 'sha256'

[System.IO.File]::WriteAllBytes("$toolsDir/zsa.cer", (Get-AuthenticodeSignature $downloaded).SignerCertificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Cert))

certutil -addstore -f "TrustedPublisher" $toolsDir/zsa.cer

$packageArgs = @{
  packageName   = $env:ChocolateyPackageName
  fileType      = 'exe'
  file         = $downloaded
  softwareName  = 'Keymapp*'
  validExitCodes= @(0, 3010, 1641)
  silentArgs   = '/S' # NSIS (Tauri)
}

Install-ChocolateyPackage @packageArgs
