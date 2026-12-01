# LCF by Lucif3ro - o motor do jogar.bat.
#
# Baseado em scripts\play-foxhound.ps1 do foxhound (https://github.com/readmet3xt-lab/foxhound,
# GPL-3.0-or-later): as chaves do foxhound, a traducao de shaders e a compilacao de pipelines vem de la.
# O arquivo de configuracao, os menus e as chaves do LCF sao nossos (LCF, fase 85).
#
#   jogar.bat              -> lcf.ps1 -Acao jogar        na 1a vez: pastas, DLSS, shaders, pipelines; depois so joga
#   jogar.bat configurar   -> lcf.ps1 -Acao configurar   menu: resolucao, DLSS, perfil, pastas
#   jogar.bat preparar     -> lcf.ps1 -Acao preparar     so traduz shaders e compila pipelines
#   lcf.ps1 -Acao jogar -Ensaio                          mostra o que faria, sem rodar nada
#
# A configuracao fica em lcf-config.txt, ao lado do jogar.bat (uma linha CHAVE=valor por opcao).
param(
    [ValidateSet('jogar', 'preparar', 'configurar')][string]$Acao = 'jogar',
    [switch]$Ensaio
)
# Continue, nao Stop: no PowerShell 5.1 o stderr do lcf.exe (2>&1) viraria erro e pararia o script.
$ErrorActionPreference = 'Continue'
$Url = 'github.com/lucif3roo/LCF'
$Aqui = Split-Path $PSScriptRoot -Parent
$ConfigArq = Join-Path $Aqui 'lcf-config.txt'
# Logs e o carimbo da preparacao ficam na pasta do LCF (a unidade do jogo), nao no C:.
$Dados = $Aqui

Write-Host ''
Write-Host "  LCF by Lucif3ro - $Url" -ForegroundColor Cyan
Write-Host ''

# --- configuracao ---------------------------------------------------------
$Padrao = [ordered]@{
    PASTA_JOGO = ''
    EXE_JOGO   = ''
    RESOLUCAO  = '1440'       # 1440 | 1080to1440 | 4k
    DLSS       = 'quality'    # off | dlaa | quality | balanced | performance
    PERFIL     = 'series-x'   # series-x | series-s
    STREAMLINE = ''           # pasta com sl.interposer.dll (vazio: procura ao lado do jogar.bat)
    PASTA_CACHE = ''          # shaders traduzidos e pipelines (vazio: a pasta 'cache' ao lado do jogar.bat)
    PASTA_DADOS = ''          # saves e configuracoes do jogo (vazio: %LOCALAPPDATA%\victory\data, a de todo VIctory)
}

function Read-Config {
    $c = [ordered]@{}
    foreach ($k in $Padrao.Keys) { $c[$k] = $Padrao[$k] }
    if (Test-Path -LiteralPath $ConfigArq) {
        foreach ($linha in Get-Content -LiteralPath $ConfigArq -Encoding UTF8) {
            $t = $linha.Trim()
            if ($t -eq '' -or $t.StartsWith('#')) { continue }
            $i = $t.IndexOf('=')
            if ($i -lt 1) { continue }
            $c[$t.Substring(0, $i).Trim()] = $t.Substring($i + 1).Trim()
        }
    }
    return $c
}

function Save-Config($c) {
    $linhas = @('# LCF - configuracao (jogar.bat configurar muda isto; pode editar a mao)')
    foreach ($k in $c.Keys) { $linhas += "$k=$($c[$k])" }
    [IO.File]::WriteAllLines($ConfigArq, $linhas, [Text.UTF8Encoding]::new($false))
}

function Find-GameExe([string]$pasta) {
    if (-not $pasta -or -not (Test-Path -LiteralPath $pasta -PathType Container)) { return $null }
    $exes = @(Get-ChildItem -LiteralPath $pasta -Filter *.exe -File | Where-Object { $_.Name -notmatch '^(lcf|victory|foxhound)' })
    if ($exes.Count -gt 1) { $exes = @($exes | Where-Object Name -like 'game*') }
    if ($exes.Count -eq 1) { return $exes[0].FullName }
    return $null
}

