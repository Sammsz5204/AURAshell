pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property bool present: !(Utilities.shot && Utilities.output===modelData.name && Utilities.prefs.previewPosition===Notices.prefs.position) && !Notices.locked && !Notices.centerOpen && (Quickshell.screens.length === 1 || (Hyprland.focusedMonitor?.name || Quickshell.screens[0]?.name) === screen.name)
    readonly property var keys: present ? Notices.banners.slice(0, Notices.prefs.maximum) : []
    ListModel {
        id: rows
    }
    function sync() {
        for (let i = rows.count - 1; i >= 0; i--)
            if (!keys.includes(rows.get(i).noticeKey))
                rows.remove(i);
        for (let i = 0; i < keys.length; i++) {
            let j = i;
            while (j < rows.count && rows.get(j).noticeKey !== keys[i])
                j++;
            if (j === rows.count)
                rows.insert(i, {
                    noticeKey: keys[i]
                });
            else if (j !== i)
                rows.move(j, i, 1);
        }
    }
    onKeysChanged: if (keys.length || !visible || Motion.reduced || !Notices.prefs.animation)
        sync()
    Component.onCompleted: sync()
    readonly property int position: Notices.prefs.position
    implicitWidth: Math.min(368, screen.width - 20)
    implicitHeight: Math.min(screen.height - 70, Math.max(1, list.contentHeight))
    visible: present && (keys.length > 0 || (rows.count > 0 && list.opacity > 0))
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors.top: position < 2
    anchors.bottom: position >= 2
    anchors.right: position % 2 === 0
    anchors.left: position % 2 === 1
    margins.top: 54
    margins.bottom: 12
    margins.left: 10
    margins.right: 10
    WlrLayershell.namespace: "aura-notice-banners"
    WlrLayershell.layer: WlrLayer.Overlay
    mask:Region {item:win.keys.length ? list : null}
    ListView {
        id: list
        anchors.fill: parent
        clip: true
        spacing: 4
        model: rows
        opacity: win.keys.length ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Motion.allowed("notifications") && Notices.prefs.animation > 0 ? Motion.effectsFast : 0
            }
        }
        onOpacityChanged: if (!opacity && !win.keys.length)
            win.sync()
        delegate: NoticeCard {
            required property string noticeKey
            property var snapshot: Notices.records.find(r => r.key === noticeKey)
            property var lastRecord: ({
                    key: "",
                    app: "",
                    title: "",
                    stamp: 0
                })
            onSnapshotChanged: if (snapshot)
                lastRecord = snapshot
            Timer {interval:Math.max(1,Notices.prefs.seconds)*1000;running:!!parent.snapshot?.recordingFile && Notices.hoveredKey!==parent.noticeKey;onTriggered:{Notices.hide(parent.noticeKey);Notices.trim()}}
            record: snapshot || lastRecord
            banner: true
            width: list.width
        }
        add: Transition {
            enabled: Motion.allowed("notifications") && Notices.prefs.animation > 0
            ParallelAnimation {
                NumberAnimation {
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Motion.effectsFast
                }
                NumberAnimation {
                    property: "x"
                    from: win.anchors.right ? 16 : -16
                    to: 0
                    duration: Motion.effectsDefault * Notices.prefs.animation / 100
                    easing.type: Easing.OutCubic
                }
            }
        }
        remove: Transition {
            enabled: Motion.allowed("notifications") && Notices.prefs.animation > 0
            NumberAnimation {
                property: "opacity"
                to: 0
                duration: Motion.effectsFast
            }
        }
        displaced: Transition {
            enabled: Motion.allowed("notifications")
            NumberAnimation {
                property: "y"
                duration: Motion.effectsFast
                easing.type: Easing.OutCubic
            }
        }
    }
}
