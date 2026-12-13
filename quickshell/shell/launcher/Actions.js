.pragma library

// IDs are persisted by bookmarks. Targets are typed data, never command strings.
const settings = [
    ["gestures","Gesture Studio","gestos gestural bordas zones edge pull",16],
    ["gaming","Perfis de jogos","gaming profiles game mode jogos hud",14],
    ["barstudio","Bar Studio","bar layout barras ilhas",13,"","Bar Studio",0],
    ["frame","Moldura da tela","screen frame bordas",13,"","Moldura",1],
    ["fluid","Movimento de superfícies","motion studio popups",13,"","Movimento",3],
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
    ["monitor","Aura Monitor · Painel","monitor layout dashboard monitor studio", "studio"],
    ["graphs","Gráficos da CPU","cpu graph gráfico desempenho", "cpu"],
    ["monitorPrefs","Ajustes do Monitor","monitor settings alerta intervalo", "settings"],
    ["about","Sobre a AURAshell","versão changelog release",2]
]
const commands = [
    ["games","Aura Game Hub","Abrir biblioteca de jogos","󰊗","open game hub games jogos"],
    ["gaming","Modo de jogo","Alternar atividade da Aura","󰺵","toggle gaming mode game mode"],
    ["files","Aura Files","Explorar arquivos e pastas","󰉋","open files folder downloads"],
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
commands.push(
    ["barstudio","Bar Studio","Editar barras e ilhas","󰍹","open bar studio"],
    ["compose","Alternar composição","Próxima disposição","󰕰","switch composition"],
    ["frame","Alternar moldura","Bordas da tela","󰍹","toggle frame"],
    ["monitor","Aura Monitor","Abrir visão geral","󰻠","open monitor system"],
    ["tasks","Processos do Monitor","Inspecionar processos","󰓅","monitor processes tarefas"],
    ["sensors","Sensores do Monitor","Temperatura e energia","󰔏","monitor sensors temperature"]
)
const tools = [
    ["timers","Temporizadores","Gerenciar relógios e alarmes","󰔛","timer clock pomodoro"],
    ["watch","Cronômetro","Iniciar ou pausar o cronômetro","󱎫","stopwatch"],
    ["region","Capturar região","Selecionar área da tela","󰹑","screenshot print"],
    ["desktop","Capturar desktop","Todos os monitores","󰍹","screenshot print"],
    ["window","Capturar janela","Janela em foco","󰖯","screenshot print"],
    ["record","Gravar tela","Abrir opções de gravação","󰑋","screen recording"],
    ["color","Selecionar cor","Copiar uma cor da tela","󰈋","color picker"],
    ...["wall","controls","notifications"].map(id=>commands.find(c=>c[0]===id))
]
function registered(id) {return commands.concat(tools).find(v=>v[0]===id)}
function validBookmark(kind,target) {
    if (!target || /[\r\n\0]/.test(target))return false
    if (kind==="site")return /^https?:\/\/[^\s/?#]+(?:[/?#][^\s]*)?$/i.test(target)
    if (kind==="action")return !!registered(target)
    if (kind==="app")return /^[A-Za-z0-9._-]+$/.test(target)
    return (kind==="path" || kind==="file") && target.startsWith("/")
}