function Request-GamePaths($c) {
    # A pasta do jogo: por padrao a dos .bat, se o executavel do titulo estiver nela.
    # Tambem a de cima: o zip abre uma pasta LCF-v<versao> dentro da pasta do jogo.
    $acima = Split-Path $Aqui -Parent
    $sugestao = if ($c.PASTA_JOGO) { $c.PASTA_JOGO } elseif (Find-GameExe $Aqui) { $Aqui } elseif ($acima -and (Find-GameExe $acima)) { $acima } else { '' }
    while ($true) {
        $msg = 'Pasta do jogo (onde estao os arquivos do titulo)'
        if ($sugestao) { $msg += " [Enter = $sugestao]" }
        $r = (Read-Host $msg).Trim().Trim('"')
        if (-not $r) { $r = $sugestao }
        if ($r -and (Test-Path -LiteralPath $r -PathType Container)) { $c.PASTA_JOGO = (Resolve-Path -LiteralPath $r).Path; break }
        Write-Host '  Pasta nao encontrada. Tente de novo.' -ForegroundColor Yellow
    }
    $sugestao = if ($c.EXE_JOGO -and (Test-Path -LiteralPath $c.EXE_JOGO)) { $c.EXE_JOGO } else { Find-GameExe $c.PASTA_JOGO }
    while ($true) {
        $msg = 'Executavel do titulo (.exe)'
        if ($sugestao) { $msg += " [Enter = $sugestao]" }
        $r = (Read-Host $msg).Trim().Trim('"')
        if (-not $r) { $r = $sugestao }
        if ($r -and -not [IO.Path]::IsPathRooted($r)) { $r = Join-Path $c.PASTA_JOGO $r }
        if ($r -and (Test-Path -LiteralPath $r -PathType Leaf) -and $r -like '*.exe') { $c.EXE_JOGO = (Resolve-Path -LiteralPath $r).Path; break }
        Write-Host '  Executavel nao encontrado. Tente de novo.' -ForegroundColor Yellow
    }
}

function Find-Streamline($c) {
    $lugares = @($c.STREAMLINE, (Join-Path $Aqui 'streamline\bin\x64'), (Join-Path $Aqui 'streamline'), $env:VICTORY_STREAMLINE_DIR)
    foreach ($p in $lugares) {
        if ($p -and (Test-Path -LiteralPath (Join-Path $p 'sl.interposer.dll'))) { return $p }
        if ($p -and (Test-Path -LiteralPath (Join-Path $p 'bin\x64\sl.interposer.dll'))) { return (Join-Path $p 'bin\x64') }
    }
    return $null
}

function Select-Option($titulo, $opcoes, $atual) {
    Write-Host ''
    Write-Host $titulo
    for ($i = 0; $i -lt $opcoes.Count; $i++) {
        $marca = if ($opcoes[$i][0] -eq $atual) { '  <- atual' } else { '' }
        Write-Host ("  {0}) {1}{2}" -f ($i + 1), $opcoes[$i][1], $marca)
    }
    $r = (Read-Host 'Escolha (Enter = manter)').Trim()
    $n = 0
    if ([int]::TryParse($r, [ref]$n) -and $n -ge 1 -and $n -le $opcoes.Count) { return $opcoes[$n - 1][0] }
    return $atual
}

$cfg = Read-Config

