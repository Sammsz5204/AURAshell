pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.core
import qs.design
import "../../core/Drafts.js" as Drafts
import "../../core/Geometry.js" as G

ColumnLayout {
    id: editor
    spacing: 10
    readonly property var cat: Composition.catalog
    readonly property var edges: ["Topo", "Direita", "Base", "Esquerda"]
    readonly property var monitors: [""].concat(Quickshell.screens.map(s => s.name))
    readonly property var panels: ["Controles", "Notificações", "Avisos", "Busca", "Mídia", "Volume", "Área de transferência", "Emoji", "Calendário", "Áudio", "Transferência", "Recursos", "Arquivos", "Monitor", "Ajustes", "Game Hub"]
    readonly property var labels: ["Aplicativos", "Suspensão", "Arquivos", "Música", "Reprodução", "Espaços", "Relógio", "Janelas", "Timer", "Bandeja", "Avisos", "Controles", "Ajustes", "Divisor"]
    function label(t) {
        return labels[cat.types.indexOf(t)] || t;
    }
    property int tab: 0
    Component.onCompleted: {
        cacheKey = "composition:" + Composition.focused
        const prev = Drafts.take(cacheKey);
        if (prev) {
            drafts = prev.drafts
            restore(prev.current)
            tab = prev.tab
        }
        if (Composition.studioPage >= 0) tab = Composition.studioPage
        Composition.studioPage = -1
    }
    property int bi: 0
    property int gi: 0
    property int mi: 0
    property int level: 0
    property int edge: 0
    property int popup: 0
    readonly property bool volumePopup: tab === 2 && cat.surfaces[popup] === "volume"
    readonly property bool cornerPlacement: volumePopup && draft.popups.volume.volumeCorner !== "manual"
    property int scope: 0
    property string monitor: Composition.data.outputs[Composition.focused] ? Composition.focused : ""
    property string cacheKey: ""
    property var drafts: ({})
    property bool dirty: false
    property string proposed: draft.name
    property string committing: ""
    function differs() {
        const name = proposed.trim() || draft.name
        const data = Composition.data
        const entry = data.profiles.find(p => p.name === draft.name)
        return name !== draft.name || (monitor ? data.outputs[monitor] : data.active) !== name || !Drafts.equal(entry, draft)
    }
    // Coalesce continuous gestures. No work between edits.
    Timer {
        id: compare
        interval: 48
        onTriggered: editor.dirty = editor.differs()
    }
    onDraftChanged: compare.restart()
    onMonitorChanged: compare.restart()
    onProposedChanged: compare.restart()
    function snapshot() {
        return {draft, monitor, proposed, undo, redo, bi, gi, mi, scope, level, edge, popup}
    }
    function restore(v) {
        draft = v.draft
        monitor = v.monitor
        proposed = v.proposed
        undo = v.undo
        redo = v.redo
        bi = v.bi; gi = v.gi; mi = v.mi; scope = v.scope
        level = v.level; edge = v.edge; popup = v.popup
    }
    function switchTo(p) {
        const copy = Object.assign({}, drafts)
        if (differs()) copy["@" + draft.name] = snapshot()
        const next = copy["@" + p.name]
        delete copy["@" + p.name]
        drafts = copy
        if (next) restore(next)
        else {
            undo = []; redo = []
            reset(p)
        }
    }
    Component.onDestruction: {
        if (cacheKey && (differs() || Object.keys(drafts).length))
            Drafts.keep(cacheKey, {current:snapshot(), drafts, tab})
    }
    Connections {
        target: Composition
        function onDataChanged() { compare.restart() }
        function onStudioPageChanged() {
            if (Composition.studioPage >= 0) {
                editor.tab = Composition.studioPage
                Composition.studioPage = -1
            }
        }
        function onCompleted(success) {
            if (editor.committing) {
                if (success) {
                    editor.draft = Object.assign({}, editor.draft, {name:editor.committing})
                    if (!editor.proposed.trim()) editor.proposed = editor.committing
                }
                editor.committing = ""
                editor.status = ""
            }
            compare.restart()
        }
    }
    property bool snap: true
    property var draft: G.clean(Composition.profile(Composition.focused))
    property var undo: []
    property var redo: []
    property string status: ""
    readonly property var bar: draft.bars[bi] || draft.bars[0]
    readonly property var group: bar.groups[gi]
    readonly property var part: group?.modules[mi]
    readonly property var target: tab === 1 ? draft.frame[edge] : tab === 2 ? draft.popups[cat.surfaces[popup]] : tab === 3 ? [draft, draft.popups[cat.surfaces[popup]], bar, group, part][scope] || draft : [bar, group, part, draft.look][level] || bar
    readonly property var currentMotion: target.motion || draft.motion
    function record() {
        undo = undo.slice(-29).concat([JSON.stringify(draft)]);
        redo = [];
        status = "";
    }
    function select(i, j, l) {
        tab = 0;
        bi = i;
        gi = j;
        mi = 0;
        level = l;
    }
    function reset(v) {
        draft = G.clean(v);
        bi = gi = mi = level = 0;
        scope = 0;
        proposed = draft.name;
    }
    function change(fn, save = true) {
        if (save)
            record();
        const copy = JSON.parse(JSON.stringify(draft));
        try {
            fn(copy);
            draft = G.clean(copy);
        } catch (err) {
            status = String(err);
        }
    }
    function write(key, value, save = true) {
        // Pointer moves touch a single branch. Retain the rest by identity.
        if (!save && tab === 0 && level === 1 && group && ["pos", "length"].includes(key)) {
            const groups = bar.groups.slice(), bars = draft.bars.slice()
            groups[gi] = Object.assign({}, group, {[key]:G.clamp(Math.round(value), 0, key === "pos" ? 100 : 8192)})
            bars[bi] = Object.assign({}, bar, {groups})
            draft = Object.assign({}, draft, {bars})
            return
        }
        const m = tab === 3;
        if (save)
            record();
        const copy = JSON.parse(JSON.stringify(draft));
        const b = copy.bars[bi], g = b?.groups[gi], u = g?.modules[mi], p = copy.popups[cat.surfaces[popup]];
        let obj = tab === 1 ? copy.frame[edge] : tab === 2 ? p : m ? [copy, p, b, g, u][scope] : [b, g, u, copy.look][level];
        if (!obj)
            return;
        if (m && key !== "motion")
            obj = obj.motion || (obj.motion = Object.assign({}, currentMotion));
        if (value === undefined)
            delete obj[key];
        else
            obj[key] = value;
        if (volumePopup) {
            if (key === "style" && ["connected","island"].includes(value)) p.volumeCorner = "manual"
            if (key === "volumeCorner" && value !== "manual" && ["connected","island"].includes(p.style)) p.style = "auto"
        }
        draft = G.clean(copy);
    }
    function add(l, type) {
        change(p => {
            const b = p.bars[bi];
            if (l === 0)
                p.bars.push(G.bar({
                    edge: (bar.edge + 2) % 4,
                    groups: [
                        {
                            modules: ["clock"]
                        }
                    ]
                }));
            if (l === 1)
                b.groups.push(G.group({
                    modules: ["clock"]
                }));
            if (l === 2)
                b.groups[gi].modules.push(G.moduleSpec({
                    type,
                    always: type === "files"
                }));
        });
        if (l === 0)
            select(draft.bars.length - 1, 0, 0);
        if (l === 1)
            select(bi, bar.groups.length - 1, 1);
        if (l === 2 && group) {
            mi = group.modules.length - 1;
            level = 2;
        }
    }
    function edit(op, delta = 0) {
        const l = level, i = [bi, gi, mi][l];
        let next = i;
        change(p => {
            const b = p.bars[bi], g = b.groups[gi], list = [p.bars, b.groups, g?.modules][l];
            if (op === "clone") {
                list.splice(i + 1, 0, list[i]);
                next = i + 1;
            }
            if (op === "delete") {
                list.splice(i, 1);
                next = Math.max(0, i - 1);
            }
            if (op === "swap") {
                next = i + delta;
                list.splice(next, 0, list.splice(i, 1)[0]);
            }
            if (op === "split") {
                list.splice(i + 1, 0, {
                    pos: Math.min(100, g.pos + 15),
                    modules: g.modules.splice(Math.ceil(g.modules.length / 2))
                });
            }
            if (op === "merge") {
                g.modules.push(...list.splice(i + 1, 1)[0].modules);
            }
            if (op === "move") {
                const dest = l === 1 ? p.bars[delta].groups : b.groups[delta].modules;
                dest.push(list.splice(i, 1)[0]);
                next = 0;
            }
        });
        if (l === 0) {
            bi = Math.min(next, draft.bars.length - 1);
            gi = 0;
            mi = 0;
        }
        if (l === 1) {
            gi = Math.min(next, Math.max(0, bar.groups.length - 1));
            mi = 0;
        }
        if (l === 2)
            mi = Math.min(next, Math.max(0, group.modules.length - 1));
        if (!group)
            level = 0;
        else if (!part && l === 2)
            level = 1;
    }
    function apply(rename) {
        const name = proposed.trim().slice(0, 48) || draft.name;
        if (name !== draft.name && Composition.data.profiles.some(p => p.name === name)) {
            status = "Nome em uso";
            return;
        }
        committing = name
        status = ""
        if (!Composition.apply(Object.assign({}, draft, { name }), monitor, rename ? draft.name : ""))
            committing = ""
    }
    FileView {
        id: exchange
        property bool importing: false
        onLoaded: if (importing) {
            importing = false;
            editor.read();
        }
        onLoadFailed: if (importing) {
            importing = false;
            editor.status = "Arquivo ausente · " + path;
        }
        path: Composition.exchangePath
        atomicWrites: true
        printErrors: false
        onSaved: editor.status = "Exportado · " + path
        onSaveFailed: editor.status = "Falha ao exportar"
    }
    function read() {
        try {
            const value = exchange.text();
            if (value.length > 262144)
                throw Error("Arquivo grande demais");
            const v = G.clean(JSON.parse(value));
            record();
            reset(v);
            status = "Importado para revisão";
        } catch (err) {
            status = "Perfil inválido · " + Composition.exchangePath;
        }
    }
    component Caption: Label {
        font.family: Theme.sans
        color: Theme.variant
        font.pixelSize: 13
        elide: Text.ElideRight
    }
    component Pick: TypeSelector {
        Layout.fillWidth: true
        Layout.minimumWidth: 40
        Layout.preferredWidth: 90
    }
    component Field: RowLayout {
        id: f
        required property string title
        required property string key
        required property var choices
        property var names: choices
        property var fallback: choices[0]
        Caption {
            text: f.title
            Layout.preferredWidth: 105
        }
        Pick {
            model: f.names
            currentIndex: f.choices.indexOf((editor.tab === 3 ? editor.currentMotion : editor.target)[f.key] ?? f.fallback)
            onActivated: i => editor.write(f.key, f.choices[i])
        }
        IconButton {
            glyph: "↶"
            hint: "Herdar / padrão"
            onClicked: editor.write(f.key, undefined)
        }
    }
    component NumberField: RowLayout {
        id: n
        required property string title
        required property string key
        property int low: 0
        property int high: 100
        property int fallback: 0
        readonly property int number: (editor.tab === 3 ? editor.currentMotion : editor.target)[key] ?? fallback
        Caption {
            text: n.title
            Layout.preferredWidth: 105
        }
        AuraSlider {
            Layout.fillWidth: true
            Layout.preferredHeight: 33
            style: AuraSlider.Thin
            name: n.title
            value: n.number
            from: n.low
            to: n.high
            step: 1
            onGestureStarted: editor.record()
            onAdjusted: v => editor.write(n.key, Math.round(v), false)
        }
        Caption {
            text: n.number
            Layout.preferredWidth: 37
            color: Theme.textColor
        }
        IconButton {
            glyph: "↶"
            hint: "Herdar / padrão"
            onClicked: editor.write(n.key, undefined)
        }
    }
    component Flag: SettingSwitch {
        id: f
        required property string key
        Layout.fillWidth: true
        checked: !!(editor.tab === 3 ? editor.currentMotion : editor.target)[key]
        onClicked: editor.write(key, checked)
    }
    RowLayout {
        Layout.fillWidth: true
        Repeater {
            model: ["Bar Studio", "Moldura", "Painéis", "Movimento", "Perfis"]
            ChoiceButton {
                required property int index
                required property string modelData
                first: index === 0
                last: index === 4
                chosen: index === editor.tab
                text: modelData
                onClicked: editor.tab = index
                Layout.fillWidth: true
            }
        }
        IconButton {
            glyph: "↶"
            enabled: editor.undo.length > 0
            hint: "Desfazer"
            onClicked: {
                editor.redo = editor.redo.concat([JSON.stringify(editor.draft)]);
                editor.reset(JSON.parse(editor.undo[editor.undo.length - 1]));
                editor.undo = editor.undo.slice(0, -1);
            }
        }
        IconButton {
            glyph: "↷"
            enabled: editor.redo.length > 0
            hint: "Refazer"
            onClicked: {
                editor.undo = editor.undo.concat([JSON.stringify(editor.draft)]);
                editor.reset(JSON.parse(editor.redo[editor.redo.length - 1]));
                editor.redo = editor.redo.slice(0, -1);
            }
        }
    }
    ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        Connections {
            target: editor
            function onTabChanged() {
                scroll.contentItem.contentY = 0;
            }
        }
        GridLayout {
            width: scroll.availableWidth - 12
            columns: width > 720 ? 2 : 1
            columnSpacing: 18
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 450
                Layout.minimumWidth: 300
                Layout.alignment: Qt.AlignTop
                spacing: 10
                RowLayout {
                    Caption {
                        text: "Modelo"
                    }
                    Pick {
                        model: editor.cat.presets
                        currentIndex: editor.cat.presets.indexOf(editor.draft.name)
                        onActivated: i => {
                            editor.record();
                            editor.reset(G.preset(i));
                        }
                    }
                    IconButton {
                        glyph: "󰐃"
                        active: editor.snap
                        hint: "Guias e encaixe"
                        onClicked: editor.snap = !editor.snap
                    }
                }
                CompositionPreview {
                    id: preview
                    editor: editor
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(width * .56)
                }
                Caption {
                    text: "Arraste a ilha para mover ou a alça para redimensionar"
                    Layout.fillWidth: true
                }
                RowLayout {
                    visible: editor.tab === 0 || editor.tab === 3
                    Pick {
                        model: editor.draft.bars.map((b, i) => "Barra " + (i + 1))
                        currentIndex: editor.bi
                        onActivated: i => {
                            editor.bi = i;
                            editor.gi = editor.mi = editor.level = 0;
                        }
                    }
                    Pick {
                        model: editor.bar.groups.map((g, i) => "Ilha " + (i + 1))
                        currentIndex: editor.gi
                        onActivated: i => {
                            editor.gi = i;
                            editor.mi = 0;
                            editor.level = 1;
                        }
                    }
                    IconButton {
                        glyph: "+"
                        hint: "Adicionar barra"
                        onClicked: editor.add(0)
                    }
                    IconButton {
                        glyph: "⊕"
                        hint: "Adicionar ilha"
                        onClicked: editor.add(1)
                    }
                }
                Flow {
                    visible: editor.tab === 0 || editor.tab === 3
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: editor.group?.modules.length || 0
                        ChoiceButton {
                            required property int index
                            text: editor.label(editor.group?.modules[index]?.type)
                            chosen: editor.mi === index && (editor.level === 2 || editor.scope === 4)
                            onClicked: {
                                editor.mi = index;
                                editor.level = 2;
                                editor.scope = 4;
                            }
                        }
                    }
                }
                RowLayout {
                    visible: !!editor.group && editor.tab === 0
                    Pick {
                        id: newType
                        model: editor.labels
                    }
                    ChoiceButton {
                        text: "+ Módulo"
                        onClicked: editor.add(2, editor.cat.types[newType.currentIndex])
                    }
                }
                RowLayout {
                    visible: editor.tab === 2 || editor.tab === 3
                    Caption {
                        text: "Superfície"
                    }
                    Pick {
                        model: editor.panels
                        currentIndex: editor.popup
                        onActivated: i => editor.popup = i
                    }
                }
                Rectangle {
                    visible: editor.tab === 3
                    Layout.fillWidth: true
                    Layout.preferredHeight: 105
                    color: Theme.surface
                    radius: 18
                    Repeater {
                        model: 48
                        Rectangle {
                            required property int index
                            x: 10 + (parent.width - 24) * index / 47
                            y: parent.height - 14 - 75 * G.curve(editor.currentMotion, index / 47)
                            width: 4
                            height: 4
                            radius: 2
                            color: Theme.primary
                        }
                    }
                }
            }
            ColumnLayout {
                Layout.preferredWidth: 390
                Layout.fillWidth: true
                Layout.minimumWidth: 300
                Layout.alignment: Qt.AlignTop
                spacing: 7
                Caption {
                    text: ["Composição", "Bordas da tela", "Apresentação", "Transição", "Biblioteca"][editor.tab]
                    color: Theme.textColor
                    font.pixelSize: 21
                    font.bold: true
                }
                ColumnLayout {
                    visible: editor.tab === 0
                    Pick {
                        model: ["Barra", "Ilha", "Módulo", "Estilo global"]
                        currentIndex: editor.level
                        onActivated: i => editor.level = (i === 1 && !editor.group || i === 2 && !editor.part) ? 0 : i
                    }
                    RowLayout {
                        visible: editor.level !== 3
                        readonly property int i: [editor.bi, editor.gi, editor.mi][editor.level] || 0
                        readonly property int count: [editor.draft.bars.length, editor.bar.groups.length, editor.group?.modules.length][editor.level] || 0
                        IconButton {
                            glyph: "←"
                            hint: "Anterior"
                            enabled: parent.i > 0
                            onClicked: editor.edit("swap", -1)
                        }
                        IconButton {
                            glyph: "→"
                            hint: "Próximo"
                            enabled: parent.i < parent.count - 1
                            onClicked: editor.edit("swap", 1)
                        }
                        ChoiceButton {
                            text: "Duplicar"
                            onClicked: editor.edit("clone")
                        }
                        ChoiceButton {
                            text: "Remover"
                            enabled: editor.level !== 0 || editor.draft.bars.length > 1
                            onClicked: editor.edit("delete")
                        }
                    }
                    RowLayout {
                        visible: editor.level === 1
                        ChoiceButton {
                            text: "Dividir"
                            enabled: (editor.group?.modules.length || 0) > 1
                            onClicked: editor.edit("split")
                        }
                        ChoiceButton {
                            text: "Unir à próxima"
                            enabled: editor.gi + 1 < editor.bar.groups.length
                            onClicked: editor.edit("merge")
                        }
                    }
                    Pick {
                        visible: editor.level === 1 || editor.level === 2
                        model: editor.level === 1 ? editor.draft.bars.map((b, i) => "Mover para barra " + (i + 1)) : editor.bar.groups.map((g, i) => "Mover para ilha " + (i + 1))
                        currentIndex: -1
                        displayText: "Mover para…"
                        onActivated: i => {
                            if (i !== (editor.level === 1 ? editor.bi : editor.gi))
                                editor.edit("move", i);
                            currentIndex = -1;
                        }
                    }
                    Field {
                        visible: editor.level === 0
                        title: "Barra"
                        key: "kind"
                        choices: editor.cat.kinds
                        names: ["Ilhas", "Contínua", "Flutuante", "Integrada"]
                    }
                    Field {
                        visible: editor.level === 0
                        title: "Borda"
                        key: "edge"
                        choices: [0, 1, 2, 3]
                        names: editor.edges
                    }
                    Flag {
                        visible: editor.level === 0
                        key: "reserve"
                        text: "Reservar espaço"
                    }
                    Flag {
                        visible: editor.level === 2
                        key: "expand"
                        text: "Permitir expansão"
                    }
                    Flag {
                        visible: editor.level === 2 && editor.part?.type === "files"
                        key: "always"
                        text: "Sempre exibir Arquivos"
                    }
                    Flag {
                        visible: editor.level === 2
                        key: "compact"
                        text: "Compacto"
                    }
                    NumberField {
                        visible: editor.level === 2 && editor.part?.type === "spaces"
                        key: "count"
                        title: "Espaços"
                        low: 1
                        high: 9
                    }
                    NumberField {
                        visible: editor.level === 0
                        key: "inset"
                        title: "Recuo"
                        high: 160
                    }
                    NumberField {
                        visible: editor.level === 0
                        key: "margin"
                        title: "Margem"
                        high: 160
                    }
                    NumberField {
                        visible: editor.level === 0
                        key: "gap"
                        title: "Entre ilhas"
                        high: 80
                    }
                    NumberField {
                        visible: editor.level < 2
                        key: "pos"
                        title: "Posição %"
                    }
                    NumberField {
                        visible: editor.level < 2
                        key: "offset"
                        title: "Deslocamento"
                        low: -360
                        high: 360
                    }
                    NumberField {
                        visible: editor.level !== 3
                        key: "size"
                        title: "Espessura"
                        low: editor.level === 0 ? 32 : 0
                    }
                    NumberField {
                        visible: editor.level !== 3
                        key: "length"
                        title: "Largura · 0 auto"
                        high: editor.level === 2 ? 340 : 2100
                    }
                    NumberField {
                        visible: editor.level < 2
                        key: "min"
                        title: "Mínimo"
                        high: 800
                    }
                    NumberField {
                        visible: editor.level < 2
                        key: "max"
                        title: "Máximo"
                        high: 2200
                    }
                    NumberField {
                        key: "padding"
                        title: "Preenchimento"
                        high: 32
                        fallback: editor.level === 2 ? 0 : 6
                    }
                    NumberField {
                        visible: editor.level !== 2
                        key: "spacing"
                        title: "Espaçamento"
                        high: 32
                        fallback: 6
                    }
                }
                ColumnLayout {
                    visible: editor.tab === 1
                    Pick {
                        model: editor.edges
                        currentIndex: editor.edge
                        onActivated: i => editor.edge = i
                    }
                    Field {
                        title: "Modo"
                        key: "mode"
                        choices: editor.cat.modes
                        names: ["Desligada", "Decorativa", "Reservada", "Integrada"]
                    }
                    NumberField {
                        title: "Espessura"
                        key: "thickness"
                        low: 1
                        high: 64
                    }
                    Caption {
                        text: "As bordas horizontais definem os cantos internos."
                        Layout.fillWidth: true
                    }
                }
                Field {
                    visible: editor.tab === 0 && editor.level !== 3 || editor.tab === 2
                    title: "Saída"
                    key: "output"
                    choices: editor.monitors
                    names: editor.monitors.map(v => v || (editor.tab === 2 ? "Em foco" : "Todas"))
                }
                Field {
                    visible: editor.tab === 0 && editor.level !== 3 || editor.tab === 1
                    title: "Visibilidade"
                    key: "visibility"
                    choices: editor.cat.policies
                    names: ["Sempre", "Ocultar em tela cheia", "Alça automática", "Atalho"]
                }
                NumberField {
                    visible: editor.tab === 0 && editor.level !== 3 || editor.tab === 1
                    title: "Espaço · 0 todos"
                    key: "workspace"
                    high: 20
                }
                ColumnLayout {
                    visible: editor.tab <= 1
                    Field {
                        title: "Papel da cor"
                        key: "tone"
                        choices: editor.cat.roles
                    }
                    RowLayout {
                        TextField {
                            id: hex
                            Layout.fillWidth: true
                            placeholderText: "#RRGGBB"
                            color: Theme.textColor
                            placeholderTextColor: Theme.variant
                            background: Rectangle {
                                radius: 16
                                color: Theme.surface
                            }
                            text: editor.target?.tone?.startsWith("#") ? editor.target.tone : ""
                        }
                        ChoiceButton {
                            text: "Usar cor"
                            enabled: /^#[a-fA-F0-9]{6}$/.test(hex.text)
                            onClicked: editor.write("tone", hex.text)
                        }
                    }
                    NumberField {
                        title: "Opacidade"
                        key: "alpha"
                        fallback: 100
                    }
                    NumberField {
                        title: "Contorno"
                        key: "line"
                        high: 4
                    }
                    Field {
                        title: "Cor da linha"
                        key: "stroke"
                        choices: editor.cat.roles
                        fallback: "primary"
                    }
                    NumberField {
                        title: "Raio"
                        key: "radius"
                        high: 80
                        fallback: 20
                    }
                    Repeater {
                        model: ["tl", "tr", "bl", "br"]
                        NumberField {
                            required property int index
                            required property string modelData
                            key: modelData
                            title: ["Superior E", "Superior D", "Inferior E", "Inferior D"][index]
                            high: 80
                            visible: editor.tab === 0 || editor.edge === 0 && index < 2 || editor.edge === 2 && index > 1
                            fallback: editor.target.radius ?? 20
                        }
                    }
                }
                ColumnLayout {
                    visible: editor.tab === 2
                    Field {
                        key: "style"
                        title: "Estilo"
                        choices: [12, 13, 14].includes(editor.popup) ? editor.cat.styles.slice(0, -1) : editor.cat.styles
                        names: ["Automático", "Conectado", "Expandir ilha", "Flutuante", "Deslizar", "Popup", "Dissolver", "Instantâneo", "Desativado"].slice(0, choices.length)
                    }
                    Field {
                        visible: editor.volumePopup
                        key: "volumeCorner"
                        title: "Canto"
                        choices: editor.cat.cornersOSD
                        names: ["Superior esquerdo", "Superior direito", "Inferior esquerdo", "Inferior direito", "Manual"]
                    }
                    Field {
                        visible: !editor.cornerPlacement
                        key: "anchor"
                        title: "Origem"
                        choices: editor.cat.types
                        names: editor.labels
                    }
                    Field {
                        visible: !editor.cornerPlacement
                        key: "edge"
                        title: "Borda"
                        choices: [-1, 0, 1, 2, 3]
                        names: ["Original"].concat(editor.edges)
                    }
                    NumberField {
                        visible: !editor.cornerPlacement
                        title: "Posição %"
                        key: "pos"
                        low: -1
                    }
                    NumberField {
                        title: "Distância"
                        key: "gap"
                        high: 240
                    }
                    Caption {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: editor.cornerPlacement ? "O volume flutua no canto escolhido, respeitando a barra e a moldura." : "−1 mantém a posição automática. Sem uma borda contínua ou espaço livre para a ilha, o painel flutua."
                    }
                    ChoiceButton {
                        text: "Restaurar posição"
                        onClicked: editor.change(p => p.popups[editor.cat.surfaces[editor.popup]] = G.popup(editor.cat.surfaces[editor.popup]))
                    }
                }
                ColumnLayout {
                    visible: editor.tab === 3
                    Pick {
                        model: ["Global", "Superfície", "Barra", "Ilha", "Módulo"]
                        currentIndex: editor.scope
                        onActivated: i => editor.scope = i === 3 && !editor.group || i === 4 && !editor.part ? 0 : i
                    }
                    Pick {
                        model: editor.cat.motions
                        currentIndex: editor.cat.motions.indexOf(editor.currentMotion.name)
                        onActivated: i => editor.write("motion", G.timing(i))
                    }
                    Field {
                        visible: editor.scope < 2
                        title: "Navegação"
                        key: "handoff"
                        choices: editor.cat.handoffs
                        names: ["Automática", "Só sobreposição", "Separada"]
                        fallback: editor.draft.motion.handoff || "auto"
                    }
                    Field {
                        title: "Curva"
                        key: "curve"
                        choices: editor.cat.curves
                    }
                    NumberField {
                        title: "Duração · ms"
                        key: "duration"
                        high: 1100
                    }
                    NumberField {
                        title: "Recolher %"
                        key: "collapse"
                        low: 20
                        high: 150
                    }
                    NumberField {
                        title: "Origem %"
                        key: "origin"
                    }
                    NumberField {
                        title: "Conteúdo %"
                        key: "reveal"
                        high: 85
                    }
                    NumberField {
                        title: "Opacidade %"
                        key: "opacity"
                        low: 5
                    }
                    NumberField {
                        title: "Cantos %"
                        key: "corner"
                    }
                    NumberField {
                        visible: editor.currentMotion.curve === "spring"
                        title: "Rigidez"
                        key: "stiffness"
                        low: 40
                        high: 160
                    }
                    NumberField {
                        visible: editor.currentMotion.curve === "spring"
                        title: "Amortecer"
                        key: "damping"
                        low: 20
                    }
                    NumberField {
                        visible: editor.currentMotion.curve === "spring"
                        title: "Exceder %"
                        key: "overshoot"
                        high: 20
                    }
                    Flag {
                        key: "shape"
                        text: "Transformar geometria"
                    }
                    ChoiceButton {
                        text: "Herdar movimento"
                        onClicked: editor.write("motion", undefined)
                    }
                }
                ColumnLayout {
                    visible: editor.tab === 4
                    Pick {
                        model: Composition.data.profiles.map(p => p.name)
                        currentIndex: model.indexOf(editor.draft.name)
                        onActivated: i => {
                            editor.switchTo(Composition.data.profiles[i]);
                        }
                    }
                    Caption {
                        text: "Edite o nome e aplique para salvar uma cópia."
                        Layout.fillWidth: true
                    }
                    RowLayout {
                        ChoiceButton {
                            text: "Renomear"
                            onClicked: editor.apply(true)
                        }
                        ChoiceButton {
                            text: "Remover"
                            enabled: Composition.data.profiles.length > 1 && !editor.dirty && !Composition.pending
                            onClicked: Composition.remove(editor.draft.name)
                        }
                    }
                    Caption {
                        text: "Arquivo local"
                        font.bold: true
                    }
                    TextEdit {
                        Layout.fillWidth: true
                        text: Composition.exchangePath
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.WrapAnywhere
                        color: Theme.variant
                    }
                    RowLayout {
                        ChoiceButton {
                            text: "Importar"
                            onClicked: {
                                exchange.importing = true;
                                exchange.reload();
                            }
                        }
                        ChoiceButton {
                            text: "Exportar"
                            onClicked: exchange.setText(JSON.stringify(editor.draft, null, 2))
                        }
                    }
                    Caption {
                        text: "Perfis por monitor"
                        font.bold: true
                    }
                    Repeater {
                        model: Quickshell.screens
                        RowLayout {
                            required property var modelData
                            Caption {
                                text: parent.modelData.name
                            }
                            Pick {
                                model: ["Global"].concat(Composition.data.profiles.map(p => p.name))
                                currentIndex: Math.max(0, model.indexOf(Composition.data.outputs[parent.modelData.name]))
                                onActivated: i => Composition.mirror(parent.modelData.name, i ? model[i] : "")
                            }
                        }
                    }
                }
            }
        }
    }
    RowLayout {
        TextField {
            id: nameField
            text: editor.proposed
            onTextEdited: editor.proposed = text
            maximumLength: 48
            Layout.fillWidth: true
            Layout.minimumWidth: 60
            color: Theme.textColor
            background: Rectangle {
                color: Theme.surface
                radius: 14
            }
        }
        Pick {
            model: editor.monitors.map(v => v || "Global")
            currentIndex: editor.monitors.indexOf(editor.monitor)
            onActivated: i => editor.monitor = editor.monitors[i]
        }
        ChoiceButton {
            text: "Reverter"
            enabled: !!Composition.previous && !Composition.pending && !editor.dirty
            onClicked: {
                editor.switchTo(Composition.previous.profiles.find(p => p.name === Composition.previous.active));
                Composition.save(Composition.previous);
            }
        }
        ChoiceButton {
            text: Composition.pending ? "Aplicando…" : "Aplicar"
            chosen: enabled
            enabled: editor.dirty && !Composition.pending
            onClicked: editor.apply(false)
        }
    }
    Caption {
        text: editor.status || (editor.dirty && Composition.message === "Aplicado" ? "Alterações pendentes" : Composition.message)
        color: text.startsWith("Falha") ? Theme.error : editor.dirty ? Theme.primary : Theme.variant
        visible: !!text
        Layout.fillWidth: true
    }
}
