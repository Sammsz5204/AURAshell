import QtQuick

QtObject {
    id: watch
    required property bool active
    property bool ready: false
    property bool held: false
    function update() {
        if (!ready || held === active)
            return;
        held = active;
        MediaSession.observers += held ? 1 : -1;
    }
    Component.onCompleted: {
        ready = true;
        update();
    }
    onActiveChanged: update()
    Component.onDestruction: if (held)
        MediaSession.observers--
}