if ($Acao -eq 'configurar') {
    while ($true) {
        $sl = Find-Streamline $cfg
        Write-Host ''
        Write-Host '=== Configuracao do LCF ==='
        Write-Host "  1) Resolucao ........ $($cfg.RESOLUCAO)"
        Write-Host "  2) DLSS ............. $($cfg.DLSS)$(if (-not $sl -and $cfg.DLSS -ne 'off') { '  (Streamline nao encontrado: roda sem DLSS)' })"
        Write-Host "  3) Perfil ........... $($cfg.PERFIL)"
        Write-Host "  4) Pasta e executavel do jogo: $($cfg.EXE_JOGO)"
        Write-Host "  5) Pasta do Streamline (DLSS): $(if ($sl) { $sl } else { '(nao encontrada)' })"
        Write-Host '  0) Salvar e sair'
        switch ((Read-Host 'Opcao').Trim()) {
            '1' { $cfg.RESOLUCAO = Select-Option 'Resolucao:' @(@('1440', '2560x1440 nativo (Series X, a testada)'), @('1080to1440', 'cena 1920x1080, saida 2560x1440 (mais leve)'), @('4k', '3840x2160 (Series X original, mais pesado)')) $cfg.RESOLUCAO }
            '2' { $cfg.DLSS = Select-Option 'DLSS Super Resolution (placas NVIDIA RTX):' @(@('off', 'desligado (upscaling do proprio titulo)'), @('dlaa', 'DLAA'), @('quality', 'Quality (o testado)'), @('balanced', 'Balanced'), @('performance', 'Performance')) $cfg.DLSS }
            '3' { $cfg.PERFIL = Select-Option 'Perfil do console:' @(@('series-x', 'Series X (o testado)'), @('series-s', 'Series S (mais leve, imagem mais suave)')) $cfg.PERFIL }
            '4' { Request-GamePaths $cfg }
            '5' {
                $r = (Read-Host 'Enter = baixar do GitHub da NVIDIA (~300 MB); ou digite a pasta do Streamline que voce ja tem').Trim().Trim('"')
                if ($r) { $cfg.STREAMLINE = $r }
                else {
                    Save-Config $cfg
                    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'get-dlss.ps1')
                    $cfg = Read-Config
                }
            }
            '0' { Save-Config $cfg; Write-Host "Salvo em $ConfigArq"; return }
            default { }
        }
    }
}

# --- primeira vez: pede as pastas -------------------------------------------
if (-not $cfg.PASTA_JOGO -or -not $cfg.EXE_JOGO -or -not (Test-Path -LiteralPath $cfg.EXE_JOGO)) {
    Write-Host 'Primeira vez (ou o jogo mudou de lugar): diga onde esta o jogo.'
    Request-GamePaths $cfg
    Save-Config $cfg
    Write-Host "Guardado em $ConfigArq ('jogar.bat configurar' muda depois)."
}

# --- primeira vez: oferece o DLSS (placas NVIDIA), uma vez so ---------------------
if (-not $cfg.Contains('DLSS_OFERECIDO') -and $cfg.DLSS -ne 'off' -and -not (Find-Streamline $cfg) -and -not $Ensaio) {
    $placas = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object Name)
    if ($placas -match 'NVIDIA') {
        Write-Host ''
        Write-Host 'Sua placa e NVIDIA: o LCF pode usar DLSS. A licenca da NVIDIA nao deixa o LCF trazer as DLLs,'
        Write-Host 'entao elas sao baixadas agora do GitHub da propria NVIDIA (cerca de 300 MB, uma vez so).'
        $r = (Read-Host 'Baixar o DLSS agora? [S/n]').Trim().ToLower()
        if ($r -eq '' -or $r.StartsWith('s') -or $r.StartsWith('y')) {
            & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'get-dlss.ps1')
            $cfg = Read-Config
            if (-not (Find-Streamline $cfg)) { Write-Host 'O download nao deu certo: o jogo roda sem DLSS (tente de novo com jogar.bat configurar, opcao 5).' -ForegroundColor Yellow }
        } else {
            $cfg.DLSS = 'off'
            Write-Host 'Sem DLSS. Para ligar depois: jogar.bat configurar.'
        }
    }
    $cfg.DLSS_OFERECIDO = '1'
    Save-Config $cfg
}

# --- o executavel do LCF -------------------------------------------------------
$lcf = $null
foreach ($p in @((Join-Path $Aqui 'lcf.exe'), (Join-Path $Aqui 'target\release\victory.exe'), (Join-Path $Aqui 'target\dist\dist\victory.exe'), (Join-Path $Aqui 'target\diag\victory.exe'))) {
    if (Test-Path -LiteralPath $p) { $lcf = $p; break }
}
if (-not $lcf) { Write-Host "Nao achei lcf.exe ao lado de $PSCommandPath. Extraia o zip da Release inteiro." -ForegroundColor Red; exit 2 }
if (-not (Test-Path -LiteralPath (Join-Path (Split-Path $lcf) 'D3D12\D3D12Core.dll'))) {
    Write-Host 'Aviso: falta D3D12\D3D12Core.dll ao lado do lcf.exe. No Windows 10 o jogo nao roda sem ele (scripts\get-d3d12.ps1 baixa).' -ForegroundColor Yellow
}

