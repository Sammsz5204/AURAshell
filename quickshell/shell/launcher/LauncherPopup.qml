pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import M3Shapes
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelFrame {
    id: panel
    panelWidth: 482
    panelHeight: 506
    WlrLayershell.namespace: "qs-launcher"
    property string launchError: ""
 function launch(app) {
        if(app?.action){
            panel.requestedVisible=false
            switch(app.action){
            case "files":Files.open();break
            case "music":Music.open();break
            case "copy":Utilities.copyText(app.value);break
            case "file":Qt.openUrlExternally(Appearance.url(app.value));break
            case "region":case "desktop":case "window":Utilities.capture(app.action,"");break
            case "record":Utilities.settings(10,"Gravação");break
            case "timers":Utilities.settings(10,"Relógios");break
            case "settings":Utilities.settings(0);break
            case "studio":Utilities.settings(9);break
            case "clipboard":Utilities.open("clipboard");break
            case "color":Utilities.pickColor();break
            }
            return
        }
    if (!app || launchProcess.running)
        return;

    launchError = "";
    console.log("Launching:", app.id);
    launchProcess.command = ["gtk-launch", "--", app.id];
    launchProcess.running = true;
}

Process {
    id: launchProcess

    stderr: StdioCollector {
        onStreamFinished: console.log("Launcher stderr:", text)
    }

    onExited: code => {
        console.log("Launcher exit code:", code);
        if (code === 0)
            panel.requestedVisible = false;
        else
            panel.launchError = "Não foi possível abrir o aplicativo.";
    }
}

    onRequestedVisibleChanged: if (requestedVisible)
        launchError = ""
    content: FocusScope {
        id: page
        focus: true
        Component.onCompleted: Qt.callLater(() => query.forceActiveFocus())
        property string category: ""
        property var contextApp: null
        readonly property var favorites: DesktopPrefs.values.launcher.favorites
        readonly property var categories: [["","Todos"],["favorite","Favoritos"],["Network","Internet"],["AudioVideo","Multimídia"],["Development","Desenvolvimento"],["Office","Escritório"],["Game","Jogos"],["Utility","Utilitários"],["System","Sistema"],["Graphics","Gráficos"]]
        readonly property bool fileMode:Utilities.prefs.fileSearch && /^(file|arquivo) /i.test(query.text)
        readonly property string needle:fileMode?query.text.replace(/^(file|arquivo) /i,"").trim():""
        property var paths:[]
        onNeedleChanged:searchLater.restart()
        onFileModeChanged:searchLater.restart()
        Timer {id:searchLater;interval:150;onTriggered:{
            if(!page.fileMode){page.paths=[];return}
            if(files.running){restart();return}
            files.command=["python3","-B",Utilities.path("files"),page.needle];files.running=true
        }}
        Process {id:files;stdout:StdioCollector{onStreamFinished:{try{const r=JSON.parse(text);if(page.fileMode && page.needle===r.query)page.paths=r.files}catch(e){page.paths=[]}}}}
        readonly property var results: {
            if(fileMode)return paths.filter(f=>f.split("/").pop().toLowerCase().includes(needle.toLowerCase())).map(f=>LauncherTools.item("file",f.split("/").pop(),f,"text-x-generic",f))
            const hits=LauncherTools.providers(query.text).concat(AppCatalog.search(query.text))
            if (!category) return hits
            return hits.filter(a=>category==="favorite" ? favorites.includes(a.entry.id) : a.entry.categories.includes(category))
        }
        function menuFor(app) {
            if (!app || (app.action && app.action!=="file")) return
            contextApp=app
            actions.open()
        }
        Menu {
            id: actions
            x: Math.min(list.x+24,page.width-width); y: Math.max(0,Math.min(page.height-height,list.mapToItem(page,0,0).y+Math.max(0,list.currentItem?.y-list.contentY || 0)))
            width:Math.min(228,page.width)
            background: Rectangle {color:Theme.high;radius:Theme.smallCorner}
            MenuItem { text:"Abrir";onTriggered:panel.launch(page.contextApp);palette.text:Theme.textColor;palette.windowText:Theme.textColor }
            MenuItem {
                visible:!page.contextApp?.action;height:visible?implicitHeight:0
                text:page.favorites.includes(page.contextApp?.id)?"Remover dos favoritos":"Adicionar aos favoritos"
                palette.text:Theme.textColor;palette.windowText:Theme.textColor
                onTriggered:{const id=page.contextApp.id;DesktopPrefs.set("launcher","favorites",page.favorites.includes(id)?page.favorites.filter(x=>x!==id):[...page.favorites,id])}
            }
            MenuItem {text:"Abrir pasta";visible:page.contextApp?.action==="file";height:visible?implicitHeight:0;onTriggered:{const f=page.contextApp.value;panel.requestedVisible=false;Files.open(f,true)}}
            MenuItem {text:"Copiar caminho";visible:page.contextApp?.action==="file";height:visible?implicitHeight:0;onTriggered:Utilities.copyText(page.contextApp.value)}
            onClosed:query.forceActiveFocus()
        }
        function resetView() {
            list.currentIndex = results.length ? 0 : -1;
            list.positionViewAtBeginning();
        }
        function moveTo(index) {
            if (!results.length)
                return;
            list.currentIndex = Math.max(0, Math.min(results.length - 1, index));
            list.positionViewAtIndex(list.currentIndex, ListView.Contain);
        }
        Binding {
            target: panel
            property: "panelHeight"
            value: Math.ceil(2 * Theme.gutter + heading.implicitHeight + 72 + footer.implicitHeight + 3 * Theme.desktopGap + 54 * Math.min(6, Math.max(1, page.results.length)))
        }
        onResultsChanged: Qt.callLater(resetView)
        Connections {
            target: panel
            function onRequestedVisibleChanged() {
                if (panel.requestedVisible) {
                    page.category="";query.clear();
                    page.resetView();
                    query.forceActiveFocus();
                }
            }
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.gutter
            spacing: Theme.desktopGap
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                radius: height/2
                color: Theme.surface
                border.width:query.activeFocus ? 2 : 1
                border.color:query.activeFocus ? Theme.primary : Theme.outlineVariant
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 12
                    spacing: 10
                    Item {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        MaterialShape {
                            anchors.fill: parent
                            color: Theme.primaryContainer
                            shape: query.text.length ? MaterialShape.Cookie6Sided : MaterialShape.Pill
                            animationDuration: Motion.effectsDefault
                        }
                        Text {
                            anchors.centerIn: parent
                            text: "󰍉"
                            color: Theme.primaryText
                            font.family: Theme.mono
                            font.pixelSize: 20
                        }
                    }
                    AuraSearchField {
                        id: query
                        Layout.fillWidth: true
                        padding: 0
                        focus: true
                        placeholderText: "Buscar aplicativos"
                        color:Theme.textColor;placeholderTextColor:Theme.variant
                        font.weight: Font.Medium
                        font.pixelSize: 22
                        Keys.onPressed: event => {
                            const step = Math.max(1, Math.floor(list.height / 54));
                            switch (event.key) {
                            case Qt.Key_Menu:
                                page.menuFor(page.results[list.currentIndex]?.entry)
                                break
                            case Qt.Key_F10:
                                if (!(event.modifiers & Qt.ShiftModifier)) return
                                page.menuFor(page.results[list.currentIndex]?.entry)
                                break
                            case Qt.Key_Up:
                                page.moveTo(list.currentIndex - 1);
                                break;
                            case Qt.Key_Down:
                                page.moveTo(list.currentIndex + 1);
                                break;
                            case Qt.Key_PageUp:
                                page.moveTo(list.currentIndex - step);
                                break;
                            case Qt.Key_PageDown:
                                page.moveTo(list.currentIndex + step);
                                break;
                            case Qt.Key_Home:
                                if (text && !(event.modifiers & Qt.ControlModifier))
                                    return;
                                page.moveTo(0);
                                break;
                            case Qt.Key_End:
                                if (text && !(event.modifiers & Qt.ControlModifier))
                                    return;
                                page.moveTo(list.count - 1);
                                break;
                            case Qt.Key_Return:
                            case Qt.Key_Enter:
                                panel.launch(page.results[list.currentIndex]?.entry);
                                break;
                            case Qt.Key_Escape:
                                panel.requestedVisible = false;
                                break;
                            default:
                                return;
                            }
                            event.accepted = true;
                        }
                    }
                    IconButton {
                        glyph:"󰞅";ink:Theme.variant;hoverTone:Theme.high
                        hint:"Escolher emoji"
                        onClicked:{panel.requestedVisible=false;Qt.callLater(EmojiPickerState.open)}
                    }
                    IconButton {
                        visible: query.text.length > 0
                        ink: Theme.variant
                        hoverTone: Theme.high
                        glyph: "󰅖"
                        hint: "Limpar busca"
                        onClicked: {
                            query.clear();
                            query.forceActiveFocus();
                        }
                    }
                }
            }
            RowLayout {
                id: heading
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Text {
                    Layout.fillWidth: true
                    text: query.text.length ? "Resultados" : "Aplicativos"
                    color: Theme.textColor
                    font.family: Theme.sans
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                TypeSelector {
                    Layout.preferredWidth: Math.min(144,page.width*.34)
                    Accessible.name:"Categoria"
                    model:page.categories.map(c=>c[1]);currentIndex:page.categories.findIndex(c=>c[0]===page.category)
                    onActivated:i=>{page.category=page.categories[i][0];query.forceActiveFocus()}
                }
                Text {
                    text: page.results.length + (page.results.length === 1 ? " disponível" : " disponíveis")
                    color: Theme.secondary
                    font.family: Theme.mono
                    font.pixelSize: 12
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ListView {
                    id: list
                    anchors.fill: parent
                    model: page.results
                    spacing: 0
                    clip: true
                    snapMode: ListView.SnapToItem
                    onMovementEnded: {
                        const first = indexAt(1, contentY + 2);
                        const selected = itemAtIndex(currentIndex);
                        if (first >= 0 && (!selected || selected.y < contentY - 1 || selected.y + selected.height > contentY + height + 1))
                            currentIndex = first;
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    highlightFollowsCurrentItem: true
                    highlightMoveDuration: Motion.selectionMs
                    highlightMoveVelocity: -1
                    highlightResizeDuration: 0
                    highlight: Rectangle {
                        width: list.width - 6
                        height: 54
                        radius: Theme.desktopCorner
                        color: Theme.primaryContainer
                    }
                    ScrollBar.vertical: ScrollBar {
                        width: 4
                        policy: ScrollBar.AsNeeded
                    }
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property var app: modelData.entry
                        readonly property bool selected: ListView.isCurrentItem
                        width: list.width - 6
                        height: 54
                        radius: Theme.smallCorner
                        color: hit.pressed ? Theme.high : hit.containsMouse && !selected ? Theme.surface : "transparent"
                        Accessible.role: Accessible.ListItem
                        Accessible.name: app?.name || ""
                        Accessible.selected: selected
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12
                            ApplicationIcon {
                                entry: row.app
                                size: 32
                                Layout.preferredWidth: size
                                Layout.preferredHeight: size
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.maximumHeight: parent.height
                                spacing: 0
                                GlyphLabel {
                                    scope: "launcher"; role: "title"
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: row.app?.name ?? ""
                                    color: Theme.textColor
                                    font.family: Theme.sans
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 16
                                }
                                GlyphLabel {
                                    scope: "launcher"; role: "body"
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: row.app?.comment || row.app?.genericName || ""
                                    visible: text.length > 0
                                    color: row.selected ? Theme.primaryText : Theme.variant
                                    font.family: Theme.sans
                                    font.pixelSize: Theme.caption
                                }
                            }
                            Rectangle {
                                visible: row.selected
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 23
                                radius: 7
                                color: Theme.primary
                                Text {
                                    anchors.centerIn: parent
                                    text: page.favorites.includes(row.app?.id) ? "★" : "↵"
                                    color: Theme.primaryInk
                                    font.pixelSize: 16
                                }
                            }
                        }
                        MouseArea {
                            id: hit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if(mouse.button===Qt.RightButton){list.currentIndex=row.index;page.menuFor(row.app);return}
                                list.currentIndex = row.index;
                                panel.launch(row.app);
                            }
                        }
                    }
                    populate: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: 0.4
                            to: 1
                            duration: Motion.effectsFast
                        }
                    }
                }
                RowLayout {
                    anchors.centerIn:parent;visible:list.count===0;spacing:10
                    Text {text:page.category==="favorite"?"☆":"⌕";font.pixelSize:26;color:Theme.secondary}
                    RoleLabel {scope:"launcher";role:"body";text:page.category==="favorite" && !query.text ? "Nenhum favorito · use o menu do aplicativo" : "Nenhum aplicativo encontrado"}
                }
            }
            RowLayout {
                id: footer
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Text {
                    text: panel.launchError || "↑ ↓   Selecionar     ↵   Abrir"
                    color: panel.launchError ? Theme.error : Theme.variant
                    font.family: Theme.sans
                    font.pixelSize: Theme.caption
                }
                Item {
                    Layout.fillWidth: true
                }
                Text {
                    text: "Esc   Fechar"
                    color: Theme.variant
                    font.family: Theme.sans
                    font.pixelSize: Theme.caption
                }
            }
        }
    }
}
