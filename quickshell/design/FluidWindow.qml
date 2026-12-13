pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import "../core/Geometry.js" as G

Scope {
    id: panel
    required property string surfaceKey
    property int panelWidth: 440
    property int panelHeight: 520
    property bool requestedVisible: false
    property bool pinned: false
    property bool alignRight: false
    property color panelColor: Theme.low
    property real panelRadius: Theme.desktopCorner
    property real motionScale: 1
    property int homeX: alignRight ? sw - panelWidth - 10 : 10
    property int homeY: plan.depth[0] + 6
    property alias viewport: view
    property var screen
    property string layerName
    property bool interactive: false
    property bool holdGrab: false
    property bool grabReady: true
    property var display: null
    readonly property bool visible: !!display && display.provider === panel
    readonly property var mask: display?.hits
    readonly property var margins: ({left:location.body.x,top:location.body.y})
    readonly property var islandSlot: visible ? display.plate : null
    readonly property alias pose: body
    function dismiss() { requestedVisible = false }
    function releaseHost() {
        if (!display) return
        const layer = display
        display = null
        if (layer.provider === panel) {
            layer.provider = null
            layer.destroy()
        }
    }
    readonly property color targetInk: src?.ink || panelColor
    readonly property color ink: trip && !trip.separate
        ? Qt.alpha(Theme.mix(trip.from.ink,targetInk,blend),G.interpolate(trip.from.ink.a,targetInk.a,blend)) : targetInk
    readonly property var caps: G.corners(body.cap,connected ? edge : -1,
        trip && !trip.separate ? trip.from.caps : null, blend)
    readonly property real wing: connected ? G.interpolate(trip?.from.wing ?? 0,location.r,trip ? blend : travel) : 0
    property alias liveCorner: body.cap
    property bool replaced: false
    property var trip: null
    property real phase: 1
    property var successor: null
    property alias outgoingSlot: outgoing
    readonly property bool forwarding: !!successor && !requestedVisible && successor.trip?.source === panel && successor.blend < .54
    readonly property string handoffMode: timing.handoff || profile.motion.handoff || "auto"
    readonly property real blend: trip ? Math.min(1,G.curve(timing,phase)) : 1
    readonly property real revealContent: trip?.separate ? Math.max(0,2*phase-1) : G.clamp((blend - timing.reveal/100)/(1 - timing.reveal/100),0,1)
    readonly property bool sameJoin: !!trip && joined && G.sameParent(trip.from.anchor,src) && G.sameParent(trip.to.anchor,src)
    readonly property bool connected: joined && (!trip || (!trip.separate && sameJoin))
    readonly property bool travelling: !!trip
    // Host coordinates stay fixed throughout a chain. Compact incidental
    // overlays have no travel across the desktop.
    readonly property var envelope: display?.compact ? location.bounds : {x:0,y:0,w:sw,h:sh}
    readonly property var drawn: trip?.separate ? (phase < .5 ? trip.from.rect : trip.to.rect)
        : trip ? G.rectAt(trip.start,trip.to.rect,
        G.clamp((blend-trip.offset)/Math.max(.001,1-trip.offset),0,1)) : location.body
    readonly property bool outgoingContent: !!trip && (trip.separate ? phase<.5 : blend<.54) && !trip.source
    function snapshot() {
        const rect = {x:envelope.x+body.x,y:envelope.y+body.y,w:body.width,h:body.height}
        return {rect, key:surfaceKey, output:screen?.name, anchor:connected || location.island ? src : null,
                cap:body.cap, ink, caps, wing, mode:handoffMode, pinned, opacity:body.opacity,
                viewW:view.width, viewH:view.height, content:view.opacity, edge}
    }
    function destination() {
        return {rect:location.body, key:surfaceKey, output:screen?.name, anchor:src, pinned}
    }
    function transformFrom(from, other = null, explicit = false) {
        if (!from || !showingSurface || !duration || !spatial || from.output !== screen?.name) return false
        const to = destination()
        const separate = !G.canMorph(from,to,handoffMode,!other || explicit)
        if (other && from.content < 0.01 && from.rect.w < 2) return false
        if (other && separate) return false
        flight.stop()
        opening.stop()
        body.reveal = 1
        phase = 0
        trip = {from,to,source:other,separate,start:from.rect,offset:0}
        if (other) {
            other.successor = panel
            const carrier = other.display
            if (other.surfaceKey === "gesture") carrier.compact = false
            other.display = null
            other.replaced = true
            display = carrier
            carrier.provider = panel
            other.abandon()
        }
        flight.restart()
        return true
    }
    function abandon() {
        opening.stop()
        settle()
        body.reveal = 0
    }
    function settle() {
        flight.stop()
        trip = null
        phase = 1
    }
    NumberAnimation {
        id: flight
        target: panel
        property: "phase"
        to: 1
        duration: panel.duration
        onFinished: panel.settle()
    }
    // Retarget a live edit from what is actually painted, including interruptions.
    onLocationChanged: if (trip && showingSurface) Qt.callLater(recheck)
    function recheck() {
        if (!trip || !showingSurface) return
        const a=trip.to.rect, b=location.body
        if (a.x===b.x && a.y===b.y && a.w===b.w && a.h===b.h) return
        // Changing content (album art, status rows) can settle several times
        // during one flight. Retarget the remainder without resetting the fade.

        const now = snapshot().rect
        trip = Object.assign({},trip,{start:now,offset:blend,to:destination()})
    }
    onDurationChanged: if (!duration && (trip || opening.running)) {
        settle()
        animateReveal(showingSurface ? 1 : 0)
    }
    onShowingSurfaceChanged: {
        if (showingSurface) {
            const reverse = trip && !replaced ? snapshot() : null
            replaced = false
            successor = null
            if (reverse && !transformFrom(reverse)) settle()
            if (!reverse && !display) Composition.arrive(panel)
            if (!display && host) display = host.createHost(panel)
            if (!display) Qt.callLater(ensureHost)
            if (!trip) animateReveal(1)
        } else if (trip) {
            // Freeze the last painted pose. The ordinary exit timeline contracts it.
            flight.stop()
            if (!allowed || !duration) settle()
            animateReveal(0)
        } else animateReveal(0)
    }
    function ensureHost() {
        if (showingSurface && host && !display) display = host.createHost(panel)
    }
    onHostChanged: if (showingSurface) Qt.callLater(ensureHost)
    function animateReveal(goal) {
        if (!goal && Composition.offered(panel)) {
            flight.stop()
            opening.stop()
            return
        }
        opening.stop()
        const ms = Math.round(duration * Math.abs(goal-body.reveal) * (goal ? 1 : timing.collapse/100))
        if (!ms) {
            body.reveal = goal
            if (!goal) Qt.callLater(releaseClosed)
        }
        else {
            opening.to = goal
            opening.duration = ms
            opening.start()
        }
    }
    function releaseClosed() {
        if (!showingSurface && !body.reveal && !Composition.offered(panel)) releaseHost()
    }
    readonly property int sw: screen?.width || 1
    readonly property int sh: screen?.height || 1
    readonly property var host: Composition.hosts[screen?.name] || null
    readonly property var profile: host?.profile || Composition.classic
    readonly property var plan: host?.layout || {
        depth: [0, 0, 0, 0]
    }
    readonly property var config: profile.popups[surfaceKey] || G.popup(surfaceKey)
    readonly property bool allowed: config.style !== "off" && !Notices.locked
    readonly property bool showingSurface: requestedVisible && allowed
    readonly property bool mounted: allowed && (showingSurface || body.reveal > 0 || forwarding)
    readonly property var location: G.place(config, sw, sh, panelWidth, panelHeight, homeX, homeY, plan, mounted ? host?.sources || [] : [], mounted ? Composition.occupied(panel) : [])
    readonly property real localX: location.bounds.x-envelope.x
    readonly property real localY: location.bounds.y-envelope.y
    readonly property var src: location.source
    readonly property int edge: location.e
    readonly property var timing: config.motion || src?.motions?.[config.anchor] || profile.motion
    readonly property bool spatial: timing.shape && config.style !== "fade" && config.style !== "popup"
    readonly property bool joined: !!src && !location.island
    readonly property bool sideways: edge % 2 === 1
    readonly property real eased: G.curve(timing, body.reveal)
    readonly property real progress: Math.min(1, eased)
    readonly property real travel: spatial ? progress : 1
    readonly property real startLength: location.island ? src.end-src.start : Math.min(76,sideways ? location.body.h : location.body.w)
    readonly property real startDepth: location.island ? src.inner-src.outer : 0
    readonly property real initial: location.island ? src.start - (sideways ? location.bounds.y : location.bounds.x) : location.r + ((sideways ? location.body.h : location.body.w) - startLength)*timing.origin/100
    readonly property real lengthNow: G.interpolate(startLength, sideways ? location.body.h : location.body.w, travel)
    readonly property real depthNow: G.interpolate(startDepth, sideways ? location.body.w : location.body.h, travel)
    readonly property real along: G.interpolate(initial, location.r, travel)
    readonly property int duration: !Motion.allowed(surfaceKey === "banners" ? "notifications" : "panels") || config.style === "instant" || !allowed ? 0 : Motion.duration(timing.duration * motionScale)
    onMountedChanged: {
        Composition.own(panel, mounted)
    }
    Component.onDestruction: { Composition.forget(panel); Composition.own(panel, false); releaseHost() }
    Item {
        id: body
        property real reveal: 0
        onRevealChanged: if (!reveal && !panel.showingSurface) { panel.settle(); Qt.callLater(panel.releaseClosed) }
        NumberAnimation {
            id: opening
            target: body
            property: "reveal"
            easing.type: Easing.Linear
        }
        readonly property bool anchored: !!panel.src || panel.config.style === "slide"
        readonly property real t: panel.config.style === "popup" || panel.config.style === "fade" ? 1 : panel.travel
        readonly property real value: anchored ? panel.depthNow : 0
        readonly property real normalCap: G.interpolate(panel.location.island ? panel.src.cap : 8, panel.panelRadius * (1+Math.max(0,panel.eased-1)),1-(1-t)*panel.timing.corner/100)
        readonly property int cap: Math.min(width/2,height/2,Math.round(panel.trip && !panel.trip.separate ? G.interpolate(panel.trip.from.cap,normalCap,panel.blend) : normalCap))
        readonly property bool moving: panel.travelling
        readonly property real shrink: panel.showingSurface ? 1 : .89+.11*t
        width: moving ? panel.drawn.w*shrink : anchored ? (panel.sideways ? value : panel.lengthNow) : panel.location.body.w*(.92+.08*t)
        height: moving ? panel.drawn.h*shrink : anchored ? (panel.sideways ? panel.lengthNow : value) : panel.location.body.h*(.89+.11*t)
        x: moving ? panel.drawn.x-panel.envelope.x + (panel.drawn.w-width)*(panel.edge===1 ? 1 : panel.edge===3 ? 0 : .5)
            : panel.localX + (anchored ? (panel.sideways ? (panel.edge===1 ? panel.location.bounds.w-width : 0) : panel.along)
            : (panel.location.bounds.w-width)*(panel.edge===1 ? 1 : panel.edge===3 ? 0 : panel.timing.origin/100))
        y: moving ? panel.drawn.y-panel.envelope.y + (panel.drawn.h-height)*(panel.edge===2 ? 1 : panel.edge===0 ? 0 : .5)
            : panel.localY + (anchored ? (panel.sideways ? panel.along : (panel.edge===2 ? panel.location.bounds.h-height : 0))
            : (panel.location.bounds.h-height)*(panel.edge===2 ? 1 : panel.sideways ? panel.timing.origin/100 : 0))
        opacity: panel.trip ? reveal*(panel.trip.separate ? Math.abs(2*panel.phase-1) : G.interpolate(panel.trip.from.opacity,1,panel.blend)) : panel.src && panel.spatial ? 1 : Math.min(1,reveal*100/panel.timing.opacity)
        enabled: panel.showingSurface
    }
    FocusScope {
        id: parentSlot
        parent: panel.display?.slot || null
        anchors.fill: parent
        visible: panel.visible
        focus: panel.showingSurface
        Item {
            id: outgoing
            enabled: false
            visible: opacity > 0
            width: panel.trip?.from.viewW || 1
            height: panel.trip?.from.viewH || 1
            anchors.centerIn: parent
            scale: Math.min(1,body.width/width,body.height/height)
            opacity: panel.trip?.separate ? (panel.phase<.5 ? 1 : 0) : panel.trip ? Math.max(0,1-panel.blend/.54)*panel.trip.from.content : 0
        }
        FocusScope {
            id: view
            parent: panel.forwarding ? panel.successor.outgoingSlot : parentSlot
            enabled: panel.showingSurface && opacity > .05
            width: panel.location.body.w
            height: panel.location.body.h
            anchors.centerIn: parent
            opacity: panel.forwarding ? 1 : panel.trip ? panel.revealContent : Math.max(0, Math.min(1, (panel.progress - panel.timing.reveal / 100) / (1 - panel.timing.reveal / 100)))
            scale: panel.forwarding ? 1 : Math.min(1, body.width / Math.max(1, width), body.height / Math.max(1, height)) * (1 - Math.max(0, panel.eased - 1) * .1)
            anchors.verticalCenterOffset: panel.trip ? (1-panel.blend)*Motion.panelTravel : 0
            focus: true
        }
    }
}