# --- as chaves --------------------------------------------------------------
# Do foxhound (scripts\play-foxhound.ps1), sem mudanca:
$settings = @{
    VICTORY_THIN = '1'; VICTORY_JOIN_PARTS = '8'; VICTORY_RELAY = '2'; VICTORY_RELAY_COPY = '1'; VICTORY_WIDE_BACK = '1'
    VICTORY_CARD_REHASH_RUNS = '1'; VICTORY_JOIN_COPIES = '1'; VICTORY_CARD_STEPS = '2'; VICTORY_CARD_AWAKE = '1'
    VICTORY_CARD_BUFFERS_MIN_KB = '64'; VICTORY_INDIRECT_WINDOW = '1'; VICTORY_INDIRECT_BATCH = '2'
    VICTORY_UPLOAD_AHEAD = '1'; VICTORY_SHOW_AFTER = '1'; VICTORY_MAP_THREADS = '1'
    VICTORY_WC_NO_BACK = '1'; VICTORY_WC_NO_BACK_MIN_KB = '1024'
    VICTORY_SOFT_VIEWS = 'copies'
    VICTORY_TEXTURE_POOL = '1'; VICTORY_RIPE_BLOCKS = '0'; VICTORY_TEXTURE_NO_WAIT = '1'; VICTORY_TEXTURE_CATCHUP = '0'
    VICTORY_TEXTURE_STAGE_MS = '16'; VICTORY_LEVELS_ON_DEMAND = '0'
    VICTORY_PRELUDE_UPLOADS = '1'; VICTORY_SHOW_NEW_LATER = '1'; VICTORY_POOL_SMALL = '0'; VICTORY_TABLED_REREAD = '1'
    VICTORY_QUEUE_HOST_TEXTURES = '0'
    VICTORY_TEXSPK_PASS_MS = '8'; VICTORY_PASSES_HOT = '1'
    VICTORY_SUBMIT_SPLIT = '1'; VICTORY_ASK_FIRST = '1'; VICTORY_OFF_LINE = '1'
    VICTORY_FAULT_UNLOCKED = '1'
    VICTORY_STORE_BESIDE = '1'; VICTORY_GUARD_HOT = '50'
    VICTORY_HEAP_SYNC_FIRST = '1'; VICTORY_SYNC_IN_PLACE = '1'; VICTORY_SPANS_QUICK = '1'; VICTORY_SYNC_FINE = '1'
    VICTORY_HEAP_SYNC_AT_SUBMIT = '1'
    VICTORY_HELPER_PRIORITY = '1'
    VICTORY_AMBIENT = '0.8'; VICTORY_AMBIENT_AIR = '1.5'; VICTORY_AMBIENT_SPECULAR = '1'
    VICTORY_EARLY_DEPTH = '1'
    VICTORY_LEAVE_OUT = '02384a60fda6f2d0,731a39171b568298'
    VICTORY_PIPELINE_BOOK = '1'
}
# Do LCF (as medidas estao nos relatorios do projeto):
#  - o relogio do titulo anda um passo por quadro comecado (sem ele, a menos de 30 FPS o mundo anda rapido demais);
#  - a mescla do relay devolve o trecho ao cartao (sem ela, faixas na imagem);
#  - copias grandes no cartao comparadas so onde foram escritas ha pouco (VIctory-NVIDIA);
#  - o byte de perdao do watchdog do titulo (sem ele, uma travada longa encerra o jogo), so no build que conhecemos.
$settings.VICTORY_TIME_SCALE = 'frame'; $settings.VICTORY_TIME_HZ = '30'
$settings.VICTORY_RELAY_RESYNC = '1'
$settings.VICTORY_LAZY_COMPARE_MB = '128'; $settings.VICTORY_LAND_THREADS = '3'
$settings.VICTORY_POKE = '71b6331:1'; $settings.VICTORY_POKE_BUILD = 'b99f876b74d4a77f'

