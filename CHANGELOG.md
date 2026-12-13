# Changelog

## 0.13.1 · 2026-12-13 · AURAshell XV.I

- A barra deixa de exibir medidores permanentes e volume. O indicador temporário aceita posição por canto em **Composição → Painéis**.
- **Gestos → OSD** permite ordenar e dimensionar módulos e botões, ajustar espaços e inserir uma imagem ou GIF local na coluna de energia. A animação para quando a coluna fecha.
- Aura CLI 0.1.0 adiciona diagnóstico, instalação por usuário, atualização com gerações, reversão e restauração dos diretórios anteriores. [Guia](docs/Distribution.md).
- A automação prepara o binário Linux x86_64 e as somas SHA-256 para revisão manual.

## 0.13.0 · 2026-12-12 · AURAshell XV

- **Ajustes → Gestos** adiciona regiões de borda por monitor e composição, sete modelos editáveis, prévia segura, etapas, desfazer e exportação. O recurso começa desligado.
- No Classic Session, o volume avança para dentro e os controles de sessão surgem junto à borda. A ordem pode mudar em cada etapa. Soltar um gesto nunca confirma uma ação de sessão.
- As apresentações reutilizam os serviços do desktop, respeitam bloqueio, inicialização e tela cheia e podem transferir a camada ao launcher e a outros painéis.
- [Guia](docs/Gestures.md) · [Testes](docs/Testing.md#gestures) · [Desempenho](docs/GesturePerformance.md)

## 0.12.0 · 2026-12-12 · AURAshell XIV

- Volta o indicador de inicialização em tela cheia com as quatro formas originais, rotação contínua e a última paleta do papel de parede.
- O Hyprland inicia o Quickshell sem a espera fixa de dois segundos. A transição acompanha a primeira renderização das barras em cada monitor, com limite de espera em caso de falha.
- **Ajustes → Inicialização** oferece prévia, sequência de formas, cores, ritmo, movimento reduzido e preferências separadas para login, reinício e recarga.
- [Testes de inicialização](docs/Testing.md#startup) em sessão privada, incluindo falhas, recarga, persistência e dois monitores.

## 0.11.3 · 2026-12-12 · AURAshell XIII.VII

- Busca mais responsiva durante a reprodução por MPD e MPRIS. A onda do minirreprodutor mantém a velocidade com menos atualizações. O espectro evita reiniciar o CAVA ao apagar rapidamente uma consulta.
- Reaproveitamento de linhas e dos dados de aplicativos. Resultados tardios não reposicionam a lista durante a rolagem. Capas menores na prévia e abertura sob demanda da grade de fontes.
- Correção do foco na reabertura rápida da busca e do ciclo de vida do módulo de mídia ao alternar entre controles e ajustes.
- A busca de emojis filtra o catálogo no processo auxiliar já usado pela busca de arquivos.
- Testes em Hyprland isolado para reprodução, digitação, seleção, rolagem, busca lenta e descarte de respostas antigas. [Medições e limites](docs/Performance.md).

## 0.11.2 · 2026-12-12 · AURAshell XIII.VI

- Navegação entre painéis mantém a camada Wayland, o fundo e a região de entrada. Recorte real nos cantos, posicionamento pelas quatro bordas e retomada de transições interrompidas.
- A navegação automática alcança painéis distantes no mesmo monitor. O modo de sobreposição continua respeitando a área de interseção.
- O Studio usa o posicionamento de produção para prévias. Perfis e rascunhos anteriores continuam disponíveis.
- [Game Hub e modo de jogo](docs/Gaming.md) com biblioteca local Steam e atalhos de aplicativos, busca g:, regras de janela, perfis, HUD opcional e ajustes temporários de atividade.
- Testes de navegação, foco, jogos, recarga e restauração em sessões privadas. [Medições](docs/Performance.md).

## 0.11.1 · 2026-12-12 · AURAshell XIII.V

- Corrigida a gravação repetida de configurações idênticas. Uma falha mantém as alterações disponíveis para nova tentativa.
- Composição, tipografia e editores de layout preservam rascunhos durante a navegação. O painel de controle e os ajustes compartilham a mesma superfície e o mesmo foco.
- Transições de navegação da busca para ajustes, arquivos e monitor, de avisos para a central e dos controles de mídia para o volume. Opções em **Composição → Movimento → Navegação**.
- Barras laterais usam listas verticais, indicadores empilhados e ancoragem pela borda visível. O painel se desprende em tela cheia.
- Testes de persistência, falhas, quatro bordas, troca de superfícies, retomada de foco e remoção de tela em sessão isolada. [Detalhes](docs/Composition.md#cohesion-and-polish).

## 0.11.0 · 2026-12-11 · AURAshell XIII

- **Composição** reúne Bar Studio, molduras, painéis, curvas de movimento e perfis por monitor. Sete modelos editáveis preservam o visual clássico como padrão.
- Barras horizontais e verticais, grupos independentes, rolagem local, alças de edição e módulos de mídia, calendário, áudio, arquivos e recursos.
- Encaixes côncavos exigem uma superfície contínua visível. A expansão da ilha reutiliza seu próprio fundo. Sem espaço suficiente, o painel flutua com os quatro cantos arredondados.
- Atalhos configuráveis para revelar barras e abrir o Studio. A busca aceita `cmd: toggle frame`, `cmd: switch composition` e `s: screen frame`.
- Novos testes de topologia, regiões de entrada, troca de telas, persistência e custo de renderização. Veja o [guia de composição](docs/Composition.md) e as [medições](docs/Performance.md).

## 0.10.0 · 2026-12-11 · AURAshell XII

- **Super+Shift+M** abre o Aura Monitor no monitor ativo. Barra, painel de controle, widget Sistema e busca compartilham o serviço de métricas.
- CPU, memória, GPU, discos, rede e sensores com gráficos pausáveis. O Studio oferece seis layouts, módulos ajustáveis e importação local em JSON.
- A busca `p:` abre a inspeção de processos do usuário. Ações individuais pedem confirmação e verificam a identidade do processo. btop continua disponível no editor do painel.
- Alertas opcionais e gravações em memória com comparação e exportação CSV ou JSON. Veja o [guia](docs/Monitor.md), o [serviço](docs/Telemetry.md) e as [medições](docs/Performance.md).

## 0.9.0 · 2026-12-11 · AURAshell XI

- Super+A reúne doze fontes locais com prefixos configuráveis, ordenação por relevância ou grupos, prévias e ações pelo teclado.
- Busca na biblioteca do Aura Music pelo serviço MPD existente. Reprodução, fila, favoritas, capas e controles de mídia funcionam com a janela fechada.
- Arquivos usa pastas selecionadas, favoritos e dados recentes do Aura Files. Processos mostra CPU e memória sob demanda. Histórico da área de transferência permanece fora da busca geral por padrão.
- AURA Settings → Busca reúne fontes, aparência, seções iniciais, histórico e marcadores. O editor de atalhos agora inclui Super+A.
- Testes isolados de busca, cancelamento e reprodução e um comparativo com X.V. Veja o [guia](docs/Launcher.md) e as [medições](docs/Performance.md).

## 0.8.0 · 2026-12-11 · Project AURA X.V

- AURAshell passa a usar o repositório oficial e a instalação em `~/AURAshell`. O instalador verifica dependências, registra os links anteriores e oferece restauração. Os pontos de entrada Java antigos continuam disponíveis.
- A organização do Quickshell separa serviços, componentes visuais, superfícies, utilitários, Music e Files. A identidade da configuração, os dados persistentes e a autenticação foram mantidos.
- O monitor do papel de parede reage a mudanças. A paleta gerada fica separada do código, a rota de rede é compartilhada e o painel reutiliza o tempo de atividade da barra.
- Files reduz o custo de listagem e cancela trabalho obsoleto. A navegação local passa a ter prioridade sobre uma solicitação externa pendente. Music reaproveita metadados em mudanças do mixer e limita pedidos de capas.
- Os testes cobrem recuperação da instalação, operações com arquivos, reprodução, IPC e fluxos gráficos em um ambiente Hyprland isolado. Veja as medições e limitações em [Performance](docs/Performance.md).

## 0.7.0 · 2026-12-11 · AURA X

- Aura Files abre com Super+E em um painel nativo redimensionável. Inclui abas, divisão em dois painéis, favoritos, início com histórico local, pesquisa, grade, lista e modo compacto.
- Cópias em segundo plano, controle de conflitos, lixeira, restauração, desfazer com verificação de alterações e confirmação de exclusão permanente.
- Prévia com Espaço, miniaturas em cache, áudio curto, dispositivos via GIO e transferência de arquivos pela área de transferência Wayland.
- Integração com a barra, launcher, painel de controle, Aura Capture, Aura Music, atalhos e configurações. Registro de aplicativo e FileManager1 são opcionais. Associações existentes são preservadas.

## 0.6.0 · 2026-12-11 · AURA IX

- Aura Music traz janela redimensionável, minirreprodutor, tela cheia, biblioteca do MPD, busca por teclado, seleção múltipla, fila, favoritas, playlists e histórico local.
- Capas locais e incorporadas, paleta independente, formas M3, progresso ondulado, espectro compartilhado e letras sincronizadas. A busca no LRCLIB requer ativação explícita.
- Barra, painel, launcher, configurações, teclas multimídia e widgets usam a sessão de mídia da AURA. O MPD continua tocando ao fechar a janela.
- O instalador passa a declarar FFmpeg para as capas e libnotify para os avisos opcionais.

## 0.5.2 · 2026-12-05

- O painel de controles abre com todos os botões habilitados na mesma grade. O lápis permite reorganizar os próprios botões, mudar a largura pela alça curva e remover pelo ×. O botão + recupera atalhos removidos e oferece captura de região, área de transferência, seletor de cores e temporizadores.
- A edição mantém o volume, o conteúdo de mídia e as notificações visíveis e respeita a ordem e os tamanhos já salvos.

## 0.5.1 · 2026-12-05

- A barra mantém cinco áreas de trabalho. Formas do m3shapes identificam áreas ocupadas e permanecem estáveis durante a sessão. Ícones de janelas e bandeja ganham espaço e paginação conforme a largura disponível.
- O painel de controles pode ser redimensionado pela alça inferior esquerda. Um clique duplo restaura o ajuste ao conteúdo. Atalhos compactos e largos compartilham a grade com notificações agrupadas e expansíveis.
- O controle de volume tem extremidades menos arredondadas, indicador de valor e alça estreita. O ícone de reprodução se transforma em pausa no painel e nos widgets de mídia, respeitando a preferência por movimento reduzido.

## 0.5.0 · 2026-12-04

### AURA VIII · Utilitários de desktop

- Capturas de região, janela, monitor e desktop copiam PNG diretamente para a área de transferência. A prévia permite copiar, salvar ou editar, com recorte, caneta, texto, formas e pixelização.
- Histórico local opcional de texto e imagens, itens fixados e exclusões. Seletor de cores com cópia em HEX, RGB ou HSL.
- Gravador Wayland sob demanda, áudio opcional, perfis de qualidade, indicador na barra e ações de conclusão.
- O launcher ganha calculadora, conversões, busca opcional de arquivos pessoais e ações de utilitários. Temporizadores nomeados e cronômetro preservam o estado.
- Ajustes de utilitários, dispositivos e atalhos se integram à AURA Settings. Os atalhos têm detecção de conflitos e recuperação do último mapa.

## 0.4.0 · 2026-12-04

### AURA VII · Widgets no desktop

- O Desktop Widgets Studio compartilha formas e tipografia com o editor da tela de bloqueio. Suas composições ficam em uma biblioteca independente. O preset Constelação combina clima, relógio analógico, mídia e espectro.
- Posicione e redimensione widgets na prévia ou no desktop. O editor inclui encaixe opcional, camadas, monitores, atalhos de aplicativos e transferência de layouts JSON.
- Quatro perfis de movimento ajustam a resposta da mola e a elasticidade. Painéis, botões, widgets, notificações e papel de parede têm controles individuais.
- O centro de notificações preserva os cartões durante mudanças de grupo. As notificações aceitam arraste horizontal. O espectro inclui pontos e onda, com um único processo de captura compartilhado.

## 0.2.0 · 2026-12-02

### AURA V · Expressive controls and motion

- The control center prioritizes connectivity, separates notification access from Do Not Disturb, and brings audio output, mute and the segmented master slider together. Playback transport uses a connected group and a full-width wave with elapsed and total time. Optional local artwork colors are sampled on demand.
- Settings has a navigation rail on wide displays and a section chooser on compact displays. The Components section adds dark, light and system color schemes. Media presentation and spectrum geometry use the existing settings file.
- The desktop type scale distinguishes large time, numerical, title, label and body roles. Focus indicators, connected corners, switch feedback and palette-aware foregrounds are shared across panels. Notifications identify apps and mark critical messages in text. The notification privacy flag follows both compositor lock signals so panels reopen after an unlock on Quickshell 0.3.2.
- The spectrum uses native elapsed-time attack and decay and skips duplicate capture frames before allocating bar data. Thickness and corner rounding can change independently of capture resolution.
- Launcher focus surrounds the search field, selection uses the configured shape family, and the empty state distinguishes search from favorites. Panel scale and movement follow the same reversible spring.


### AURA IV · Expressive desktop

- Quickshell now delivers notifications, groups them by application and keeps a bounded local history. The bar shows unread counts. Banners support application actions, image previews, urgency and hover-paused expiration. Notifications settings cover DND, sound, placement, retention, per-application banners and lock privacy.
- The desktop type system inherits global, semantic-role, component and widget settings. Typography Studio adds size, installed-font axes and a control tile preview. Locally available Google Sans Flex or Roboto Flex can supply the interface face. The installed system sans remains the fallback.
- Settings adds component shape and density, motion profiles, and audio visualization controls. The spectrum retains 60 Hz CAVA sampling and adds adjustable resolution, smoothing, gain, geometry and mirrored bars. Capture runs only for active playback with a visible consumer.
- The launcher adds category filtering, keyboard-accessible favorites and a direct emoji picker shortcut. The control center can select a PipeWire output beside its segmented volume slider.
- Notification ownership migrates from the running SwayNC user service on this installation. SwayNC remains installed with its theme for rollback. The native history starts with newly delivered notifications. Client actions and image payloads are available while their notifications are live.


### Added

- Typography Studio adds installed-font selection, weight and width axes, independent glyph scales, tracking and line height. Tall Thin is available per component or per lock widget. The shared clock preview fits the transformed text above the authentication area.

- Lockscreen Studio adds six editable presets and ten widget types, with a shared preview, grid snapping, resizing, keyboard controls, undo/redo and named layout storage. The Studio can preview media availability, authentication focus, light and dark colors and three aspect ratios.
- The lock surface can display a dedicated wallpaper, solid color or tonal gradient. System metrics and media are shared with the shell. Optional weather uses a manually entered city and the spectrum listens only during playback.

- AURA Settings previews the desktop and lock clock, extracts three wallpaper palettes, and applies wallpaper, contrast, transition duration, clock style and size. About displays the local version, Git revision and runtime information.
- The first AURA pass added MPD and MPRIS playback controls, an editable control center and a themed notification center. These features were present in the working tree before formal versioning began.

### Changed

- The lock background now uses wallpaper or theme colors. The session lock request no longer captures the unlocked desktop. The editable grid is clipped above the existing authentication area.

- Volume now uses a speaker inside a thick split track with a separate vertical handle. Playback progress uses a thick wave, a straight remainder and an end dot. Pointer seeking commits on release.
- Standalone bar buttons have balanced silhouettes. Connected controls use rounded outer ends, smaller inner corners and animated selection feedback.
- The settings tile opens AURA Settings. The original Hyprland configuration editor remains available under About.

### Fixed

- Panel Escape handling now follows keyboard focus. The old global shortcut could crash Qt during shell shutdown. The picker and Studio survived repeated private-session restarts, and Escape closed Settings, controls and the launcher.
- A cached wallpaper image now supplies the blurred background. The 4:3 preview fills correctly at its right edge.

- The emoji picker displays and copies full Unicode sequences, searches English and Portuguese names, aliases and keywords, and remembers the last 24 distinct selections. Clipboard bytes were verified for wilted flower, a variation selector, a skin tone, a flag and a ZWJ sequence.

- The first pass corrected MPD time parsing, seeking, tray submenu activation and named-workspace clipping. These fixes were verified on the installed desktop.

### Performance

- Across two cold starts per build on a private 1920 × 1080 output configured at 100 Hz, AURA III averaged 200.8 MiB RSS and its immediate backup averaged 212.5 MiB. Five-second idle samples ranged from 0.2% to 0.6% of one CPU core.
- In six-second warm samples, the static Studio used 277.3 MiB and 0.17% of one core. A lock presentation with media playing used 252.9 MiB and 0.50%. With the spectrum enabled, the shell used 2.00% and CAVA added 1.67% and 14.0 MiB. CAVA exited when the presentation was hidden or motion was reduced.
- Loading the wallpaper settings page on demand reduced the median time to the first Studio frame from 80.5 to 44.5 ms across eight openings per run. The final median and 95th-percentile frame-swap intervals during opening were 12 and 25 ms.
- The first pass averaged 203.8 MiB cold RSS across two starts, versus 202.7 MiB for its backup. On a private 1920 × 1080 Hyprland output at 100 Hz, the refined launcher and control center had 11 ms median frame-swap intervals and 20–21 ms 95th percentiles.
- AURA II averaged 207.2 MiB cold RSS across two starts, versus 207.8 MiB for its immediate backup. Both ran on the same isolated 1920 × 1080 Hyprland output at 100 Hz with a private PipeWire sink. Measured after three seconds of startup and six seconds idle.
- Across repeated panel openings at 300 ms toggle intervals, the final median / 95th-percentile frame intervals were 11 / 20 ms for the launcher, 12 / 22 ms for controls and 11 / 21 ms for Settings. Caching sampled palettes by image revision reduced the worst Settings interval observed in these runs from 138 to 35 ms. The music wave updates on playback or layout changes.

The repository had no release tags at the introduction of VERSION. The initial development version is a baseline for future releases. Earlier unversioned work is identified above.
