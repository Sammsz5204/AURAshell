pragma ComponentBehavior: Bound
import qs.core
import QtQuick
import M3Shapes

Item {
    id: frame
    required property var style
    property bool outline: false
    property color tone: Theme.primaryContainer
    property real fillOpacity: 1
    property real contentAspect: 1
    property bool reduced: Motion.reduced
    readonly property bool nativeShape: !["none", "rectangle", "legacy"].includes(style.name)
    readonly property string displayed: nativeLoader.item?.shownName || style.name
    readonly property var profile: nativeShape ? ShapeGeometry.fit(displayed, style.angle, contentAspect) : null
    readonly property real turn: (style.name === "none" ? 0 : style.angle) * Math.PI / 180
    readonly property real cs: Math.abs(Math.cos(turn))
    readonly property real sn: Math.abs(Math.sin(turn))
    readonly property real fraction: style.size / 100
    readonly property var previous: moving && nativeLoader.item.previousName ? ShapeGeometry.fit(nativeLoader.item.previousName, style.angle, contentAspect) : profile
    readonly property real unit: profile ? fraction * Math.min(width / Math.max(profile.bx, previous?.bx || 0), height / Math.max(profile.by, previous?.by || 0)) : 0
    readonly property real commonRadius: Math.min(profile?.radius || 0, previous?.radius || 0)
    readonly property real duringHeight: 2 * commonRadius / Math.sqrt(1 + contentAspect * contentAspect)
    readonly property real rectFit: fraction * Math.min(width / Math.max(1, width * cs + height * sn), height / Math.max(1, width * sn + height * cs))
    readonly property real insetFactor: 1 - style.padding / 100 * 2
    readonly property real corner: Math.min(Theme.desktopCorner, width * rectFit * .14, height * rectFit * .14)
    readonly property real cornerInset: style.name === "rectangle" ? .32 * corner : 0
    readonly property real rectContentFit: Math.max(0, Math.min((width * rectFit - 2 * cornerInset) / Math.max(1, width * cs + height * sn), (height * rectFit - 2 * cornerInset) / Math.max(1, width * sn + height * cs)))
    readonly property bool moving: nativeLoader.item?.inTransition ?? false
    readonly property real safeWidth: insetFactor * (profile ? (moving ? Math.min(profile.w, duringHeight * contentAspect) : profile.w) * unit : width * rectContentFit)
    readonly property real safeHeight: insetFactor * (profile ? (moving ? Math.min(profile.h, duringHeight) : profile.h) * unit : height * rectContentFit)
    readonly property real dialRadius: insetFactor * (profile ? (moving ? commonRadius : profile.radius) * unit : Math.min(safeWidth, safeHeight) / 2)
    // Ray length in upright widget coordinates. Used for date and dial placement.
    function edge(degrees) {
        if (!profile || moving)
            return dialRadius;
        const index = Math.round(((degrees - style.angle) % 360 + 360) % 360 / 2) % 180;
        return profile.rays[index] * unit * insetFactor;
    }
    Rectangle {
        visible: frame.style.name === "rectangle"
        anchors.centerIn: parent
        width: frame.width * frame.rectFit
        height: frame.height * frame.rectFit
        rotation: frame.style.angle
        radius: frame.corner
        border.width:frame.outline ? 2 : 0
        border.color:Theme.outline
        color: frame.tone
        opacity: frame.fillOpacity
    }
    Loader {
        id: nativeLoader
        anchors.centerIn: parent
        active: frame.nativeShape
        width: 256
        height: 256
        scale: frame.unit / 256
        rotation: frame.style.angle
        opacity: frame.fillOpacity
        sourceComponent: MaterialShape {
            id: shapeItem
            property bool initialized: false
            property string previousName: ""
            property string shownName: ""
            readonly property bool inTransition: travel.running
            readonly property bool animate: !frame.reduced && frame.style.morph
            readonly property int requested: MaterialShape[frame.style.name] ?? MaterialShape.Circle

            // Supply both native endpoints in a batch. The Qt animation driver runs only
            // during a transition. A rapid second choice starts from the settled endpoint.
            function select() {
                if (!initialized || !frame.nativeShape)
                    return;
                if (travel.running) {
                    if (animate)
                        return;
                    travel.stop();
                    morphProgress = 1;
                }
                if (shownName === frame.style.name)
                    return;
                if (requested === MaterialShape.Custom && !customShape.valid)
                    customShape = ShapeGeometry.profile("Custom").probe.customShape;
                previousName = shownName;
                shownName = frame.style.name;
                beginBatchUpdate();
                fromShape = previousName && animate ? MaterialShape[previousName] : requested;
                toShape = requested;
                endBatchUpdate();
                if (previousName && animate)
                    travel.restart();
                else
                    morphProgress = 1;
            }
            onRequestedChanged: Qt.callLater(select)
            onAnimateChanged: if (initialized)
                Qt.callLater(select)
            NumberAnimation {
                id: travel
                target: shapeItem
                property: "morphProgress"
                from: 0
                to: 1
                duration: Motion.effectsDefault
                easing.type: Easing.InOutCubic
                onFinished: Qt.callLater(shapeItem.select)
            }
            Component.onCompleted: {
                initialized = true;
                select();
            }
            strokeWidth:frame.outline ? 2 / Math.max(.01,nativeLoader.scale) : 0
            strokeColor:Theme.outline
            color: frame.tone
        }
    }
}
