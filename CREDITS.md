# Créditos / Credits

O LCF é uma camada fina sobre o trabalho de muita gente. Quase todo o código aqui foi escrito pelos projetos
abaixo. O histórico do git preserva os commits do foxhound como foram feitos; os do LCF começam com `LCF`.

*LCF is a thin layer over many people's work; almost all code here was written by the projects below. The git
history keeps foxhound's commits as made; LCF's own begin with `LCF`.*

## LCF

- **Lucif3ro**: o projeto LCF, as medidas (fases 1–85) e as mudanças marcadas `LCF` no código.
- Parte do código e das análises do LCF foi escrita com [Claude Code](https://claude.com/claude-code).

## A base: foxhound

- **[readmet3xt-lab/foxhound](https://github.com/readmet3xt-lab/foxhound)**: o fork do qual o LCF parte desde a
  fase 83. Os scripts `scripts\lcf.ps1` e `scripts\release-lcf.ps1` são derivados dos dele
  (`play-foxhound.ps1`, `build-launcher.ps1`, no repositório deles).

## Portado para o LCF

- **[trustno1-coder/VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA)** (GPL-3.0-or-later):
  `crates/victory-gpu/src/host/lazy.rs` (`VICTORY_LAZY_COMPARE_MB`), sem mudança além do cabeçalho de atribuição.
  Os ganchos em `host.rs` são nossos.

## Referências (lidas, sem código copiado nesta árvore)

- **[OBERON-gg/miranda](https://github.com/OBERON-gg/miranda)**: o probe e o censo da memória `inplace`, e a
  escrita pela view do runtime.
- **[Yaekai/victory-scarlett-3070](https://github.com/Yaekai/victory-scarlett-3070)**: a ideia de recursos tiled
  sobre a memória do título. Partes desse fork derivam do XCL (GPL-2.0-only), por isso nada dele foi copiado.
- **[XCL](https://github.com/ivall/xcl)** (GPL-2.0-only): lido para ver como o mesmo título se comporta em outra
  camada. Nenhum código dele está aqui; GPL-2.0-only não é compatível com esta licença.

## Herdado do foxhound (a lista de créditos dele)

- **[VIctory](https://github.com/Marvisak/VIctory)** de Marvisak e colaboradores: o loader, os serviços de
  runtime, o back end Direct3D 12 e o recompilador de shaders.
- **[fxceless/victory-fork](https://github.com/fxceless/victory-fork)** e as pessoas cujos pull requests ele
  carrega.
- **[avatarmanz/VIctory-7900XTX](https://github.com/avatarmanz/VIctory-7900XTX)**: a linha de submissão, as
  guardas de escrita, o relay e boa parte do trabalho de velocidade.
- **[codec-d/cool_fox](https://github.com/codec-d/cool_fox)**: a base de onde o foxhound foi tirado.
- **[DexNom/VIctory](https://github.com/DexNom/VIctory)**: saída nativa 1440p, o caminho FidelityFX no Series X,
  correções de ray tracing.
- **[Belobug/VIctory-Belobug-AMD](https://github.com/Belobug/VIctory-Belobug-AMD)**: a estimativa de luz, os
  renderer ports (heap de constantes no lugar, registros de heap), a ordem de upload de texturas, a chave de taxa
  de quadros.
- Correções tomadas como patches de fonte: a rotação do BC7 (fxceless), sobras violeta das probes tiradas da
  estimativa de luz (Ahyildiz, depois de Belobug), views de buffer cru mantidas dentro do buffer (lichenlang89,
  via CuteBooty/victory-8gb), slots dinâmicos de descritor devolvidos só ao próprio heap
  (fxceless/victory-fork#1324), estatísticas fora dos builds de release (LucaruluDev).
- **VIctory-NVIDIA** e os autores dos commits portados dele no foxhound v0.8: Yve (convolução de DSP de áudio),
  qlfu, Ethan Anderson, Wiktorxd-1, 0xkn0wh3r3, harrisotiropoulos-jpg, mint17, BE29ZZ (com ToolxMaster,
  Miquella135, adrianmjim e Robotniq), Capt-Speed, henriazz10 e shawn.
- **[FQY55kai/ZJOU-VICTORY](https://github.com/FQY55kai/ZJOU-VICTORY)**,
  **[myokex/victory-amd](https://github.com/myokex/victory-amd)** (com Spexivus, joroyt e tightfall), Joshua Odom,
  **Geckomacabre** e **cxy0072019-sketch**.
- Mods: o carregamento de `%LOCALAPPDATA%\victory\mods` (PR #37, de openragee).

## De terceiros, não incluídos ou com licença própria

- **NVIDIA Streamline, DLSS e Reflex** são da NVIDIA. Não vão no LCF; `scripts\get-dlss.ps1` baixa do GitHub da
  NVIDIA, sob a licença dela.
- **`D3D12\D3D12Core.dll`** (D3D12 Agility SDK) é da Microsoft, redistribuído sob a licença dela
  (`D3D12\LICENSE.txt` no zip).

## Licença

GPL-3.0-or-later ([LICENSE](LICENSE)), como o VIctory e o foxhound.
