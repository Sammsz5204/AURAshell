import qs.core
import QtQuick

Item {
    id: root
    required property var entry
    property int size: 32
    implicitWidth: size
    implicitHeight: size
    readonly property string firstChoice: AppCatalog.icon(entry)
    property bool failed: false
    onFirstChoiceChanged: failed = false

    Image {
        id: image
        anchors.fill: parent
        source: root.failed ? AppCatalog.icon(root.entry, true) : root.firstChoice
        sourceSize: Qt.size(root.size, root.size)
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        onStatusChanged: if (status === Image.Error && !root.failed)
            root.failed = true
    }
    Text {
        anchors.centerIn: parent
        visible: !image.source.toString() || image.status === Image.Error
        text: "󰀻"
        font.family: Theme.mono
        font.pixelSize: Math.round(root.size * 0.75)
        color: Theme.secondary
    }
}
