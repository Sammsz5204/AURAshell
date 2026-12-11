import QtQuick

QtObject {
    required property bool active
    required property string key
    property bool held: false
    function sync() {
        if (held !== active) {
            held = active;
            LockData[key] += held ? 1 : -1;
        }
    }
    Component.onCompleted: sync()
    onActiveChanged: if (key)
        sync()
    Component.onDestruction: if (held)
        LockData[key]--
}
