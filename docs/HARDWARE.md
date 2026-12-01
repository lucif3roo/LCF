# Hardware testado

| Peça | O PC das medidas do LCF |
|---|---|
| Processador | Intel Xeon E5-2678 v3 (Haswell-EP, 12 núcleos / 24 threads, 2014) |
| Placa de vídeo | NVIDIA GeForce RTX 5060 Ti 16 GB |
| Sistema | Windows 10 Pro 22H2 (com o `D3D12Core.dll` do Agility SDK) |
| Disco | jogo num HD SATA; os arquivos de streaming mais lidos num SSD, por link |

Perfil Series X, 2560x1440, DLSS Quality, build de diagnóstico, rodadas de 15 minutos no início do prólogo:

| Situação | Tempo de quadro | FPS |
|---|---|---|
| Parado, cena carregada | 72–76 ms | ~13 |
| Andando (fora das travadas) | 77–82 ms | ~12–13 |
| Entrando em área nova | travadas de 1–2 s, algumas maiores | — |

## Onde o tempo vai

Neste PC o limite é o processador, não a placa: a thread que prepara cada quadro para a GPU fica ocupada quase o
quadro inteiro. Cerca de metade disso é manter as cópias da memória do título em dia (refresh e write-watch).

## As travadas

Aparecem só quando entra conteúdo novo (andar, mudar de cena). Três causas medidas:

1. **Leitura e descompressão dos arquivos do jogo** (DirectStorage): num HD mecânico as leituras levam 13–67 ms
   cada e a fila cresce; com os arquivos mais lidos num SSD a fila caiu pela metade.
2. **Residência de memória da GPU** (`MakeResident`) síncrona, às vezes por segundos.
3. **Esperas internas do próprio título** entre a thread de render, a de atualização e os jobs dele.

O SSD ajuda na primeira (medido). Em outro PC não medimos.