if ($cfg.PERFIL -ne 'series-s') {
    if ($cfg.RESOLUCAO -eq '1440') { $settings.VICTORY_NATIVE_1440P = '1' }
    elseif ($cfg.RESOLUCAO -eq '1080to1440') { $settings.VICTORY_RENDER_1080P = '1' }
}
if ($cfg.DLSS -ne 'off') {
    $sl = Find-Streamline $cfg
    if ($sl) {
        $settings.VICTORY_DLSS = '1'; $settings.VICTORY_DLSS_MODE = $cfg.DLSS; $settings.VICTORY_STREAMLINE_DIR = $sl
    } else {
        Write-Host 'DLSS pedido, mas o NVIDIA Streamline nao foi encontrado: rodando sem DLSS.' -ForegroundColor Yellow
        Write-Host '  Para ter DLSS: jogar.bat configurar, opcao 5 (ou scripts\get-dlss.ps1, que baixa do GitHub da NVIDIA).'
    }
}
$console = $cfg.PERFIL

# Chaves de uma execucao anterior nesta janela saem; as de caminho ficam.
$caminhos = 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR'
Get-ChildItem Env:VICTORY_* -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin $caminhos } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
foreach ($k in $settings.Keys) { Set-Item "Env:$k" $settings[$k] }
$env:VICTORY_GAME_DIR = $cfg.PASTA_JOGO
# O cache (varios GB, refeito quando falta) fica na unidade do LCF; dentro de uma copia do codigo-fonte
# (.victory-root) a politica do VIctory recusa, e ai vale o padrao dele.
if ($cfg.PASTA_CACHE) { $env:VICTORY_CACHE_DIR = $cfg.PASTA_CACHE }
elseif (-not (Test-Path -LiteralPath (Join-Path $Aqui '.victory-root'))) { $env:VICTORY_CACHE_DIR = Join-Path $Aqui 'cache' }
if ($cfg.PASTA_DADOS) { $env:VICTORY_DATA_DIR = $cfg.PASTA_DADOS }

$todas = ($settings.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join ' '
if ($Ensaio) {
    Write-Host "lcf.exe:   $lcf"
    Write-Host "jogo:      $($cfg.EXE_JOGO)"
    Write-Host "console:   $console"
    Write-Host "chaves:    $todas"
    Write-Host "cache:     $env:VICTORY_CACHE_DIR"
    Write-Host "dados:     $env:VICTORY_DATA_DIR"
    return
}

# --- preparo: shaders (uma vez por build e por conjunto de chaves) e pipelines ---
New-Item -ItemType Directory -Force (Join-Path $Dados 'logs') | Out-Null
$cards = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object Name)
if ($cards -match 'NVIDIA' -or -not ($cards -match 'AMD|Radeon')) { $env:VICTORY_HOST_WAVE = '32' }

function Show-Step([string]$passo, [string]$texto) {
    Write-Host ''
    Write-Host ("[{0}] {1}" -f $passo, $texto) -ForegroundColor Cyan
}
function Format-Tempo([double]$s) { '{0}:{1:D2}' -f [int][math]::Floor($s / 60), ([int]$s % 60) }

# Onde o titulo guarda os shaders: os 4 unicos arquivos com shaders validos no censo da fase 85 (25.765 shaders;
# shaders.rpf tem 26.503 fontes, o resto ~100). Se faltar algum
# (outro build do titulo), le a pasta do jogo inteira, como antes.
$ArquivosShaders = @('shaders.rpf', 'game_scarlett_master.exe', 'XboxBvhBuilder.dll', 'amd_fidelityfx_upscaler_xbox.dll')
function Get-ShaderTargets([string]$pasta) {
    $alvos = @($ArquivosShaders | ForEach-Object { Join-Path $pasta $_ })
    if ($alvos.Count -gt 0 -and -not ($alvos | Where-Object { -not (Test-Path -LiteralPath $_) })) { return $alvos }
    return @($pasta)
}

