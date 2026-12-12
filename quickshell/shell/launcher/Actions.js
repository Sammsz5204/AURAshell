.pragma library

// IDs are persisted by bookmarks. Targets are typed data, never command strings.
const settings = [
    ["wall","Papel de parede e cores","wallpaper background palette tema",0],
    ["type","Tipografia","font texto relógio clock tall thin",3],
    ["look","Componentes e aparência","theme light dark cores forma densidade",4,"scheme"],
    ["motion","Movimento","motion animation animação velocidade intensidade",5,"reduce"],
    ["audio","Visualização de áudio","spectrum espectro música barras",6],
    ["media","Mídia e Aura Music","music player reprodutor capas mpd",8],
    ["notices","Notificações","notifications banners silêncio sons",7,"dnd"],
    ["widgets","Widgets da área de trabalho","desktop layout personalização",9,"widgets"],
    ["lock","Lockscreen Studio","lock tela bloqueio relógio",1],
    ["tools","Utilitários e capturas","screenshot print delay",10],
    ["clip","Histórico da área de transferência","clipboard privacidade",10,"","Histórico"],
    ["rec","Gravação da tela","screen recording vídeo fps",10,"","Gravação"],
    ["picker","Seletor de cores","color picker",10,"","Cores"],
    ["clock","Relógios","stopwatch timer cronômetro",10,"","Relógios"],
    ["keys","Atalhos do teclado","shortcuts keybinds",10,"","Atalhos"],
    ["system","Sistema e dispositivos","system power saída entrada energia",10,"","Sistema"],
    ["files","Aura Files","files pastas miniaturas arquivos",11],
    ["launcher","Busca universal","launcher fontes prefixos marcadores bookmarks",12],
    ["about","Sobre a AURAshell","versão changelog release",2]
]
const commands = [
    ["files","Aura Files","Explorar arquivos e pastas","󰉋","files folder downloads"],
    ["music","Aura Music","Abrir biblioteca de música","󰝚","music player"],
    ["controls","Central de controle","Abrir controles rápidos","󰒓","panel settings"],
    ["notifications","Central de notificações","Abrir histórico de notificações","󰂚","notifications notices"],
    ["wall","Trocar papel de parede","Escolher imagem e paleta","󰸉","wallpaper"],
    ["studio","Desktop Widgets Studio","Organizar widgets da área de trabalho","󰕰","desktop"],
    ["lock","Lockscreen Studio","Personalizar a tela de bloqueio","󰌾","lockstudio"],
    ["settings","AURA Settings","Ajustes da área de trabalho","󰒓","config"],
    ["launcher","Configurar a busca","Fontes, atalhos e marcadores","󰍉","launcher"],
    ["reduce","Reduzir movimento","Alternar animações do sistema","󰄭","motion"],
    ["clipboard","Histórico da área de transferência","Ver itens copiados","󰅍","clipboard"],
    ["emoji","Seletor de emoji","Pesquisar todos os emojis","󰞅","emoji"],
    ["tools","Ferramentas de captura","Configurar capturas de tela","󰹑","screenshot"]
]
const tools = [
    ["timers","Temporizadores","Gerenciar relógios e alarmes","󰔛","timer clock pomodoro"],
    ["watch","Cronômetro","Iniciar ou pausar o cronômetro","󱎫","stopwatch"],
    ["region","Capturar região","Selecionar área da tela","󰹑","screenshot print"],
    ["desktop","Capturar desktop","Todos os monitores","󰍹","screenshot print"],
    ["window","Capturar janela","Janela em foco","󰖯","screenshot print"],
    ["record","Gravar tela","Abrir opções de gravação","󰑋","screen recording"],
    ["color","Selecionar cor","Copiar uma cor da tela","󰈋","color picker"],
    commands[4],commands[2],commands[3]
]
function registered(id) {return commands.concat(tools).find(v=>v[0]===id)}
function validBookmark(kind,target) {
    if (!target || /[\r\n\0]/.test(target))return false
    if (kind==="site")return /^https?:\/\/[^\s/?#]+(?:[/?#][^\s]*)?$/i.test(target)
    if (kind==="action")return !!registered(target)
    if (kind==="app")return /^[A-Za-z0-9._-]+$/.test(target)
    return (kind==="path" || kind==="file") && target.startsWith("/")
}
