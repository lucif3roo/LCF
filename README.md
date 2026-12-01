# LCF

**LCF by Lucif3ro.** Uma camada de compatibilidade que roda um título de Xbox Series nativamente no Windows, a partir
dos arquivos da **sua** cópia. É um fork do [foxhound](https://github.com/readmet3xt-lab/foxhound), que por sua vez
descende do [VIctory](https://github.com/Marvisak/VIctory). O LCF soma ao foxhound as correções e medidas do nosso
projeto (veja [O que o LCF muda](#o-que-o-lcf-muda)).

> **Este repositório não contém nenhum arquivo, código ou asset do jogo.** Você precisa da sua própria cópia,
> obtida legalmente. O LCF não tem relação com o desenvolvedor ou a distribuidora do título, nem com a
> Microsoft/Xbox, a NVIDIA ou a AMD. Downloads oficiais só nas [Releases](https://github.com/Alexsander609/LCF/releases)
> deste repositório.

*English below.*

## Como usar (2 passos)

1. Baixe o `LCF-v<versão>.zip` da [última Release](https://github.com/Alexsander609/LCF/releases) e **extraia na
   pasta do jogo** (a pasta que tem o `.exe` do título).
2. Dê dois cliques em **`jogar.bat`**.

Na primeira vez o `jogar.bat` pergunta a pasta do jogo e o executável do título (já sugere os que encontrar) e
guarda as respostas em `lcf-config.txt`. Depois ele traduz os shaders do título (alguns minutos, até 15 na
primeira vez, uma vez por versão do LCF) e compila as pipelines. Das vezes seguintes ele vai direto.

| Arquivo | Para quê |
|---|---|
| `jogar.bat` | prepara o que faltar e inicia o jogo |
| `preparar.bat` | só traduz os shaders e compila as pipelines, sem iniciar |
| `configurar.bat` | menu: resolução, DLSS, perfil Series X/S, pastas |
| `scripts\get-dlss.ps1` | baixa o NVIDIA Streamline (DLSS) do GitHub da NVIDIA |

**DLSS (opcional, placas NVIDIA RTX).** A licença da NVIDIA não deixa o LCF distribuir as DLLs do DLSS. Para
ligar, rode uma vez, na pasta do LCF:

```
powershell -ExecutionPolicy Bypass -File scripts\get-dlss.ps1
```

Sem isso o jogo roda com o upscaling do próprio título. O padrão é DLSS Quality.

**Primeira vez numa cena nova:** as pipelines dela são compiladas enquanto você joga, então por alguns segundos
o jogo fica lento e podem faltar objetos. Tudo fica anotado, e o `jogar.bat` seguinte compila antes de iniciar.

**O Windows pode avisar "editor desconhecido"** (os programas não são assinados): "Mais informações" e depois
"Executar assim mesmo". As notas de cada Release dão o SHA-256 de cada arquivo, e você pode compilar o LCF você
mesmo (abaixo).

## Requisitos e desempenho

- Windows 10 ou 11, 64 bits. O `D3D12\D3D12Core.dll` (runtime Direct3D 12 da Microsoft) vai no zip; o Windows 10
  precisa dele.
- Processador com AVX2 (x86-64-v3: Intel Haswell / AMD Zen ou mais novo). O `lcf.exe` da Release é compilado assim.
- Placa com Direct3D 12, Shader Model 6.6 e mesh shaders. O caminho testado é NVIDIA RTX.
- **32 GB de RAM ou mais, e RAM + arquivo de paginação somando pelo menos 52 GB** (ou paginação gerenciada pelo
  Windows, o padrão): o jogo compromete uns 48 GB no total e, passado o limite do Windows, para ("Failed to
  allocate ...").
- A sua cópia do build **v1.0.2.1** do título (a pasta com o `game_scarlett_master.exe`). Outros builds podem até
  iniciar, mas os patches de imagem e o perdão do watchdog só valem para esse.
- **Disco:** com o jogo num HD mecânico as travadas de carregamento são bem maiores; num SSD elas caem pela
  metade.

**Testado:** Intel Xeon E5-2678 v3 (12 núcleos, 2014) + NVIDIA RTX 5060 Ti 16 GB, Windows 10, perfil Series X em
2560x1440 com DLSS Quality: **cerca de 13 FPS** (72–76 ms por quadro parado, 77–82 ms andando), com travadas de
1–2 s ao entrar em área nova. É jogável devagar, não é rápido. Detalhes em [docs/HARDWARE.md](docs/HARDWARE.md).

## O que o LCF muda

Sobre o foxhound, cada um com o motivo medido (os commits `LCF:` dizem onde):

- **Relógio do título por quadro** (`VICTORY_TIME_SCALE=frame`): o título dá um passo por quadro começado. Sem
  isso, abaixo de 30 FPS o mundo anda rápido demais.
- **Relay com ressincronia** (`VICTORY_RELAY_RESYNC=1`): o trecho mesclado volta ao cartão. Sem isso a imagem
  fica com faixas.
- **Comparação preguiçosa** (`VICTORY_LAZY_COMPARE_MB=128`, portado do VIctory-NVIDIA): cópias grandes no cartão
  são comparadas só onde foram escritas há pouco.
- **Perdão do watchdog** (`VICTORY_POKE`): o título se encerra se o laço principal fica 30 s sem andar; o LCF
  mantém o byte de perdão ligado. Agora em todo build, não só no de diagnóstico, e só aplicado no build do
  título que conhecemos (`VICTORY_POKE_BUILD`).
- O perfilador do build de diagnóstico marca as amostras tiradas numa travada e não derruba mais o processo.

As chaves que o `jogar.bat` usa estão em [scripts/lcf.ps1](scripts/lcf.ps1); o que cada uma faz está em
[docs/CONFIGURACAO.md](docs/CONFIGURACAO.md).

## Compilar você mesmo

Precisa de Git, Rust (rustup) e das Build Tools do Visual Studio, como no
[README do foxhound](docs/README-foxhound.md#build-it-yourself-instead). Depois:

```powershell
git clone https://github.com/Alexsander609/LCF
cd LCF
.\scripts\get-d3d12.ps1            # o D3D12Core.dll da Microsoft (nuget.org), uma vez
.\scripts\release-lcf.ps1          # compila e monta target\LCF-v0.1.zip
```

Ou só `cargo build --release -p victory`: o `jogar.bat` na raiz do repositório acha o
`target\release\victory.exe` sozinho.

## Créditos e licença

O LCF é o trabalho de muita gente antes dele: veja [CREDITS.md](CREDITS.md). Licença **GPL-3.0-or-later**, como o
VIctory e o foxhound ([LICENSE](LICENSE)); o único arquivo fora dela está em
[docs/asset-policy.md](docs/asset-policy.md). Fornecido como está, sem garantia de qualquer tipo.

---

# LCF (English)

**LCF by Lucif3ro.** A compatibility layer that runs an Xbox Series title natively on Windows from the files of
**your own** copy. A fork of [foxhound](https://github.com/readmet3xt-lab/foxhound), itself descended from
[VIctory](https://github.com/Marvisak/VIctory), with our project's fixes on top.

> **This repository contains no game files, code or assets.** You need your own legally obtained copy. LCF is
> not affiliated with or endorsed by the title's developer or publisher, Microsoft/Xbox, NVIDIA or AMD. Official
> downloads come only from this repository's [Releases](https://github.com/Alexsander609/LCF/releases).

## How to use (2 steps)

1. Download `LCF-v<version>.zip` from the [latest release](https://github.com/Alexsander609/LCF/releases) and
   **unpack it in the game's folder** (the one that holds the title's `.exe`).
2. Double-click **`jogar.bat`** ("play").

The first time it asks for the game folder and the title's executable (suggesting what it finds) and keeps the
answers in `lcf-config.txt`. It then translates the title's shaders (a few minutes, up to 15 the first time, once
per LCF version) and compiles the pipelines. `preparar.bat` ("prepare") only does that; `configurar.bat`
("configure") has a menu for resolution, DLSS, Series X/S profile and folders.

**DLSS** (optional, NVIDIA RTX): NVIDIA's licence does not let us ship it. Run
`powershell -ExecutionPolicy Bypass -File scripts\get-dlss.ps1` once; it downloads the Streamline SDK from NVIDIA's
GitHub. Without it the game uses the title's own upscaling.

## Requirements and performance

Windows 10 or 11 (64-bit; `D3D12\D3D12Core.dll`, Microsoft's Direct3D 12 runtime, is in the zip), a CPU with AVX2
(x86-64-v3), a Direct3D 12 card with Shader Model 6.6 and mesh shaders (NVIDIA RTX is the tested path), **32 GB of
RAM or more, with RAM and page file together at least 52 GB** (the game commits about 48 GB), and your own copy of
the title's build **v1.0.2.1**. An SSD halves the loading stalls.

**Tested:** Intel Xeon E5-2678 v3 + NVIDIA RTX 5060 Ti 16 GB, Windows 10, Series X profile at 2560x1440 with DLSS
Quality: **about 13 FPS** (72–76 ms a frame standing, 77–82 ms walking), with 1–2 s stalls when entering new areas.

## Credits and licence

See [CREDITS.md](CREDITS.md). **GPL-3.0-or-later**, as VIctory and foxhound ([LICENSE](LICENSE)). Provided as is,
without warranty of any kind.
