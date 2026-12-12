pragma ComponentBehavior: Bound
import qs.core
import "../../core/Drafts.js" as Drafts
import qs.design
import qs.shell.lock
import qs.shell.panels
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core/TypeStyle.js" as Styles
import "../../core/LockLayout.js" as Layouts

Flickable {
    id: studio
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: body.implicitHeight
    ScrollBar.vertical: ScrollBar {}
    property string scope: "clock"
    property var draft: Typography.scopes[scope] || {}
    property string feedback: ""
    readonly property bool dirty: !Drafts.equal(Styles.clean(draft), Typography.scopes[scope] || {})
    property var edits: ({})
    function park() {
        if (dirty) edits[scope] = draft
        else delete edits[scope]
    }
    function select(key) {
        park()
        scope = key
        draft = edits[key] || Typography.scopes[key] || {}
        feedback = ""
    }
    Component.onCompleted: {
        const old = Drafts.take("type")
        if (old) {
            edits = old.edits
            scope = old.scope
            draft = edits[scope] || Typography.scopes[scope] || {}
        }
    }
    Component.onDestruction: {
        park()
        if (Object.keys(edits).length) Drafts.keep("type", {edits,scope})
    }
    Connections {
        target: Typography
        function onFinished(success) { studio.feedback = success ? "Tipografia aplicada" : "Falha ao salvar" }
    }
    ColumnLayout {
        id: body
        width: studio.width - 12
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            TypeSelector {
                id: targetBox
                Layout.fillWidth: true
                Accessible.name: "Componente"
                model: Styles.components.map(row => row[1])
                currentIndex: Styles.components.findIndex(row => row[0] === studio.scope)
                onActivated: i => studio.select(Styles.components[i][0])
            }
            Text { text: studio.feedback; font.family: Theme.sans; color: Theme.variant }
            ChoiceButton {
                text: "Aplicar"
                chosen: enabled
                enabled: !Typography.pending && studio.dirty
                onClicked: Typography.save(studio.scope, studio.draft)
            }
        }
        GridLayout {
            Layout.fillWidth: true
            columns: studio.width < 620 ? 1 : 2
            rowSpacing: 10
            columnSpacing: 22
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 420
                Layout.preferredHeight: studio.width < 620 ? 160 : 356
                Layout.alignment: Qt.AlignTop
                radius: Theme.corner
                color: Theme.surface
                LockClock {
                    visible: studio.scope === "clock"
                    anchors.fill: parent
                    anchors.margins: 16
                    module: Layouts.item("clock", 0, 0, 3, 3, 0)
                    moment: new Date(2026, 0, 1, 8, 24)
                    ink: Theme.textColor
                    tone: Theme.surface
                    typography: Styles.combine(Typography.inherited("clock"), studio.draft)
                }
                GlyphLabel {
                    visible: studio.scope !== "clock"
                    fitNatural: true
                    implicitWidth: 0
                    implicitHeight: 0
                    anchors.fill: parent
                    anchors.margins: 16
                    anchors.bottomMargin: componentTile.height + 28
                    style: Styles.combine(Typography.inherited(studio.scope), studio.draft)
                    text: studio.scope === "bar" ? "08:24" : "Aurora\n0123456789"
                    horizontalAlignment: Text.AlignHCenter
                    font.family: controls.baseFamily
                    font.weight: controls.baseWeight
                    font.pixelSize: 56
                    fontSizeMode: Text.Fit
                    color: Theme.textColor
                }
                ControlTile {
                    id: componentTile
                    visible: studio.scope!=="clock"
                    anchors.left:parent.left;anchors.right:parent.right;anchors.bottom:parent.bottom;anchors.margins:12
                    height:60;symbol:"󰖩";text:"Conexões";detail:"Rede disponível"
                    previewStyle:Styles.combine(Typography.inherited(studio.scope),studio.draft)
                }
            }
            TypeControls {
                id: controls
                extended:true
                Layout.fillWidth: true
                Layout.preferredWidth: 330
                Layout.alignment: Qt.AlignTop
                inherited: Typography.inherited(studio.scope)
                local: studio.draft
                baseFamily: ["metrics","workspaces","volume"].includes(studio.scope) ? Theme.mono : Theme.sans
                baseLeading: studio.scope === "clock" ? .81 : 1
                baseWeight: studio.scope === "clock" ? 900 : 400
                onEdited: next => { studio.draft = next; studio.feedback = "" }
            }
        }
    }
}
