pragma ComponentBehavior: Bound
import qs.apps.files
import qs.core
import qs.design
import qs.tools
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import M3Shapes

import "../../core/Drafts.js" as Drafts

FocusScope {
        id: page
        required property var panel
        focus: true
        property int tab: panel.desktopPage
        property string draftKey: ""
        property bool resumed: false
        Connections {target: page.panel; function onGoTo(index) {page.tab=index}}
        property var walls: []
        property string currentWall: ""
        property string wall: ""
        property var colors: []
        property string seed: ""
        property int contrast: 0
        property int duration: 260
        property int clockStyle: 0
        property int clockSize: 1
        property string message: ""
        property var about: ({})
        property var revisions: ({})
        property double libraryReadAt: 0
        readonly property string paletteKey: wall + ":" + (revisions[wall] || "")
        property string extracted: ""
        property bool chooseFirst: false
        property color previewSeed: seed || Colors.accent
        readonly property bool narrow: pageBody.width < 640
        readonly property bool dirty: wall !== currentWall || seed !== (Appearance.data.base === Appearance.base ? Appearance.data.seed || "" : "") || contrast !== Appearance.contrast || duration !== Appearance.duration || clockStyle !== Appearance.clockStyle || clockSize !== Appearance.clockSize
        function reset() {
            seed = Appearance.data.base === Appearance.base ? Appearance.data.seed || "" : "";
            contrast = Appearance.contrast;
            duration = Appearance.duration;
            clockStyle = Appearance.clockStyle;
            clockSize = Appearance.clockSize;
            message = "";
            chooseFirst = false;
            if (Date.now() - libraryReadAt < 1500) {
                wall = currentWall;
                extract();
            } else {
                library.running = true;
            }
        }
        function selectWall(path) {
            if (wall === path)
                return;
            wall = path;
            message = "";
            chooseFirst = true;
            extract();
        }
        function useColors(next) {
            if (colors !== next)
                colors = next;
            if (chooseFirst && colors.length)
                seed = colors[0];
            chooseFirst = false;
        }
        onTabChanged: {
            if (panel && panel.inSettings && panel.desktopPage !== tab) panel.changePage(tab)
            if (tab === 0 && wall) extract()
        }
        function extract() {
            if (tab !== 0) return;
            if (Appearance.palettes.has(paletteKey)) {
                useColors(Appearance.palettes.get(paletteKey));
                return;
            }
            colors = [];
            if (!wall || palette.running)
                return;
            extracted = paletteKey;
            palette.command = ["python3", Quickshell.shellPath("appearance.py"), "palette", wall];
            palette.running = true;
        }
        function apply() {
            Appearance.save({
                wall,
                changeWall: wall !== currentWall,
                seed,
                base: Appearance.base,
                contrast,
                duration,
                clockStyle,
                clockSize
            }, panel.screen.name, currentWall);
        }
        Component.onCompleted: {
            draftKey = "appearance:" + panel.screen.name
            const old = Drafts.take(draftKey)
            if (old) {
                resumed = true
                for (const k of Object.keys(old)) page[k] = old[k]
                library.running = true
            } else reset()
            forceActiveFocus()
        }
        Component.onDestruction: if (draftKey && dirty)
            Drafts.keep(draftKey,{wall,seed,contrast,duration,clockStyle,clockSize,chooseFirst,currentWall})
        Connections {
            target: Appearance
            function onFinished(monitor, success, message) {
                if (monitor !== panel.screen.name)
                    return;
                if (success)
                    page.currentWall = Appearance.data.walls?.[monitor] || page.currentWall;
                page.message = message;
            }
        }
        Process {
            id: library
            command: ["python3", Quickshell.shellPath("appearance.py"), "library", panel.screen?.name || ""]
            stdout: StdioCollector {
                onStreamFinished: {
                    const data = JSON.parse(text || "{}");
                    page.libraryReadAt = Date.now();
                    page.revisions = data.revisions || {};
                    const items = data.items || [];
                    if (JSON.stringify(items) !== JSON.stringify(page.walls))
                        page.walls = items;
                    page.currentWall = data.current || "";
                    if (!page.resumed) page.wall = page.currentWall;
                    page.resumed = false
                    page.extract();
                }
            }
        }
        Process {
            id: palette
            stdout: StdioCollector {
                onStreamFinished: {
                    const data = JSON.parse(text || "{}");
                    if (data.colors)
                        Appearance.remember(page.extracted, data.colors);
                    if (page.extracted === page.paletteKey) {
                        page.useColors(data.colors || []);
                        if (data.error)
                            page.message = "Não foi possível extrair as cores da imagem.";
                    }
                }
            }
            onExited: if (page.extracted !== page.paletteKey)
                Qt.callLater(page.extract)
        }
        Process {
            running: page.tab === 2 && !page.about.version
            command: ["python3", Quickshell.shellPath("appearance.py"), "about"]
            stdout: StdioCollector {
                onStreamFinished: page.about = JSON.parse(text || "{}")
            }
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                IconButton {
                    glyph: "󰁍"
                    hint: "Voltar aos controles"
                    visible: page.panel.profile.popups.center.style !== "off"
                    onClicked: page.panel.navigate(false)
                }
                ChoiceButton {
                    visible: !!DesktopPrefs.saveError
                    text: "Tentar novamente"
                    onClicked: DesktopPrefs.save()
                }
                GlyphLabel {
                    scope: "settings"
                    Layout.fillWidth: true
                    text: "AURA Settings"
                    font.family: Theme.sans
                    font.pixelSize: 26
                    font.weight: Font.DemiBold
                    color: Theme.textColor
                }
                Text {
                    visible: !!text
                    text: DesktopPrefs.saveError || page.message
                    Layout.maximumWidth: 220
                    elide: Text.ElideRight
                    color: Theme.variant
                    font.family: Theme.sans
                    font.pixelSize: 12
                }
                ChoiceButton {
                    visible:page.tab===0 && !page.narrow
                    text:"Restaurar padrão"
                    onClicked:{page.seed="";page.contrast=0;page.duration=260;page.clockStyle=0;page.clockSize=1}
                }
                ChoiceButton {
                    visible: page.tab === 0
                    enabled: !Appearance.saving && page.dirty && !palette.running && !library.running
                    text: Appearance.saving ? "Aplicando…" : "Aplicar"
                    chosen: enabled
                    opacity: enabled ? 1 : .62
                    onClicked: page.apply()
                }
                IconButton {
                    glyph: "󰅖"
                    hint: "Fechar"
                    onClicked: panel.requestedVisible = false
                }
            }
            RowLayout {
                Layout.fillWidth:true;Layout.fillHeight:true;spacing:16
                ColumnLayout {
                    opacity: page.panel.revealContent
                    transform: Translate { x: -18*(1-page.panel.blend) }
                    visible:page.width>=900 && page.height>=680
                    Layout.preferredWidth:148;Layout.minimumWidth:148;Layout.maximumWidth:148;Layout.alignment:Qt.AlignTop
                    spacing:3
                    Repeater {
                        model:["Papel e cor","Tipografia","Componentes","Movimento","Áudio","Mídia","Notificações","Widgets","Lockscreen","Utilitários","Arquivos","Busca","Composição","Jogos","Inicialização","Gestos","Sobre"]
                        AbstractButton {
                            id:nav
                            required property int index
                            required property string modelData
                            readonly property bool chosen:page.tab===sections.pages[index]
                            Layout.fillWidth:true;implicitHeight:33
                            Accessible.name:modelData;Accessible.selected:chosen
                            background:SegmentFace {outer:18;first:nav.index===0;last:nav.index===sections.pages.length-1;vertical:true;selected:nav.chosen;pressed:nav.down;color:Theme.stateLayer(nav.chosen?Theme.secondaryContainer:Theme.surface,Theme.textColor,nav.hovered,nav.down);border.width:nav.visualFocus?2:0;border.color:Theme.primary}
                            contentItem:RowLayout {
                                spacing:9
                                Text {Layout.leftMargin:12;font.family:Theme.mono;font.pixelSize:17;color:nav.chosen?Theme.secondaryText:Theme.variant;text:["󰸉","󰬴","󰆧","󰄭","󰕾","󰝚","󰂚","󰕰","󰌾","󰒓","󰉋","󰍉","󰍹","󰊗","󰐥","󰆽","󰋽"][nav.index]}
                                Text {Layout.fillWidth:true;text:nav.modelData;color:nav.chosen?Theme.secondaryText:Theme.textColor;font.family:Theme.sans;font.pixelSize:13;font.weight:nav.chosen?600:450;elide:Text.ElideRight}
                            }
                            onClicked:page.tab=sections.pages[index]
                        }
                    }
                }
                ColumnLayout {
                    id:pageBody
                    Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.fillWidth:true;Layout.fillHeight:true;spacing:10
            TypeSelector {
                id: sections
                visible:page.width<900 || page.height<680
                Accessible.name: "Seção de ajustes"
                Layout.fillWidth: true
                model: ["Papel e cor","Tipografia","Componentes","Movimento","Visualização de áudio","Mídia","Notificações","Widgets","Lockscreen Studio","Utilitários","Arquivos","Busca","Composição","Jogos","Inicialização","Gestos","Sobre"]
                readonly property var pages: [0,3,4,5,6,8,7,9,1,10,11,12,13,14,15,16,2]
                currentIndex: pages.indexOf(page.tab)
                onActivated: i=>page.tab=pages[i]
            }
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: page.tab === 16
                visible: active
                source: active ? "GestureStudio.qml" : ""
            }
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: page.tab === 15
                visible: active
                source: active ? "StartupSettings.qml" : ""
                onLoaded: item.watching = Qt.binding(() => page.panel.inSettings && page.panel.requestedVisible)
            }
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active:page.tab===14;visible:active;source:active?"../../apps/games/GameSettings.qml":""
            }
            Loader {
                Layout.fillWidth:true;Layout.fillHeight:true
                active:page.tab===13;visible:active;source:active?"CompositionStudio.qml":""
            }
            Loader {
                Layout.fillWidth:true;Layout.fillHeight:true
                active:page.tab===12;visible:active;source:active?"../launcher/LauncherSettings.qml":""
            }
            Loader {
                Layout.fillWidth:true;Layout.fillHeight:true
                active:page.tab===11;visible:active;source:active?"../../apps/files/FileSettings.qml":""
            }
            Loader {
                Layout.fillWidth:true;Layout.fillHeight:true
                active:page.tab===10;visible:active;source:active?"../../tools/UtilitySettings.qml":""
            }
            Loader {
                Layout.fillWidth:true;Layout.fillHeight:true
                active: page.tab>=4 && page.tab<=8
                visible: active
                sourceComponent: Component { DesktopSettings { section: ["components","motion","audio","notices","media"][page.tab-4] || "components"; watching:panel.inSettings && panel.requestedVisible } }
            }
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: page.tab === 3
                visible: active
                asynchronous: true
                source: active ? "TypeStudio.qml" : ""
            }
            Loader {
                Layout.fillWidth:true
                Layout.fillHeight:true
                visible:active
                active:page.tab===9
                asynchronous:true
                sourceComponent:Component {
                    LockStudio {desktop:true;onEditDesktop:panel.requestedVisible=false;walls:page.walls;currentWall:page.currentWall;onCancel:page.tab=0}
                }
            }
            Loader {
                id: studio
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: page.tab === 1
                visible: active
                asynchronous: true
                Component.onCompleted: setSource("LockStudio.qml", {
                    walls: Qt.binding(() => page.walls),
                    currentWall: Qt.binding(() => page.currentWall)
                })
                Connections {
                    target: studio.item
                    function onCancel() { page.tab = 0 }
                }
            }
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: page.tab === 0 || page.tab === 2
                visible: active
                sourceComponent: Flickable {
                    id: scroll
                    contentWidth: width
                    contentHeight: details.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        enabled: scroll.contentHeight > scroll.height
                        interactive: enabled
                    }
                    GridLayout {
                        id: details
                        enabled: true
                        width: scroll.width - (scroll.contentHeight > scroll.height ? 10 : 0)
                        columns: page.narrow ? 1 : 2
                        rowSpacing: 12
                        columnSpacing: 16
                        ColumnLayout {
                            Layout.preferredWidth: page.narrow ? details.width : (details.width - details.columnSpacing) * .46
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            visible: page.tab !== 2
                            spacing: 9
                            AppearancePreview {
                                Layout.fillWidth: true
                                Layout.preferredHeight: page.narrow ? 170 : 292
                                wall: page.wall
                                seed: page.previewSeed
                                contrast: page.contrast
                                lockView: false
                                clockStyle: page.clockStyle
                                clockSize: page.clockSize
                            }
                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: "Área de trabalho  ·  " + (panel.screen?.name || "")
                                color: Theme.variant
                                font.family: Theme.sans
                                font.pixelSize: 12
                            }
                        }
                        ColumnLayout {
                            visible: page.tab === 0
                            Layout.fillWidth: true
                            Layout.preferredWidth: page.narrow ? details.width : (details.width - details.columnSpacing) * .54
                            Layout.alignment: Qt.AlignTop
                            spacing: 8
                            Text {
                                text: "Papel de parede"
                                font.family: Theme.sans
                                font.weight: Font.DemiBold
                                font.pixelSize: 18
                                color: Theme.textColor
                            }
                            ListView {
                                id: images
                                Layout.fillWidth: true
                                Layout.preferredHeight: 77
                                clip: true
                                spacing: 5
                                orientation: ListView.Horizontal
                                model: page.walls
                                boundsBehavior: Flickable.StopAtBounds
                                delegate: AbstractButton {
                                    id: thumb
                                    padding: 0
                                    required property string modelData
                                    required property int index
                                    width: 91
                                    height: 72
                                    hoverEnabled: true
                                    Accessible.name: modelData.split("/").pop()
                                    Accessible.selected: modelData === page.wall
                                    background: SegmentFace {
                                        first: thumb.index === 0
                                        last: thumb.index === images.count - 1
                                        selected: thumb.Accessible.selected
                                        outer: 12
                                        color: thumb.Accessible.selected ? Theme.primary : Theme.surface
                                    }
                                    contentItem: Item {
                                        Image {
                                            anchors.fill: parent
                                            anchors.margins: 5
                                            source: Appearance.url(thumb.modelData)
                                            asynchronous: true
                                            sourceSize: Qt.size(120, 84)
                                            fillMode: Image.PreserveAspectCrop
                                        }
                                        Rectangle {
                                            visible: thumb.Accessible.selected
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.margins: 5
                                            width: 19
                                            height: 19
                                            radius: 10
                                            color: Theme.primary
                                            Text {
                                                anchors.centerIn: parent
                                                text: "✓"
                                                color: Theme.primaryInk
                                                font.bold: true
                                                font.pixelSize: 13
                                            }
                                        }
                                    }
                                    onClicked: page.selectWall(modelData)
                                }
                                Text {
                                    visible: !images.count && !library.running
                                    anchors.centerIn: parent
                                    text: "Nenhuma imagem em ~/Pictures/Wallpapers"
                                    font.pixelSize: 12
                                    color: Theme.variant
                                }
                            }
                            Text {
                                text: "Paleta"
                                font.family: Theme.sans
                                font.weight: Font.DemiBold
                                font.pixelSize: 17
                                color: Theme.textColor
                            }
                            RowLayout {
                                spacing: 5
                                ChoiceButton {
                                    text: "Sistema"
                                    chosen: !page.seed
                                    implicitHeight: 38
                                    onClicked: page.seed = ""
                                }
                                Repeater {
                                    model: page.colors
                                    AbstractButton {
                                        id: swatch
                                        required property string modelData
                                        required property int index
                                        implicitWidth: 58
                                        implicitHeight: 38
                                        readonly property color sample: modelData
                                        Accessible.name: "Paleta " + (index + 1)
                                        Accessible.selected: page.seed === modelData
                                        background: MaterialShape {
                                            color: swatch.modelData
                                            shape: swatch.Accessible.selected ? MaterialShape.Cookie6Sided : MaterialShape.Pill
                                            animationDuration: Motion.effectsDefault
                                        }
                                        contentItem: Row {
                                            spacing: -3
                                            leftPadding: 11
                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 20
                                                height: 20
                                                radius: 10
                                                color: Qt.hsla(swatch.sample.hslHue, .55, .2, 1)
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: swatch.Accessible.selected ? "✓" : ""
                                                    color: "white"
                                                    font.bold: true
                                                    font.pixelSize: 12
                                                }
                                            }
                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 15
                                                height: 15
                                                radius: 8
                                                color: Qt.hsla((swatch.sample.hslHue + .29) % 1, .46, .78, 1)
                                            }
                                        }
                                        onClicked: page.seed = modelData
                                    }
                                }
                            }
                            RowLayout {
                                Text {
                                    Layout.fillWidth: true
                                    text: "Contraste"
                                    font.family: Theme.sans
                                    font.pixelSize: 14
                                    color: Theme.textColor
                                }
                                Text {
                                    text: ["Padrão", "Médio", "Alto"][page.contrast]
                                    color: Theme.secondary
                                    font.family: Theme.sans
                                    font.pixelSize: 12
                                }
                            }
                            AuraSlider {
                                Layout.fillWidth: true
                                style: AuraSlider.Discrete
                                name: "Contraste"
                                from: 0
                                to: 2
                                step: 1
                                value: page.contrast
                                onAdjusted: next => page.contrast = next
                            }
                            RowLayout {
                                Text {
                                    Layout.fillWidth: true
                                    text: "Transição do papel"
                                    font.family: Theme.sans
                                    font.pixelSize: 14
                                    color: Theme.textColor
                                }
                                Text {
                                    text: page.duration + " ms"
                                    color: Theme.secondary
                                    font.family: Theme.mono
                                    font.pixelSize: 12
                                }
                            }
                            AuraSlider {
                                Layout.fillWidth: true
                                style: AuraSlider.Thin
                                name: "Duração da transição"
                                from: 0
                                to: 600
                                step: 20
                                value: page.duration
                                onAdjusted: next => page.duration = Math.round(next / 20) * 20
                            }
                        }
                        ColumnLayout {
                            visible: page.tab === 2
                            Layout.columnSpan: details.columns
                            Layout.fillWidth: true
                            spacing: 9
                            Text {
                                text: "AURA  " + (page.about.version || "…")
                                font.family: Theme.sans
                                font.weight: Font.Bold
                                font.pixelSize: 29
                                color: Theme.primary
                            }
                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: [page.about.desktop, page.about.quickshell, page.about.revision ? "Git " + page.about.revision : ""].filter(Boolean).join("   ·   ")
                                font.family: Theme.mono
                                font.pixelSize: 13
                                color: Theme.variant
                            }
                            ChoiceButton {
                                text: "Editar configuração do Hyprland"
                                onClicked: {
                                    panel.requestedVisible = false;
                                    Quickshell.execDetached(SystemPanelModules.byId("settings").cmd);
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                textFormat: Text.MarkdownText
                                wrapMode: Text.Wrap
                                text: page.about.changelog || page.about.error || ""
                                font.family: Theme.sans
                                font.pixelSize: 14
                                color: Theme.textColor
                                linkColor: Theme.primary
                            }
                        }
                    }
                }
            }
                }
            }
        }
    }
