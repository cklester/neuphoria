# Gets IUP 4.2.0, ready made, for 64-bit Windows and puts libiup.dll in the
# folder $Dir (default: this folder):
#
#   powershell -ExecutionPolicy Bypass -File get-iup.ps1
#
# The file is that of https://github.com/gen2brain/iup-go, checked against the
# SHA-256 below.
param([string]$Dir = $PSScriptRoot)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$url = "https://raw.githubusercontent.com/gen2brain/iup-go/iup/v0.42.0/iup/libs/windows_amd64/libiup.dll.gz"
$sha = "b4e7cc490cc4ed656bd4a97d5b446c212843e0e19565a8cb95c12d47cb1ab006"
$gz = [IO.Path]::GetTempFileName()
try {
    [Net.ServicePointManager]::SecurityProtocol = "Tls12"
    Invoke-WebRequest $url -OutFile $gz -UseBasicParsing
    if ((Get-FileHash $gz -Algorithm SHA256).Hash -ne $sha) { throw "The download is not the file that was expected" }
    $out = Join-Path (Resolve-Path $Dir) "libiup.dll"
    $in = [IO.File]::OpenRead($gz)
    $zip = New-Object IO.Compression.GZipStream $in, ([IO.Compression.CompressionMode]::Decompress)
    $file = [IO.File]::Create($out)
    $zip.CopyTo($file)
    $file.Close(); $zip.Close(); $in.Close()
    $out
} finally {
    Remove-Item $gz
}
