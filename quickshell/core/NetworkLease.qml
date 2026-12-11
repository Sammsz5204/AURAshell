import QtQuick

QtObject {
    required property bool active
    property bool held: false
    function sync() {
        if (active === held) return;
        held = active;
        NetworkRoute.consumers += held ? 1 : -1;
    }
    onActiveChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: if (held) NetworkRoute.consumers--
}
