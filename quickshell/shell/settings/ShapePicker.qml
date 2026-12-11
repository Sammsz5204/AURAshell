pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes
import "../../core/ShapeStyle.js" as Shapes

ColumnLayout {
    id: picker
    required property string selectedName
    signal chosen(string name)
    spacing: 5
    RowLayout {
        Layout.fillWidth: true
        spacing: 2
        Repeater {
            model: ["legacy", "none", "rectangle"]
            ChoiceButton {
                required property string modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: Shapes.label(modelData)
                Accessible.name: text
                first: index === 0
                last: index === 2
                chosen: picker.selectedName === modelData
                onClicked: picker.chosen(modelData)
            }
        }
    }
    Text {
        text: Shapes.label(picker.selectedName)
        color: Theme.textColor
        font.family: Theme.sans
        font.pixelSize: 14
        font.weight: Font.DemiBold
    }
    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.preferredHeight: 174
        clip: true
        model: Shapes.catalog
        cellWidth: Math.max(1, Math.floor((width - 9) / Math.max(3, Math.floor((width - 9) / 52))))
        cellHeight: 56
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: true
        activeFocusOnTab: true
        Accessible.name: "Catálogo de formas"
        Keys.onReturnPressed: if (currentIndex >= 0)
            picker.chosen(Shapes.catalog[currentIndex])
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                currentIndex = event.key === Qt.Key_Home ? 0 : count - 1;
                event.accepted = true;
            }
        }
        Keys.onSpacePressed: if (currentIndex >= 0)
            picker.chosen(Shapes.catalog[currentIndex])
        function locate() {
            const i = Shapes.catalog.indexOf(picker.selectedName);
            if (i >= 0) {
                currentIndex = i;
                positionViewAtIndex(i, GridView.Contain);
            }
        }
        Component.onCompleted: Qt.callLater(locate)
        Connections {
            target: picker
            function onSelectedNameChanged() {
                grid.locate();
            }
        }
        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }
        delegate: AbstractButton {
            id: button
            required property int index
            required property string modelData
            readonly property bool marked: picker.selectedName === modelData
            width: grid.cellWidth - 3
            height: grid.cellHeight - 3
            Accessible.name: Shapes.label(modelData)
            Accessible.role: Accessible.RadioButton
            Accessible.checked: marked
            hoverEnabled: true
            onClicked: {
                grid.forceActiveFocus();
                grid.currentIndex = index;
                picker.chosen(modelData);
            }
            background: Rectangle {
                radius: Theme.smallCorner
                color: Theme.stateLayer(button.marked ? Theme.secondaryContainer : Theme.surface, Theme.textColor, button.hovered, button.down)
                border.color: Theme.primary
                border.width: button.marked || (grid.activeFocus && button.GridView.isCurrentItem) ? 2 : 0
            }
            contentItem: MaterialShape {
                implicitSize: 24
                scale: .60
                shape: MaterialShape[button.modelData]
                animationDuration: 0
                Component.onCompleted: if (button.modelData === "Custom")
                    customShape = squircle(4, 64)
                color: button.marked ? Theme.secondaryText : Theme.variant
            }
            SurfaceHint {
                owner: button
                showing: button.hovered
                label: button.Accessible.name
            }
        }
    }
}
