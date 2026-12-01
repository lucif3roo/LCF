# LCF (fase 85): monta o zip da Release (target\LCF-v<versao>.zip). Baseado no -Package de
# scripts\build-launcher.ps1 do foxhound (GPL-3.0-or-later).
#
#   .\scripts\get-d3d12.ps1                    uma vez: o D3D12Core.dll da Microsoft em agility\D3D12
#   .\scripts\release-lcf.ps1 -Versao 0.1      compila (perfil dist, x86-64-v3) e empacota
#
# O que entra: lcf.exe (o victory.exe renomeado), D3D12\D3D12Core.dll e a licenca dele, os .bat, os scripts
# que eles chamam, README, CREDITS e LICENSE. O que NAO entra: nada do jogo, nada da NVIDIA (DLSS/Streamline:
# scripts\get-dlss.ps1 baixa), d3d12SDKLayers.dll (camada de depuracao, nao e para distribuir).
param([string]$Versao = '0.1', [switch]$SemCompilar)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$alvo = Join-Path $repo 'target\dist'
if (-not $SemCompilar) {
    # Sem caminhos deste PC no programa (o compilador grava caminhos de fonte nas mensagens de erro).
    $env:RUSTFLAGS = "--remap-path-prefix=$($env:USERPROFILE)=~ --remap-path-prefix=$repo=. -C target-cpu=x86-64-v3"
    Push-Location $repo
    $ErrorActionPreference = 'Continue'   # o cargo escreve o progresso no stderr
    try { & cargo build --profile dist --locked -p victory --target-dir $alvo; $ok = $LASTEXITCODE }
    finally { Pop-Location; Remove-Item Env:RUSTFLAGS; $ErrorActionPreference = 'Stop' }
    if ($ok -ne 0) { throw 'o lcf.exe nao compilou' }
}
$victory = Join-Path $alvo 'dist\victory.exe'
if (-not (Test-Path $victory)) { throw "falta $victory" }
$agility = Join-Path $repo 'agility\D3D12\D3D12Core.dll'
if (-not (Test-Path $agility)) { throw 'falta agility\D3D12\D3D12Core.dll: rode scripts\get-d3d12.ps1 antes' }

$nome = "LCF-v$Versao"
$dir = Join-Path $repo "target\$nome"
Remove-Item -Recurse -Force $dir -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force (Join-Path $dir 'D3D12'), (Join-Path $dir 'scripts') | Out-Null
Copy-Item $victory (Join-Path $dir 'lcf.exe')
Copy-Item (Join-Path $repo 'agility\D3D12\*') (Join-Path $dir 'D3D12')
foreach ($f in 'jogar.bat', 'preparar.bat', 'configurar.bat', 'README.md', 'CREDITS.md', 'LICENSE') { Copy-Item (Join-Path $repo $f) $dir }
foreach ($f in 'lcf.ps1', 'get-dlss.ps1', 'get-d3d12.ps1') { Copy-Item (Join-Path $repo "scripts\$f") (Join-Path $dir 'scripts') }

# Nada do jogo nem da NVIDIA por engano.
$proibido = @(Get-ChildItem -LiteralPath $dir -Recurse -File | Where-Object { $_.Name -match '^(sl\.|nvngx|game_|victory-image)|\.(rpf|xvd|pdb)$' })
if ($proibido) { throw "arquivo que nao pode ir na Release: $($proibido.Name -join ', ')" }

$zip = "$dir.zip"
Remove-Item $zip -ErrorAction SilentlyContinue
Compress-Archive -Path $dir -DestinationPath $zip
Get-ChildItem -LiteralPath $dir -Recurse -File | ForEach-Object { '{0,12:N0}  {1}  {2}' -f $_.Length, (Get-FileHash $_.FullName -Algorithm SHA256).Hash, $_.FullName.Substring($dir.Length + 1) }
'{0,12:N0}  {1}  {2}' -f (Get-Item $zip).Length, (Get-FileHash $zip -Algorithm SHA256).Hash, (Split-Path $zip -Leaf)
