import QtQuick
import QtQuick.Layouts
import M3Shapes

Rectangle {
    id: header
    required property date now
    required property string uptime
    required property bool editing
    signal editClicked
    signal closeClicked
    implicitHeight: 116
    radius: Theme.corner
    bottomLeftRadius: Theme.joined
    color: Theme.inverse
    Column {
        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        Text {
            text: header.editing ? "PERSONALIZAR" : "CENTRAL DE CONTROLE"
            color: Theme.primaryContainer
            font.family: Theme.sans
            font.pixelSize: 11
            font.weight: Font.Bold
            font.letterSpacing: 1.2
        }
        Text {
            text: Qt.formatTime(header.now, "HH:mm")
            color: Theme.inverseInk
            font.family: Theme.sans
            font.pixelSize: Theme.display
            font.weight: Font.DemiBold
            font.letterSpacing: -2.6
        }
        Text {
            text: "Ligado há " + header.uptime
            color: Theme.primaryContainer
            font.family: Theme.sans
            font.pixelSize: 12
        }
    }
    Item {
        anchors.right: tools.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 83
        height: 83
        MaterialShape {
            anchors.fill: parent
            shape: MaterialShape.Cookie9Sided
            color: Theme.primaryContainer
        }
        Column {
            anchors.centerIn: parent
            spacing: -4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: header.now.toLocaleDateString(Qt.locale("pt_BR"), "ddd").replace(".", "").toUpperCase()
                font.family: Theme.sans
                font.pixelSize: 10
                font.weight: Font.Bold
                color: Theme.primaryText
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: header.now.getDate()
                font.family: Theme.sans
                font.pixelSize: 30
                font.weight: Font.Bold
                color: Theme.primaryText
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: header.now.toLocaleDateString(Qt.locale("pt_BR"), "MMM").replace(".", "").toUpperCase()
                font.family: Theme.sans
                font.pixelSize: 10
                font.weight: Font.Bold
                color: Theme.primaryText
            }
        }
    }
    Column {
        id: tools
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        IconButton {
            glyph: "󰅖"
            ink: Theme.inverseInk
            hoverTone: Theme.primary
            hint: "Fechar"
            onClicked: header.closeClicked()
        }
        IconButton {
            glyph: header.editing ? "󰄬" : "󰏫"
            ink: Theme.inverseInk
            hoverTone: Theme.primary
            hint: header.editing ? "Concluir" : "Personalizar"
            onClicked: header.editClicked()
        }
    }
}
