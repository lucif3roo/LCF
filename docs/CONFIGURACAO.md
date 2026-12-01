# Configuração do LCF

## `lcf-config.txt`

Fica ao lado do `jogar.bat`. O `jogar.bat` cria na primeira vez e o `jogar.bat configurar` muda; também dá para editar à
mão, uma linha `CHAVE=valor` por opção:

| Chave | Valores | Padrão |
|---|---|---|
| `PASTA_JOGO` | a pasta com os arquivos do título | perguntada na 1ª vez |
| `EXE_JOGO` | o executável do título (`game_scarlett_master.exe`) | perguntado na 1ª vez |
| `RESOLUCAO` | `1440` (2560x1440 nativo), `1080to1440` (cena 1920x1080, saída 1440p), `4k` (o original do Series X) | `1440` |
| `DLSS` | `off`, `dlaa`, `quality`, `balanced`, `performance` | `quality` |
| `PERFIL` | `series-x`, `series-s` (mais leve; ignora `RESOLUCAO`) | `series-x` |
| `STREAMLINE` | a pasta com `sl.interposer.dll` | vazio: procura `streamline\` ao lado do `jogar.bat` |
| `PASTA_CACHE` | onde ficam os shaders traduzidos e as pipelines (alguns GB; refeitos se apagados) | vazio: `cache\` ao lado do `jogar.bat` |
| `PASTA_DADOS` | onde ficam os saves e as configurações do jogo | vazio: `%LOCALAPPDATA%\victory\data` (a de todo VIctory) |

Os logs ficam em `logs\` ao lado do `jogar.bat`. Nada do LCF vai para o C: a não ser os saves, e só enquanto `PASTA_DADOS` estiver vazio. Para ver o que o `jogar.bat` faria sem rodar nada:
`powershell -ExecutionPolicy Bypass -File scripts\lcf.ps1 -Ensaio`.

## As chaves `VICTORY_*` que o `jogar.bat` liga

As herdadas do foxhound estão comentadas em [scripts/lcf.ps1](../scripts/lcf.ps1). Cada chave tem um
comentário no código onde é lida. As do LCF:

| Chave | Valor | O que faz | Por quê |
|---|---|---|---|
| `VICTORY_TIME_SCALE` | `frame` | o relógio do título anda um passo por quadro começado | abaixo de 30 FPS um fator fixo não casa com a taxa, e o mundo acelera |
| `VICTORY_TIME_HZ` | `30` | a taxa de passos do título | a do console |
| `VICTORY_RELAY_RESYNC` | `1` | a mescla do relay manda o trecho mesclado de volta ao cartão | sem isso, faixas na imagem |
| `VICTORY_LAZY_COMPARE_MB` | `128` | cópias de 128 MB ou mais no cartão são comparadas só onde foram escritas há pouco | portado do VIctory-NVIDIA; 76,0 → 72,4 ms por quadro parado (uma rodada de cada) |
| `VICTORY_LAND_THREADS` | `3` | threads que põem na memória do título o que os shaders escreveram (padrão: núcleos ÷ 4, de 1 a 4) | a configuração usada em todas as medidas do LCF |
| `VICTORY_POKE` | `71b6331:1` | escreve o byte de perdão do watchdog do título duas vezes por segundo | o título se encerra quando o laço principal fica 30 s sem andar |
| `VICTORY_POKE_BUILD` | `b99f876b74d4a77f` | só aplica o `POKE` nesse build do título | o endereço é de um build; em outro seria outro byte |

## Chaves de diagnóstico

Precisam do build de diagnóstico (`cargo build --profile diag -p victory --features diagnostics`):
`VICTORY_PROFILE`, `VICTORY_PROFILE_ALSO` (amostrar threads paradas pelo nome, como `title-main`),
`VICTORY_DSTORAGE_LOG`.
