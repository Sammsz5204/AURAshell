pragma ComponentBehavior: Bound
import qs.core
import "../../core/Drafts.js" as Drafts
import qs.design
import qs.shell.desktop
import qs.shell.lock
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core/LockLayout.js" as L
import Quickshell
import "../../core/DesktopLayout.js" as Desktop
import "../../core/ShapeStyle.js" as Shapes

FocusScope {
    id: editor
    required property var walls
    required property string currentWall
    property bool desktop: false
    readonly property var store: desktop ? DesktopLayouts : LockLayouts
    function spec(type) {return desktop ? Desktop.spec(type) : L.spec(type)}
    function preset(i) {return desktop ? Desktop.preset(i) : L.preset(i)}
    function reorder(delta) {
        const list=draft.modules.slice(), i=list.findIndex(m=>m.id===selected)
        const j=Math.min(list.length-1,Math.max(0,i+delta))
        if(i<0 || i===j)return
        list.splice(j,0,list.splice(i,1)[0])
        option("modules",list)
    }
    LayoutTransfer {
        id:transfer
        draft:editor.draft
        onMessage:value=>editor.feedback=value
        onImported:layout=>{editor.remember();editor.draft=layout;editor.selected=layout.modules[0]?.id || ""}
    }
    signal editDesktop
    signal cancel
    property var draft: desktop && !editor.store.entries.length ? Desktop.preset(0) : L.clone(editor.store.layout)
    property var library: L.clone(editor.store.entries)
    property string originalName: editor.store.selected
    property string title: editor.store.selected || "Meu layout"
    property string selected: draft.modules[0]?.id || ""
    readonly property var pick: draft.modules.find(m => m.id === selected)
    property var undoStack: []
    property var redoStack: []
    property int presetIndex: -1
    property int pane: 0
    property bool layoutShapeMode: false
    property bool shapeDrag: false
    property bool savedDrag: false
    property string feedback: ""
    property bool expanded: false
    property bool grid: !desktop
    property int mode: 0
    property int aspect: 0
    property bool bright: false
    readonly property bool narrow: width < 890
    readonly property string cacheKey: desktop ? "desktop" : "lock"
    property var initial: null
    property var layoutDrafts: ({})
    property bool dirty: false
    function differs() {
        if (!initial) return false
        const entry = store.entries.find(e => e.name === originalName)
        return title.trim() !== (originalName || initial.title) || originalName !== store.selected
            || !Drafts.equal(store.normalize(draft), entry?.layout || initial.layout)
            || !Drafts.equal(library,store.entries)
    }
    Timer {
        id: compare
        interval: 55
        onTriggered: editor.dirty = editor.differs()
    }
    onDraftChanged: compare.restart()
    onTitleChanged: compare.restart()
    onLibraryChanged: compare.restart()
    onOriginalNameChanged: compare.restart()
    Component.onCompleted: {
        initial = {layout: store.normalize(draft), title}
        const prev = Drafts.take(cacheKey)
        if (prev) {
            layoutDrafts = prev.drafts
            restore(prev.current)
            undoStack = prev.undo
            redoStack = prev.redo
            if (prev.library) library = prev.library
        }
        compare.restart()
    }
    Component.onDestruction: {
        if (differs() || Object.keys(layoutDrafts).length) Drafts.keep(cacheKey, {drafts:layoutDrafts,current:snapshot(), undo:undoStack, redo:redoStack,
                             library: Drafts.equal(library,store.entries) ? null : library})
    }
    function snapshot() {
        return {
            draft: L.clone(draft),
            selected,
            title,
            originalName,
            presetIndex
        };
    }
    function restore(s) {
        draft = s.draft;
        selected = s.selected;
        title = s.title;
        originalName = s.originalName;
        presetIndex = s.presetIndex;
        feedback = "";
    }
    function remember() {
        undoStack = [...undoStack.slice(-30), snapshot()];
        redoStack = [];
        feedback = "";
    }
    function undo() {
        if (undoStack.length) {
            redoStack = [...redoStack, snapshot()];
            const s = undoStack[undoStack.length - 1];
            undoStack = undoStack.slice(0, -1);
            restore(s);
        }
    }
    function redo() {
        if (redoStack.length) {
            undoStack = [...undoStack, snapshot()];
            const s = redoStack[redoStack.length - 1];
            redoStack = redoStack.slice(0, -1);
            restore(s);
        }
    }
    function moduleSet(key, value, grouped) {
        if (!pick || pick[key] === value)
            return;
        if (!grouped) remember();
        draft = Object.assign({}, draft, {
            modules: draft.modules.map(m => m.id === selected ? Object.assign({}, m, {
                    [key]: value
                }) : m)
        });
    }
    function shapeEdit(patch, replace) {
        if (!layoutShapeMode && !pick) return;
        const base = layoutShapeMode ? draft.shapeStyle : pick.shapeStyle;
        const next = replace ? patch : Object.assign({}, base, patch);
        if (JSON.stringify(next)===JSON.stringify(base || {})) return;
        const grouped = shapeDrag && savedDrag;
        if (layoutShapeMode) option("shapeStyle", next, grouped);
        else moduleSet("shapeStyle", next, grouped);
        if (shapeDrag) savedDrag = true;
    }
    function option(key, value, grouped) {
        if (draft[key] === value)
            return;
        if (!grouped) remember();
        draft = Object.assign({}, draft, {
            [key]: value
        });
    }
    function loadPreset(i) {
        remember();
        draft = preset(i);
        presetIndex = i;
        selected = draft.modules[0].id;
        pane = 0;
    }
    function move(id, x, y, w, h) {
        const m = draft.modules.find(n => n.id === id);
        if (!m)
            return;
        if (x === m.x && y === m.y && w === m.w && h === m.h)
            return;
        if(desktop) {
            if(m.locked)return
            option("modules",draft.modules.map(row=>row.id===id ? Object.assign({},row,Desktop.frame(x,y,w,h)) : row))
            return
        }
        const min = L.spec(m.type).min;
        const placed = w >= min[0] && h >= min[1] && L.placement(draft.modules, id, {
            x,
            y,
            w,
            h
        });
        if (!placed) {
            feedback = "Sem espaço nessa posição";
            return;
        }
        remember();
        draft = Object.assign({}, draft, {
            modules: placed
        });
    }
    function add(type, source) {
        if(desktop) {
            if(draft.modules.length>=32){feedback="Limite de 32 widgets";return}
            const widget=source ? Object.assign(L.clone(source),Desktop.frame(source.x+25,source.y+25,source.w,source.h)) : Desktop.item(type,draft.modules.length)
            widget.id="m"+(1+Math.max(0,...draft.modules.map(m=>Number(m.id.slice(1)))))
            option("modules",[...draft.modules,widget]);selected=widget.id;pane=0
            return
        }
        const spec = L.spec(type), m = source ? L.clone(source) : L.item(type, 0, 0, spec.size[0], spec.size[1]);
        let slot = L.vacant(draft.modules, m);
        if (!slot && !source)
            slot = L.vacant(draft.modules, Object.assign({}, m, {
                w: spec.min[0],
                h: spec.min[1]
            }));
        if (!slot) {
            feedback = "Sem espaço. Reduza ou remova um módulo.";
            return;
        }
        remember();
        slot.id = "m" + (1 + Math.max(0, ...draft.modules.map(n => Number(n.id.slice(1)))));
        draft = Object.assign({}, draft, {
            modules: [...draft.modules, slot]
        });
        selected = slot.id;
        pane = 0;
    }
    function remove() {
        if (!pick)
            return;
        remember();
        const remaining = draft.modules.filter(m => m.id !== selected);
        draft = Object.assign({}, draft, {
            modules: remaining
        });
        selected = remaining[0]?.id || "";
    }
    function save() {
        const name = title.trim().slice(0, 40);
        if (!name || library.some(e => e.name === name && e.name !== originalName)) {
            feedback = "Escolha um nome único";
            return;
        }
        const rows = library.filter(e => e.name !== originalName);
        if (rows.length >= 16) {
            feedback = "Limite de 16 layouts";
            return;
        }
        editor.store.commit([...rows,
            {
                name,
                layout: draft
            }
        ], name);
    }
    Connections {
        target: editor.store
        function onSaved(success) {
            if (success) {
                delete editor.layoutDrafts["@" + editor.originalName]
                editor.library = L.clone(editor.store.entries);
                editor.originalName = editor.store.selected;
                editor.title = editor.store.selected;
                editor.undoStack = [];
                editor.redoStack = [];
            }
            compare.restart()
            editor.feedback = success ? "Layout aplicado" : "Falha ao salvar";
        }
    }
    component Heading: Text {
        color: Theme.textColor
        font.family: Theme.sans
        font.weight: Font.DemiBold
        font.pixelSize: 16
        elide: Text.ElideRight
    }
    component Hint: Text {
        color: Theme.variant
        font.family: Theme.sans
        font.pixelSize: 12
        wrapMode: Text.Wrap
    }
    component SelectField: TypeSelector {
        id: sf
        Layout.fillWidth: true
        implicitHeight: 32
        font.family: Theme.sans
        font.pixelSize: 13
        palette.button: Theme.surface
        palette.buttonText: Theme.textColor
        palette.window: Theme.surface
        palette.text: Theme.textColor
        palette.highlight: Theme.primaryContainer
        background: Rectangle {
            radius: 9
            color: sf.hovered ? Theme.high : Theme.surface
        }
        contentItem: Text {
            leftPadding: 10
            rightPadding: 24
            text: sf.displayText
            color: Theme.textColor
            font: sf.font
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
    }
    component Input: TextField {
        id: field
        Layout.fillWidth: true
        implicitHeight: 34
        leftPadding: 10
        maximumLength: 160
        font.family: Theme.sans
        font.pixelSize: 13
        color: Theme.textColor
        placeholderTextColor: Theme.variant
        selectionColor: Theme.primaryContainer
        background: Rectangle {
            radius: 9
            color: Theme.surface
            border.width: field.activeFocus ? 1 : 0
            border.color: Theme.primary
        }
    }
    component Button: ChoiceButton {
        implicitHeight: 31
    }
    component Check: Button {
        Layout.fillWidth: true
        contentItem: Text {
            text: (parent.chosen ? "✓   " : "○   ") + parent.text
            color: parent.chosen ? parent.selectedInk : Theme.variant
            font.family: Theme.sans
            font.pixelSize: 12
            verticalAlignment: Text.AlignVCenter
            leftPadding: 10
        }
    }
    component ChoiceRow: RowLayout {
        id: options
        required property var choices
        required property int value
        signal change(int index)
        Layout.fillWidth: true
        spacing: Theme.seam
        Repeater {
            model: options.choices
            Button {
                required property int index
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                first: index === 0
                last: index === options.choices.length - 1
                chosen: options.value === index
                text: modelData
                onClicked: options.change(index)
            }
        }
    }
    component PropertySlider: ColumnLayout {
        id: sl
        property string label
        property bool live: false
        signal dragState(bool dragging)
        property real min: 0
        property real max: 1
        property real value
        property real step: .05
        signal change(real next)
        Layout.fillWidth: true
        spacing: 1
        RowLayout {
            Layout.fillWidth: true
            Hint {
                Layout.fillWidth: true
                text: sl.label
            }
            Hint {
                text: Number(sl.value.toFixed(2)).toString()
            }
        }
        AuraSlider {
            Layout.fillWidth: true
            style: AuraSlider.Thin
            name: sl.label
            from: sl.min
            to: sl.max
            value: sl.value
            step: sl.step
            continuous: sl.live
            onGestureStarted: if (sl.live) sl.dragState(true)
            onGestureEnded: if (sl.live) sl.dragState(false)
            onAdjusted: n => sl.change(Math.round(n / sl.step) * sl.step)
        }
    }
    // Keep keyboard moves local to the canvas so text fields retain normal arrow behavior.
    Keys.onPressed: ev => {
        if (!stage.activeFocus || !pick)
            return;
        const dx = ev.key === Qt.Key_Left ? -1 : ev.key === Qt.Key_Right ? 1 : 0, dy = ev.key === Qt.Key_Up ? -1 : ev.key === Qt.Key_Down ? 1 : 0;
        if (dx || dy) {
            const size = !!(ev.modifiers & Qt.ShiftModifier);
            move(selected, pick.x + (size ? 0 : dx), pick.y + (size ? 0 : dy), pick.w + (size ? dx : 0), pick.h + (size ? dy : 0));
            ev.accepted = true;
        } else if (ev.key === Qt.Key_Delete) {
            remove();
            ev.accepted = true;
        }
    }
    ColumnLayout {
        anchors.fill: parent
        spacing: 9
        RowLayout {
            Layout.fillWidth: true
            Heading {
                Layout.fillWidth: true
                text: editor.desktop ? "Desktop Widgets Studio" : "Lockscreen Studio"
                font.pixelSize: 23
            }
            Hint {
                Layout.maximumWidth: 210
                text: editor.feedback
                elide: Text.ElideRight
            }
            Button {
                text: "Cancelar"
                onClicked: editor.cancel()
            }
            Button {
                text: "Aplicar layout"
                chosen: enabled
                enabled: editor.dirty && !editor.store.pending
                onClicked: editor.save()
            }
        }
        Flickable {
            id: vscroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: workspace.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }
            GridLayout {
                id: workspace
                width: vscroll.width - 8
                columns: editor.narrow ? 1 : 3
                columnSpacing: 12
                rowSpacing: 12
                ColumnLayout {
                    visible: !editor.expanded
                    Layout.row: editor.narrow ? 1 : 0
                    Layout.column: 0
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: editor.narrow ? workspace.width : 143
                    Layout.fillWidth: editor.narrow
                    spacing: 5
                    Heading {
                        text: "Módulos"
                    }
                    GridLayout {
                        columns: editor.narrow ? 3 : 1
                        Layout.fillWidth: true
                        columnSpacing: 3
                        rowSpacing: 3
                        Repeater {
                            model: editor.desktop ? Desktop.modules : L.modules
                            Button {
                                id: libButton
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: 33
                                text: modelData.name
                                glyph: modelData.icon
                                chosen: editor.pick?.type === modelData.type
                                Accessible.name: "Adicionar " + modelData.name
                                contentItem: RowLayout {
                                    spacing: 6
                                    Text {
                                        Layout.leftMargin: 9
                                        text: libButton.glyph
                                        font.family: Theme.mono
                                        font.pixelSize: 14
                                        color: libButton.chosen ? libButton.selectedInk : Theme.primary
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: libButton.text
                                        elide: Text.ElideRight
                                        font.family: Theme.sans
                                        font.pixelSize: 13
                                        color: libButton.chosen ? libButton.selectedInk : Theme.textColor
                                    }
                                    Text {
                                        Layout.rightMargin: 9
                                        text: "+"
                                        color: libButton.chosen ? libButton.selectedInk : Theme.variant
                                    }
                                }
                                onClicked: editor.add(modelData.type)
                                SurfaceHint {
                                    owner: libButton
                                    showing: libButton.hovered
                                    label: libButton.modelData.note
                                }
                            }
                        }
                    }
                    Heading {
                        text: "Layouts salvos"
                        Layout.topMargin: 8
                    }
                    SelectField {
                        model: editor.library.map(r => r.name)
                        currentIndex: editor.library.findIndex(r => r.name === editor.originalName)
                        displayText: currentIndex < 0 ? "Selecionar" : currentText
                        onActivated: i => {
                            editor.remember();
                            if (editor.differs()) editor.layoutDrafts["@" + editor.originalName] = editor.snapshot()
                            const r = editor.library[i];
                            const prior = editor.layoutDrafts["@" + r.name]
                            if (prior) {
                                delete editor.layoutDrafts["@" + r.name]
                                editor.restore(prior)
                                return
                            }
                            editor.draft = L.clone(r.layout);
                            editor.title = r.name;
                            editor.originalName = r.name;
                            editor.selected = editor.draft.modules[0]?.id || "";
                            editor.presetIndex = -1;
                        }
                    }
                    Button {visible:editor.desktop;Layout.fillWidth:true;text:"Posicionar no desktop";onClicked:{
                        DesktopLayouts.begin(editor.draft,editor.title,editor.originalName)
                        if(DesktopLayouts.editing)editor.editDesktop()
                    }}
                    Check {visible:editor.desktop;text:"Mostrar widgets";chosen:!!editor.draft.enabled;onClicked:editor.option("enabled",!chosen)}
                    Check {visible:editor.desktop;text:"Encaixar na grade";chosen:!!editor.draft.snap;onClicked:editor.option("snap",!chosen)}
                    PropertySlider {visible:editor.desktop;label:"Intervalo da grade";min:5;max:100;step:5;value:editor.draft.gridStep || 25;onChange:n=>editor.option("gridStep",n)}
                    RowLayout {
                        visible:editor.desktop
                        Button {Layout.fillWidth:true;Layout.preferredWidth:1;text:"Importar";onClicked:transfer.choose(false)}
                        Button {Layout.fillWidth:true;Layout.preferredWidth:1;text:"Exportar";onClicked:transfer.choose(true)}
                    }
                    Input {
                        text: editor.title
                        maximumLength: 40
                        Accessible.name: "Nome do layout"
                        onTextEdited: editor.title = text
                    }
                    Button {
                        text: "Duplicar layout"
                        Layout.fillWidth: true
                        onClicked: {
                            editor.remember();
                            editor.originalName = "";
                            editor.title = (editor.title.slice(0, 31) + " · cópia");
                            editor.feedback = "Escolha Aplicar para salvar";
                        }
                    }
                }
                ColumnLayout {
                    Layout.row: 0
                    Layout.column: editor.expanded || editor.narrow ? 0 : 1
                    Layout.columnSpan: editor.expanded && !editor.narrow ? 3 : 1
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: editor.narrow ? workspace.width : 590
                    spacing: 7
                    RowLayout {
                        Layout.fillWidth: true
                        Heading {
                            Layout.fillWidth: true
                            text: "Prévia"
                        }
                        Hint {
                            text: editor.desktop && editor.mode===1 ? "Dados ao vivo" : "Dados simulados"
                        }
                        Button {
                            text: editor.expanded ? "Editar" : "Ampliar"
                            onClicked: editor.expanded = !editor.expanded
                        }
                        Button {
                            text: "↶"
                            enabled: editor.undoStack.length > 0
                            Accessible.name: "Desfazer"
                            onClicked: editor.undo()
                        }
                        Button {
                            text: "↷"
                            enabled: editor.redoStack.length > 0
                            Accessible.name: "Refazer"
                            onClicked: editor.redo()
                        }
                    }
                    Rectangle {
                        id: stage
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(editor.expanded ? Math.max(210, vscroll.height - 96) : 330, Math.max(172, width * (editor.aspect === 1 ? .72 : .56)))
                        color: Theme.base
                        radius: 16
                        activeFocusOnTab: true
                        clip:true
                        Loader {
                            anchors.fill:parent
                            active:editor.desktop
                            sourceComponent: Item {
                                id: miniature
                                readonly property real ratio:[16/9,4/3,9/16][editor.aspect]
                                readonly property real fit:Math.min(width/1600,height/(1600/ratio))
                                Item {
                                    width:1600;height:1600/miniature.ratio
                                    anchors.centerIn:parent;scale:miniature.fit;clip:true
                                    Rectangle {anchors.fill:parent;color:editor.bright?Theme.inverse:Theme.base}
                                    Image {anchors.fill:parent;source:Appearance.url(editor.currentWall);fillMode:Image.PreserveAspectCrop;sourceSize:Qt.size(850,550);asynchronous:true}
                                    DesktopCanvas {
                                        anchors.fill:parent;layout:editor.draft;preview:true;editing:!editor.expanded;sampleData:editor.mode!==1
                                        guides:editor.grid;selected:editor.selected;light:editor.bright
                                        onSelect:key=>{editor.selected=key;stage.forceActiveFocus()}
                                        onPlace:(id,x,y,w,h)=>editor.move(id,x,y,w,h)
                                    }
                                }
                            }
                        }
                        Loader {
                            anchors.fill:parent
                            active:!editor.desktop
                            sourceComponent:LockCanvas {
                            anchors.centerIn: parent
                            height: parent.height
                            width: Math.min(parent.width, height * [16 / 9, 4 / 3, 9 / 16][editor.aspect])
                            layout: editor.draft
                            currentWall: editor.currentWall
                            preview: true
                            editing: !editor.expanded
                            selected: editor.selected
                            light: editor.bright
                            guides: editor.grid
                            mediaPresent: editor.mode !== 2
                            authFocus: editor.mode === 1
                            onSelect: key => {
                                editor.selected = key;
                                if (editor.pane !== 3) editor.pane = 0;
                                stage.forceActiveFocus();
                            }
                            onPlace: (key, x, y, w, h) => editor.move(key, x, y, w, h)
                        }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        SelectField {
                            model: editor.desktop ? ["Demonstração","Dados ao vivo"] : ["Em repouso · mídia", "Autenticação", "Sem mídia"]
                            currentIndex: editor.mode
                            onActivated: i => editor.mode = i
                        }
                        SelectField {
                            model: ["16∶9", "4∶3", "9∶16"]
                            currentIndex: editor.aspect
                            onActivated: i => editor.aspect = i
                        }
                        Button {
                            text: "Grade"
                            chosen: editor.grid
                            onClicked: editor.grid = !editor.grid
                        }
                        Button {
                            text: editor.bright ? "Claro" : "Escuro"
                            onClicked: editor.bright = !editor.bright
                        }
                    }
                    Heading {
                        visible: !editor.expanded
                        text: "Composições"
                        Layout.topMargin: 5
                    }
                    GridLayout {
                        visible: !editor.expanded
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: 4
                        columnSpacing: 4
                        Repeater {
                            model: editor.desktop ? Desktop.presets : L.presets
                            AbstractButton {
                                id: presetButton
                                required property int index
                                required property string modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 60
                                Accessible.name: modelData
                                background: Rectangle {
                                    radius: 11
                                    color: editor.presetIndex === presetButton.index ? Theme.primaryContainer : Theme.surface
                                }
                                contentItem: Column {
                                    spacing: 3
                                    topPadding: 5
                                    Item {
                                        width: 66
                                        height: 27
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        Repeater {
                                            model: editor.preset(presetButton.index).modules
                                            Rectangle {
                                                required property var modelData
                                                x: modelData.x * (editor.desktop?.064:8)
                                                y: modelData.y * (editor.desktop?.026:6)
                                                width: modelData.w * (editor.desktop?.064:8) - 2
                                                height: modelData.h * (editor.desktop?.026:6) - 2
                                                radius: 3
                                                color: [Theme.primary, Theme.secondary, Theme.tertiary][modelData.role % 3]
                                            }
                                        }
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: presetButton.modelData
                                        color: Theme.textColor
                                        font.family: Theme.sans
                                        font.pixelSize: 12
                                    }
                                }
                                onClicked: editor.loadPreset(index)
                            }
                        }
                    }
                }
                ColumnLayout {
                    visible: !editor.expanded
                    Layout.row: editor.narrow ? 2 : 0
                    Layout.column: editor.narrow ? 0 : 2
                    Layout.preferredWidth: editor.narrow ? workspace.width : 235
                    Layout.alignment: Qt.AlignTop
                    Layout.fillWidth: editor.narrow
                    spacing: 6
                    ChoiceRow {
                        choices: ["Módulo", editor.desktop?"Grade":"Fundo", "Tipo", "Forma"]
                        value: editor.pane
                        onChange: i => editor.pane = i
                    }
                    ColumnLayout {
                        visible: editor.pane === 0
                        Layout.fillWidth: true
                        spacing: 5
                        SelectField {
                            model: editor.draft.modules.map(m => editor.spec(m.type).name + (m.enabled ? "" : " · oculto"))
                            currentIndex: editor.draft.modules.findIndex(m => m.id === editor.selected)
                            displayText: currentIndex < 0 ? "Escolha um módulo" : currentText
                            onActivated: i => editor.selected = editor.draft.modules[i].id
                        }
                        ColumnLayout {
                            id: props
                            visible: !!editor.pick
                            Layout.fillWidth: true
                            spacing: 5
                            readonly property var m: editor.pick || L.item("text", 0, 0, 1, 1)
                            SelectField {
                                visible:props.m.type==="spectrum"
                                model:["Herdar estilo","Centralizado","Base","Blocos","Pontos","Onda"]
                                currentIndex:(props.m.spectrumStyle ?? -1)+1
                                onActivated:i=>editor.moduleSet("spectrumStyle",i-1)
                            }
                            Check {visible:editor.desktop;text:"Fixar posição";chosen:!!props.m.locked;onClicked:editor.moduleSet("locked",!chosen)}
                            RowLayout {
                                visible:editor.desktop
                                Button {text:"Recuar";onClicked:editor.reorder(-1)}
                                Button {text:"Avançar";onClicked:editor.reorder(1)}
                            }
                            SelectField {
                                visible:editor.desktop
                                model:["Todos os monitores",...Quickshell.screens.map(s=>s.name)]
                                currentIndex:Math.max(0,model.indexOf(props.m.monitor))
                                onActivated:i=>editor.moduleSet("monitor",i?model[i]:"")
                            }
                            SelectField {
                                visible:editor.desktop && props.m.type==="shortcut"
                                model:visible ? AppCatalog.apps.map(a=>a.entry.name) : []
                                currentIndex:visible ? AppCatalog.apps.findIndex(a=>a.entry.id===props.m.app) : -1
                                displayText:currentIndex<0 ? "Escolher aplicativo" : currentText
                                onActivated:i=>editor.moduleSet("app",AppCatalog.apps[i].entry.id)
                            }
                            Check {visible:editor.desktop;text:"Contorno";chosen:!!props.m.outline;onClicked:editor.moduleSet("outline",!chosen)}
                            Check {visible:editor.desktop;text:"Sombra";chosen:!!props.m.shadow;onClicked:editor.moduleSet("shadow",!chosen)}
                            Input {visible:editor.desktop;placeholderText:"Cor do fundo · #RRGGBB";text:props.m.tint || "";onEditingFinished:{
                                if(!text || /^#[0-9a-f]{6}$/i.test(text))editor.moduleSet("tint",text)
                                else editor.feedback="Use #RRGGBB"
                            }}
                            SelectField {
                                visible: ["clock", "date", "calendar"].includes(props.m.type)
                                model: props.m.type === "clock" ? L.clocks : props.m.type === "date" ? ["Data completa", "Compacta", "Dia da semana"] : ["Mês", "Só data"]
                                currentIndex: props.m.style % model.length
                                onActivated: i => editor.moduleSet("style", i)
                            }
                            ChoiceRow {
                                choices: ["− L", "+ L", "− A", "+ A"]
                                value: -1
                                onChange: i => editor.move(props.m.id, props.m.x, props.m.y, props.m.w + [-1, 1, 0, 0][i], props.m.h + [0, 0, -1, 1][i])
                            }
                            ChoiceRow {
                                choices: ["←", "→", "↑", "↓"]
                                value: -1
                                onChange: i => editor.move(props.m.id, props.m.x + [-1, 1, 0, 0][i], props.m.y + [0, 0, -1, 1][i], props.m.w, props.m.h)
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Hint {
                                    text: "Cor"
                                    Layout.fillWidth: true
                                }
                                Repeater {
                                    model: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.textColor]
                                    AbstractButton {
                                        id: swatch
                                        required property color modelData
                                        required property int index
                                        implicitWidth: 28
                                        implicitHeight: 26
                                        Accessible.name: "Cor " + (index + 1)
                                        background: Rectangle {
                                            color: swatch.modelData
                                            radius: props.m.role === swatch.index ? 7 : 13
                                        }
                                        contentItem: Text {
                                            text: props.m.role === swatch.index ? "✓" : ""
                                            color: Theme.base
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                        onClicked: editor.moduleSet("role", index)
                                    }
                                }
                            }
                            PropertySlider {
                                visible: ["clock", "text", "date"].includes(props.m.type)
                                label: "Escala"
                                min: .6
                                max: 1.5
                                value: props.m.scale
                                onChange: n => editor.moduleSet("scale", n)
                            }
                            SelectField {
                                visible: ["clock", "text"].includes(props.m.type)
                                model: ["Sem serifa", "Mono", "Serifada"]
                                currentIndex: props.m.font
                                onActivated: i => editor.moduleSet("font", i)
                            }
                            ChoiceRow {
                                visible: ["clock", "text", "profile", "date"].includes(props.m.type)
                                choices: ["Esq.", "Centro", "Dir."]
                                value: props.m.align
                                onChange: i => editor.moduleSet("align", i)
                            }
                            SelectField {
                                visible: props.m.type === "system"
                                model: ["Resumo", "CPU", "RAM", "Temperatura", "Disco", "Uptime"]
                                currentIndex: props.m.metric
                                onActivated: i => editor.moduleSet("metric", i)
                            }
                            Input {
                                visible: ["text", "profile"].includes(props.m.type)
                                placeholderText: "Texto pessoal"
                                text: props.m.text
                                onEditingFinished: editor.moduleSet("text", text)
                            }
                            Input {
                                visible: props.m.type === "profile"
                                placeholderText: "Caminho local do avatar"
                                text: props.m.avatar
                                onEditingFinished: editor.moduleSet("avatar", L.localImage(text))
                            }
                            Input {
                                visible: props.m.type === "weather"
                                placeholderText: "Cidade para o Open-Meteo"
                                text: editor.draft.city
                                onEditingFinished: editor.option("city", text.trim().slice(0, 80))
                            }
                            Repeater {
                                model: [["back", "Fundo", true], ["forecast","Previsão · três dias",props.m.type==="weather"], ["bold", "Negrito", ["text", "clock"].includes(props.m.type)], ["seconds", "Segundos", props.m.type === "clock"], ["hour12", "Formato de 12 horas", props.m.type === "clock"], ["showDate", "Data no relógio", props.m.type === "clock"], ["info", "Informações pessoais", ["media", "profile"].includes(props.m.type)], ["controls", "Controles de reprodução", props.m.type === "media"], ["progress", "Progresso", props.m.type === "media"], ["hideEmpty", "Ocultar sem mídia", props.m.type === "media"], ["enabled", "Visível", true]]
                                Check {
                                    required property var modelData
                                    visible: modelData[2]
                                    text: modelData[1]
                                    chosen: !!props.m[modelData[0]]
                                    onClicked: editor.moduleSet(modelData[0], !chosen)
                                }
                            }
                            SelectField {
                                visible: props.m.back
                                model: ["Forma original","Arredondada","Cápsula","Cantos curtos"]
                                currentIndex: props.m.shape
                                onActivated: i => editor.moduleSet("shape",i)
                            }
                            PropertySlider {
                                visible: props.m.back
                                label: "Opacidade do fundo"
                                min: .2
                                max: 1
                                value: props.m.opacity
                                onChange: n => editor.moduleSet("opacity", n)
                            }
                            PropertySlider {
                                visible: props.m.type === "clock"
                                label: "Espaço entre números"
                                min: -4
                                max: 8
                                step: 1
                                value: props.m.tracking
                                onChange: n => editor.moduleSet("tracking", n)
                            }
                            RowLayout {
                                Button {
                                    text: "Duplicar"
                                    onClicked: editor.add(props.m.type, props.m)
                                }
                                Button {
                                    text: "Remover"
                                    onClicked: editor.remove()
                                }
                            }
                        }
                    }
                    Flickable {
                        id: shapeInspector
                        Layout.fillWidth: true
                        Layout.preferredHeight: editor.narrow ? shapeContents.height : Math.min(shapeContents.height, Math.max(260,vscroll.height-42))
                        visible: editor.pane === 3
                        interactive: !editor.narrow && contentHeight>height
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        contentHeight: shapeContents.height
                        contentWidth: width
                        ScrollBar.vertical: ScrollBar {policy: shapeInspector.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff}
                        Loader {
                            id: shapeContents
                            width:shapeInspector.width-(shapeInspector.interactive ? 8 : 0)
                            active:editor.pane===3
                            sourceComponent: ColumnLayout {
                                id: shapePanel
                                spacing: 7
                                readonly property var values: Object.assign({}, Shapes.defaults,
                                    editor.draft.shapeStyle, editor.layoutShapeMode ? {} : editor.pick?.shapeStyle)
                                readonly property bool modern: values.name !== "legacy"
                                Heading {text:editor.layoutShapeMode ? "Forma do layout" : "Forma do módulo"}
                                ChoiceRow {
                                    choices:["Módulo atual","Todo o layout"]
                                    value:editor.layoutShapeMode ? 1 : 0
                                    onChange:i=>editor.layoutShapeMode=!!i
                                }
                                SelectField {
                                    visible:!editor.layoutShapeMode
                                    Accessible.name:"Módulo da forma"
                                    model:editor.draft.modules.map(m=>editor.spec(m.type).name)
                                    currentIndex:editor.draft.modules.findIndex(m=>m.id===editor.selected)
                                    onActivated:i=>editor.selected=editor.draft.modules[i].id
                                }
                                ShapePicker {
                                    Layout.fillWidth:true
                                    enabled:editor.layoutShapeMode || !!editor.pick
                                    selectedName:shapePanel.values.name
                                    onChosen:name=>editor.shapeEdit({name},false)
                                }
                                SelectField {
                                    visible:shapePanel.modern
                                    Accessible.name:"Cor da forma"
                                    model:["Cor do módulo","Primária","Secundária","Terciária","Superfície"]
                                    currentIndex:Shapes.palettes.indexOf(shapePanel.values.palette)
                                    onActivated:i=>editor.shapeEdit({palette:Shapes.palettes[i]},false)
                                }
                                Repeater {
                                    model:[["angle","Rotação (°)",-180,180,1],["size","Escala da forma (%)",50,100,1],["padding","Margem interna (%)",0,22,1],["opacity","Opacidade do fundo (%)",0,100,1]]
                                    PropertySlider {
                                        required property var modelData
                                        visible:shapePanel.modern && (modelData[0]!=="opacity" || shapePanel.values.name!=="none")
                                        live:true
                                        onDragState:down=>{editor.shapeDrag=down;editor.savedDrag=false}
                                        label:modelData[1];min:modelData[2];max:modelData[3];step:modelData[4]
                                        value:shapePanel.values[modelData[0]] ?? Math.round(100*(editor.pick?.opacity ?? .94))
                                        onChange:n=>editor.shapeEdit({[modelData[0]]:n},false)
                                    }
                                }
                                SettingSwitch {
                                    visible:shapePanel.modern
                                    Layout.fillWidth:true
                                    text:"Transição de forma"
                                    checked:shapePanel.values.morph
                                    onClicked:editor.shapeEdit({morph:!shapePanel.values.morph},false)
                                }
                                SelectField {
                                    visible:shapePanel.modern && (editor.layoutShapeMode || editor.pick?.type==="clock" && editor.pick.style===3)
                                    Accessible.name:"Marcas do relógio"
                                    model:["Sem marcas","Quatro marcas","Doze marcas"]
                                    currentIndex:shapePanel.values.marks
                                    onActivated:i=>editor.shapeEdit({marks:i},false)
                                }
                                Button {
                                    Layout.fillWidth:true
                                    text:editor.layoutShapeMode ? "Restaurar forma do layout" : "Herdar do layout"
                                    onClicked:editor.shapeEdit({},true)
                                }
                            }
                        }
                    }
                    Loader {
                        Layout.fillWidth: true
                        active: editor.pane === 2
                        visible: active
                        sourceComponent: ColumnLayout {
                            Heading { text: editor.pick ? editor.spec(editor.pick.type).name : "Selecione um módulo" }
                            Hint { visible: editor.pick?.type === "spectrum"; text: "O espectro não contém texto." }
                            TypeControls {
                                Layout.fillWidth: true
                                visible: !!editor.pick && editor.pick.type !== "spectrum"
                                inherited: Typography.effective(editor.pick?.type === "clock" ? "clock" : "widgets", {})
                                local: editor.pick?.typography || {}
                                baseWeight: editor.pick?.type === "clock" ? (editor.pick.bold ? 900 : 300) : 600
                                baseFamily: [Theme.sans, Theme.mono, "serif"][editor.pick?.font || 0]
                                baseLeading: editor.pick?.type === "clock" ? .81 : 1
                                baseSpacing: editor.pick?.tracking || 0
                                onEdited: next => editor.moduleSet("typography", next)
                            }
                        }
                    }
                    ColumnLayout {
                        visible:editor.desktop && editor.pane===1
                        Heading{text:"Grade de edição"}
                        Check{text:"Mostrar guias";chosen:editor.grid;onClicked:editor.grid=!editor.grid}
                        Check{text:"Encaixar na grade";chosen:!!editor.draft.snap;onClicked:editor.option("snap",!chosen)}
                        PropertySlider{label:"Intervalo";min:5;max:100;step:5;value:editor.draft.gridStep || 25;onChange:n=>editor.option("gridStep",n)}
                    }
                    ColumnLayout {
                        visible: editor.pane === 1 && !editor.desktop
                        Layout.fillWidth: true
                        spacing: 7
                        Heading {
                            text: "Plano de fundo"
                        }
                        SelectField {
                            model: ["Papel da tela", "Imagem dedicada", "Cor sólida", "Gradiente tonal"]
                            currentIndex: ["desktop", "wall", "solid", "gradient"].indexOf(editor.draft.background)
                            onActivated: i => editor.option("background", ["desktop", "wall", "solid", "gradient"][i])
                        }
                        SelectField {
                            visible: editor.draft.background === "wall"
                            model: editor.walls.map(p => p.split("/").pop())
                            displayText: currentIndex < 0 ? "Escolher imagem" : currentText
                            currentIndex: editor.walls.indexOf(editor.draft.wall)
                            onActivated: i => editor.option("wall", editor.walls[i])
                        }
                        ChoiceRow {
                            visible: ["wall", "desktop"].includes(editor.draft.background)
                            choices: ["Cobrir", "Conter"]
                            value: editor.draft.fit === "cover" ? 0 : 1
                            onChange: i => editor.option("fit", i ? "contain" : "cover")
                        }
                        ChoiceRow {
                            visible: ["wall", "desktop"].includes(editor.draft.background)
                            choices: ["Esq.", "Centro", "Dir."]
                            value: editor.draft.placement ?? 1
                            onChange: i => editor.option("placement", i)
                        }
                        PropertySlider {
                            label: "Escurecimento"
                            min: 0
                            max: .9
                            value: editor.draft.dim ?? .52
                            onChange: n => editor.option("dim", n)
                        }
                        PropertySlider {
                            visible: ["wall", "desktop"].includes(editor.draft.background)
                            label: "Desfoque"
                            min: 0
                            max: 3
                            step: 1
                            value: editor.draft.blur ?? 0
                            onChange: n => editor.option("blur", n)
                        }
                        PropertySlider {
                            label: "Espaçamento"
                            min: 2
                            max: 20
                            step: 1
                            value: editor.draft.gap ?? 9
                            onChange: n => editor.option("gap", n)
                        }
                        Check {
                            text: "Reduzir movimento"
                            chosen: editor.draft.reduced
                            onClicked: editor.option("reduced", !chosen)
                        }
                        Button {
                            text: "Restaurar padrão"
                            onClicked: editor.loadPreset(0)
                        }
                    }
                }
            }
        }
    }
}
