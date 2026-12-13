pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import "../core/GestureOutline.js" as Outline

Item {
    id: face
    required property var profile
    required property var caps
    required property color ink
    property real blend:0
    property real wing:0
    property Item transfer:null
    property var hits:null
    property real originX:0
    property real originY:0
    readonly property var shape:profile?Outline.shape(profile,width,height,caps,blend,wing):({path:"",start:0,end:0})
    containmentMask:stencil
    readonly property alias slot:paint
    // One shape masks the ink and its contents together. No per-module layers.
    Shape {
        id: stencil
        anchors.fill:parent
        visible:false
        layer.enabled:true
        containsMode:Shape.FillContains
        preferredRendererType:Shape.CurveRenderer
        ShapePath {
            strokeWidth:-1
            fillColor:"white"
            PathSvg { path:face.shape.path }
        }
    }
    Rectangle {
        id:paint
        anchors.fill:parent
        color:face.ink
        // During Morph Engine handoff the destination keeps its normal focus
        // parent throughout. Composite its contents until the outline settles.
        ShaderEffectSource {
            anchors.fill:parent
            sourceItem:face.transfer
            hideSource:true
        }
        layer.enabled:true
        layer.effect: MultiEffect {
            maskEnabled:true
            maskSource:stencil
        }
    }
    // Reuse the small set of QRegion strips for the lifetime of this face.
    Component {id:strip;Region {}}
    property var pool:[]
    property int used:0
    readonly property var rectangles:hits && enabled && visible?Outline.runs(shape,originX,originY,wing):[]
    property bool ready:false
    function updateHit(){
        if(!ready)return
        const list=rectangles
        for(let i=0;i<list.length;i++){
            if(i===pool.length){
                const region=strip.createObject(face)
                hits.regions.push(region)
                pool.push(region)
            }
            const box=list[i],r=pool[i]
            r.x=box.x;r.y=box.y;r.width=box.w;r.height=box.h
        }
        for(let i=list.length;i<used;i++)pool[i].width=0
        used=list.length
    }
    onRectanglesChanged:updateHit()
    Component.onCompleted:{ready=true;updateHit()}
}
