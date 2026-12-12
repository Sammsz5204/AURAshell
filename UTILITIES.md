# AURA VIII · Utilitários

Abra **AURA Settings → Utilitários** ou procure a ação no launcher. As preferências ficam no grupo `utilities` de `desktop-preferences.json`, no diretório de estado da configuração Quickshell.

## Capturas

| Atalho padrão | Ação |
| --- | --- |
| Super + Shift + S | Selecionar região. Esc cancela. |
| Print | Capturar todo o desktop |
| Alt + Print | Capturar os limites da janela focada |
| Super + Shift + V | Abrir o histórico local |
| Super + A | Busca universal · configurável em Atalhos |

Arraste para selecionar a região e cole diretamente com **Ctrl+V**. O PNG já está na área de transferência quando a prévia aparece. Fechar a prévia preserva a seleção até outro aplicativo substituí-la ou a sessão terminar. Use **Salvar** para guardar o arquivo. A pasta padrão é `~/Pictures/Screenshots`. Nomes repetidos recebem um sufixo numérico.

Em **Capturas**, escolha monitor, atraso, cursor, som, posição e duração da prévia. O formato do nome aceita códigos de data como `%Y-%m-%d_%H-%M-%S`. A cópia automática vem ligada e o salvamento automático vem desligado. A seleção de janela captura os pixels visíveis dentro de seus limites.

Em **Editar**, arraste sobre a imagem para recortar, desenhar, marcar, criar setas e retângulos ou pixelizar. Para texto, digite a anotação e clique na imagem. As setas no cabeçalho desfazem e refazem operações. **Copiar edição** e **Salvar edição** exportam um PNG achatado.

## Histórico, cores e gravação

- **Histórico** é opcional e começa desligado. Guarde entre 5 e 200 entradas. A carga útil total é limitada a 32 MiB, com até 12 MiB por PNG. Itens fixados têm prioridade de retenção. Apague entradas ou limpe tudo no painel. O seletor reconhece PNG e texto simples. Setas navegam e Enter copia.
- O histórico e suas miniaturas ficam em `clipboard/` no diretório de estado do Quickshell. Desativar interrompe a coleta. Limpar remove também os itens fixados. Ofertas que indicam conteúdo secreto são ignoradas. As exclusões por aplicativo comparam a classe da janela focada, pois o protocolo de clipboard não identifica o produtor.
- **Cores** copia HEX ao amostrar. O cartão também oferece RGB, HSL e o botão de favoritos. As cores recentes e favoritas ficam nas preferências. A paleta da shell é independente.
- **Gravação** começa com uma ação explícita. Use monitor, região ou área da janela focada. A área da janela permanece fixa durante a gravação. Clique no indicador ● com o tempo na barra ou use o painel para parar. Abra o vídeo ou a pasta na notificação. O formato é MKV com H.264 e AAC quando há áudio. A pasta padrão é `~/Videos/AURA`.
- Os perfis são 720p30 a 3 Mbit/s, 1080p60 a 5,5 Mbit/s e 1080p60 a 9 Mbit/s. O modo personalizado controla altura, FPS e bitrate. A captura respeita o tamanho original e requer uma região em um único monitor sem rotação. O limite de 60 FPS evita prometer captura a 100 FPS neste hardware. VA-API é verificada na inicialização de cada gravação, com x264 como alternativa.

## Launcher e relógios

Digite `sqrt(81)+50%`, `2*(3+4)` ou `2 km to m` e pressione Enter para copiar. Funções trigonométricas usam radianos e `%` divide o valor por 100.

Use `f:` para uma consulta explícita. Para incluir arquivos na busca universal, habilite a opção em **Sistema**. Consulte o [guia de busca](docs/Launcher.md). Digite `file ` para os recentes ou `arquivo nome` para pesquisar. Enter abre o arquivo e o menu do resultado permite abrir a pasta ou copiar o caminho. A consulta percorre pastas pessoais XDG sob demanda, com limite de tempo, entradas e resultados. Diretórios ocultos, pastas privadas e extensões de credenciais comuns são excluídos.

**Relógios** dispõe de cronômetro, temporizadores nomeados e um atalho de 25 minutos. Os horários finais são persistentes. Temporizadores vencidos durante uma interrupção são processados quando a shell volta. O indicador da barra abre os relógios.

## Atalhos e disponibilidade

Em **Atalhos**, clique numa combinação, pressione as teclas e use Esc para cancelar. AURA verifica conflitos no mapa normal do Hyprland antes de aplicar, mantém um backup e pode restaurar os padrões. A combinação já usada pelo compositor pode ser interceptada antes de chegar ao gravador. Super + A é o atalho preexistente e aparece para consulta.

Somente os atalhos gerenciados por AURA usam `$XDG_STATE_HOME/aura-utilities/keys.tsv` (padrão `~/.local/state/aura-utilities/keys.tsv`). O backup anterior fica em `keys.previous`. Aplicar um atalho solicita o reload normal do Hyprland. A seção **Sistema** mostra a disponibilidade dos utilitários, saídas de vídeo, recursos e dispositivos de áudio.

Os backends usam grim, slurp, ImageMagick, FFmpeg, pactl, Python e o compositor local. A shell usa wl-copy e hyprpicker quando instalados. Nesta máquina os substitutos são data-control Wayland e slurp + grim. Os pequenos clientes Wayland de clipboard e vídeo são compilados no primeiro uso com o compilador, wayland-scanner, libwayland-client e os protocolos já instalados. Nenhum serviço de rede é usado pelos utilitários.

Para automação, use `qs -p ~/.config/quickshell ipc call utilities region`. Outras ações são `desktop`, `window`, `monitor NOME`, `delayed`, `clipboard`, `color`, `record` (abre os controles), `stop`, `timers`, `settings` e `studio`.