Push-Location $Aqui
try {
    $info = Get-Item -LiteralPath $lcf
    $carimbo = "$($info.Length) $($info.LastWriteTimeUtc.Ticks) $env:VICTORY_HOST_WAVE $todas"
    $carimboArq = Join-Path $Dados 'preparado.txt'
    $antes = if (Test-Path -LiteralPath $carimboArq) { [IO.File]::ReadAllText($carimboArq) } else { '' }
    if ($Acao -eq 'preparar' -or $antes -ne $carimbo) {
        $alvos = Get-ShaderTargets $cfg.PASTA_JOGO
        Show-Step '1/3' 'Traduzindo os shaders do titulo (so na primeira vez e depois de atualizar o LCF)'
        if ($alvos.Count -eq 1) { Write-Host '      Lendo a pasta do jogo inteira: num HD isso pode passar de 30 minutos.' }
        else { Write-Host '      Alguns minutos. Usa o processador; o jogo inicia sozinho no fim.' }
        & $lcf shaders @alvos 2>&1 | ForEach-Object {
            $l = "$_"
            if ($l -match '^progress: ([\d.]+) GB read, (\d+) files, (\d+) shaders, (\d+) s') {
                Write-Host -NoNewline ("`r      {0} GB lidos | {1} shaders | {2} decorridos     " -f $Matches[1], $Matches[3], (Format-Tempo $Matches[4]))
            } elseif ($l -match '^(\d+) shaders in the cache, (\d+) do not translate, (\d+) s') {
                Write-Host ("`r      Pronto: {0} shaders traduzidos em {1} ({2} nao traduzem: o jogo segue sem eles)." -f $Matches[1], (Format-Tempo $Matches[3]), $Matches[2])
            } elseif ($l -match '^(\d+) shaders in the cache, (\d+) s') {
                # A cada 1.000 traduzidos (dentro de um arquivo, como o shaders.rpf com ~26 mil, a linha de
                # leitura nao anda: esta sim).
                Write-Host -NoNewline ("`r      {0} de ~26 mil shaders traduzidos | {1} decorridos     " -f $Matches[1], (Format-Tempo $Matches[2]))
            } elseif ($l -match '^file: (\d+) sources, (.*)$') {
                Write-Host ("`r      {0}: {1} shaders                              " -f (Split-Path $Matches[2] -Leaf), $Matches[1])
            } elseif ($l -match '^\d{4}-\d\d-\d\dT') {
            } else { Write-Host "      $l" }
        }
        if ($LASTEXITCODE -eq 0) { [IO.File]::WriteAllText($carimboArq, $carimbo) } else { Write-Host "      a traducao terminou com erro $LASTEXITCODE; o jogo traduz o que faltar enquanto roda" -ForegroundColor Yellow }
    } else {
        Show-Step '1/3' 'Shaders: ja traduzidos.'
    }
    Show-Step '2/3' 'Compilando as pipelines que jogadas anteriores pediram (segundos; minutos depois de atualizar o LCF ou o driver)'
    & $lcf warm 2>&1 | ForEach-Object {
        $l = "$_"
        if ($l -match '^(\d+) of (\d+), (\d+) s') { Write-Host -NoNewline ("`r      {0} de {1} pipelines | {2} decorridos     " -f $Matches[1], $Matches[2], (Format-Tempo $Matches[3])) }
        elseif ($l -notmatch '^\d{4}-\d\d-\d\dT' -and $l -notmatch '^pipeline \d+') { Write-Host "`r      $l" }
    }
    Write-Host ''
} finally { Pop-Location; Remove-Item Env:VICTORY_HOST_WAVE -ErrorAction SilentlyContinue }
if ($Acao -eq 'preparar') { Write-Host 'Pronto. Rode jogar.bat para jogar.'; return }

# --- o jogo -------------------------------------------------------------------
$log = Join-Path $Dados ('logs\lcf-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date))
$w = [IO.StreamWriter]::new($log, $false, [Text.UTF8Encoding]::new($false)); $w.AutoFlush = $true
$w.WriteLine("# LCF console=$console chaves: $todas")
Show-Step '3/3' 'Iniciando o jogo'
Write-Host '      O jogo abre numa janela propria. Deixe esta aberta enquanto joga (pode minimizar).'
Write-Host '      Na primeira vez numa cena nova ele compila pipelines enquanto voce joga: alguns segundos lentos.'
Write-Host "      Log: $log"
Push-Location $Aqui
try { & $lcf run $cfg.EXE_JOGO --console $console --execute 2>&1 | ForEach-Object { $w.WriteLine("$_") } }
finally { Pop-Location; $w.Dispose() }
Write-Host "O jogo terminou. Log: $log"
