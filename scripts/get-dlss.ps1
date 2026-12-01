# LCF (fase 85): baixa o NVIDIA Streamline SDK, que traz o DLSS, para a pasta 'streamline' ao lado dos .bat.
#
# A licenca da NVIDIA nao deixa o LCF distribuir essas DLLs: cada um baixa a sua, direto do GitHub da NVIDIA
# (https://github.com/NVIDIA-RTX/Streamline/releases). Cerca de 300 MB. Sem isto o LCF roda sem DLSS.
#
#   powershell -ExecutionPolicy Bypass -File scripts\get-dlss.ps1
param([string]$Versao = '2.14.16')
$ErrorActionPreference = 'Stop'
$Aqui = Split-Path $PSScriptRoot -Parent
$destino = Join-Path $Aqui 'streamline'
$url = "https://github.com/NVIDIA-RTX/Streamline/releases/download/v$Versao/streamline-sdk-v$Versao.zip"
# O zip e baixado na pasta do LCF (a unidade do jogo), nao no %TEMP% do C:.
$zip = Join-Path $Aqui "streamline-sdk-v$Versao.zip"
Write-Host "NVIDIA Streamline SDK $Versao (licenca da NVIDIA) de $url"
Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $zip
try {
    Write-Host "Extraindo em $destino ..."
    Expand-Archive -LiteralPath $zip -DestinationPath $destino -Force
} finally { Remove-Item $zip -ErrorAction SilentlyContinue }

$dll = Get-ChildItem -LiteralPath $destino -Recurse -Filter sl.interposer.dll | Where-Object { $_.DirectoryName -match 'bin\\x64$' } | Select-Object -First 1
if (-not $dll) { throw "o pacote nao tem bin\x64\sl.interposer.dll" }
$assinatura = Get-AuthenticodeSignature $dll.FullName
if ($assinatura.Status -ne 'Valid' -or $assinatura.SignerCertificate.Subject -notmatch 'NVIDIA') {
    throw "sl.interposer.dll nao esta assinada pela NVIDIA ($($assinatura.Status)): nao use"
}

# Grava o caminho em lcf-config.txt (STREAMLINE=...).
$config = Join-Path $Aqui 'lcf-config.txt'
$linhas = @()
if (Test-Path -LiteralPath $config) { $linhas = @(Get-Content -LiteralPath $config -Encoding UTF8 | Where-Object { $_ -notmatch '^\s*STREAMLINE\s*=' }) }
$linhas += "STREAMLINE=$($dll.DirectoryName)"
[IO.File]::WriteAllLines($config, $linhas, [Text.UTF8Encoding]::new($false))
Write-Host "Pronto: $($dll.DirectoryName) (assinado pela NVIDIA). O jogar.bat liga o DLSS sozinho."
