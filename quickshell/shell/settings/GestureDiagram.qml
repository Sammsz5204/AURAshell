pragma ComponentBehavior: Bound
import QtQuick
import qs.design
import qs.core
import qs.shell.gestures
import "../../core/Geometry.js" as G
import "../../core/GesturePlan.js" as Plan

Item {
    id: desk
    required property var editor
    readonly property var output:Composition.hosts[editor.monitor]||Composition.hosts[Composition.focused]
    readonly property int sw:editor.resolution[0]||output?.screen?.width||1920
    readonly property int sh:editor.resolution[1]||output?.screen?.height||1080
    readonly property real factor:Math.min((width-20)/sw,(height-20)/sh)
    readonly property var profile:editor.composition<0?Composition.profile(editor.monitor):G.preset(editor.composition)
    readonly property bool actual:editor.composition<0 && !editor.resolution[0] && !editor.profile.zen && !!output
    readonly property var layout:editor.profile.zen?{depth:[0,0,0,0],frames:[0,0,0,0],lanes:[]}:
        actual?output.layout:G.plan(profile,editor.monitor,sw,sh,1,false,true)
    readonly property var sources:{
        if(actual)return output.sources
        const bars=[]
        for(const lane of layout.lanes){
            const e=lane.e
            const base=lane.vertical?lane.y:lane.x
            const island=lane.b.kind==="islands"
            const count=island?Math.max(1,lane.groups.length):1
            for(let i=0;i<count;i++){
                const offset=count>1?i*(lane.length*.78)/(count-1):0
                bars.push({e,kind:island?"island":"continuous",outer:lane.inset,inner:lane.inset+lane.b.size,
                    start:base+offset,end:base+offset+lane.length*(island?.22:1),painted:true})
            }
        }
        layout.frames.forEach((f,e)=>{if(f)bars.push({e,kind:"continuous",start:0,end:e%2?sh:sw,outer:0,inner:f,painted:true})})
        return bars
    }
    readonly property var result:Plan.regions(editor.profile,editor.monitor,profile.name,sw,sh)
    readonly property var regions:editor.profile.zones.map(z=>{
        const a=Plan.resolved(editor.profile,z),span=a.edge%2?sh:sw,k=a.unit==="%"?span/100:1
        return Object.assign({},a,{center:k*(a.start+a.end)/2,rect:G.box(a.edge,a.start*k,0,(a.end-a.start)*k,a.thickness,sw,sh)})
    })
    readonly property var spec:regions[editor.zi]||Plan.resolved(editor.profile,Object.assign(Plan.zone("empty"),{center:sh/2,rect:{x:sw,y:0,w:1,h:1}}))
    readonly property int edge:spec.edge
    readonly property bool sideways:edge%2===1
    readonly property var plan:Plan.plan(spec,sw,sh,layout.depth,sources)
    readonly property alias controller:motion
    readonly property real progress: !plan.stages.length?0:editor.testing ? motion.value
        : editor.tab===3 ? plan.stages.length : plan.stages.filter(s=>s.sourceIndex<=editor.si).length
    readonly property var frame:Plan.pose(plan,progress)
    GestureMotion {
        id:motion
        zone:desk.spec;plan:desk.plan
        onRequest:(n,explicitAction)=>settle(n)
    }
    onSpecChanged:motion.reset()
    Rectangle {
        id: canvas
        anchors.centerIn:parent
        width:desk.sw*desk.factor;height:desk.sh*desk.factor
        radius:10;color:Theme.base
        Repeater {
            model:desk.sources.filter(a=>a.painted)
            Rectangle {
                required property var modelData
                readonly property var s:modelData
                readonly property var b:G.box(s.e,s.start,s.outer,s.end-s.start,s.inner-s.outer,desk.sw,desk.sh)
                x:b.x*desk.factor;y:b.y*desk.factor;width:b.w*desk.factor;height:b.h*desk.factor
                radius:s.kind==="island"?8:0;color:Theme.highest
            }
        }
        Repeater {
            model:2
            Rectangle {
                required property int index
                anchors.centerIn:parent
                width:index?1:parent.width;height:index?parent.height:1
                color:Theme.outlineVariant;opacity:input.pressed?.6:.17
            }
        }
        GestureFace {
            id:surface
            visible:!!desk.editor.region && desk.progress>0
            x:desk.frame.rect.x*desk.factor;y:desk.frame.rect.y*desk.factor
            width:desk.frame.rect.w;height:desk.frame.rect.h
            scale:desk.factor;transformOrigin:Item.TopLeft
            profile:desk.frame.outline
            ink:Theme[desk.plan.stages[desk.frame.i]?.tone]||Theme.low
            caps:G.corners(desk.frame.radius,desk.plan.src?desk.edge:-1)
            GestureContent {parent:surface.slot;owner:desk;anchors.fill:parent;preview:true}
        }
        Repeater {
            model:desk.regions
            Rectangle {
                id: band
                required property var modelData
                required property int index
                readonly property var a:modelData
                readonly property bool selected:index===desk.editor.zi
                readonly property var box:input.box(a)
                x:box.x;y:box.y;width:box.w;height:box.h
                color:selected?Theme.primary:Theme.tertiary
                radius:5;opacity:!desk.result.zones.some(v=>v.id===a.id)?.32:selected?1:.64
                Text {
                    visible:parent.selected && !desk.editor.testing
                    anchors.centerIn:parent
                    anchors.horizontalCenterOffset:[0,-20,0,20][parent.a.edge]
                    anchors.verticalCenterOffset:[20,0,-20,0][parent.a.edge]
                    text:["↓","←","↑","→"][parent.a.edge];color:Theme.primary;font.pixelSize:18
                }
                Repeater {
                    model:parent.selected&&!desk.editor.testing?2:0
                    Rectangle {
                        required property int index
                        width:10;height:10;radius:5;color:Theme.primaryText
                        x:(band.a.edge%2?band.width/2:index*band.width)-5
                        y:(band.a.edge%2?index*band.height:band.height/2)-5
                    }
                }
            }
        }
        Text {
            anchors.centerIn:parent;color:Theme.variant
            font.family:Theme.sans;font.pixelSize:13
            text:desk.editor.testing?"Puxe a partir da borda":desk.editor.region?"":"Clique na borda para criar"
        }
        MouseArea {
            id:input
            anchors.fill:parent;anchors.margins:-8
            hoverEnabled:true;preventStealing:true
            property var grab:null
            function box(a) {
                const b=G.box(a.edge,a.start*(a.unit==="%"?(a.edge%2?desk.sh:desk.sw)/100:1),-4/desk.factor,
                    a.edge%2?a.rect.h:a.rect.w,Math.max(8/desk.factor,a.thickness),desk.sw,desk.sh)
                return {x:b.x*desk.factor,y:b.y*desk.factor,w:b.w*desk.factor,h:b.h*desk.factor}
            }
            function near(x,y) {
                return desk.regions.findIndex(a=>{
                    const r=box(a)
                    return x>=r.x-6&&y>=r.y-6&&x<=r.x+r.w+6&&y<=r.y+r.h+6
                })
            }
            function nearest(x,y) {
                const d=[Math.abs(y),Math.abs(canvas.width-x),Math.abs(canvas.height-y),Math.abs(x)]
                return d.indexOf(Math.min(...d))
            }
            function percent(e,x,y){
                const pos=(e%2?y/canvas.height:x/canvas.width)*100
                return G.clamp(Math.round(Math.abs(pos%25-12.5)>10.8?Math.round(pos/25)*25:pos),0,100)
            }
            onPressed:m=>{
                const x=m.x-8,y=m.y-8,i=near(x,y),e=nearest(x,y)
                if(desk.editor.testing){
                    if(!desk.plan.stages.length)return
                    if(i>=0)desk.editor.selectZone(i)
                    else if(!surface.visible||!surface.contains(surface.mapFromItem(input,m.x,m.y))){motion.settle(0);return}
                    grab={x,y};motion.begin();return
                }
                if(i<0){
                    if(Math.min(x,y,canvas.width-x,canvas.height-y)<14)desk.editor.addZone(e,percent(e,x,y))
                    return
                }
                desk.editor.selectZone(i)
                const a=desk.spec,b=box(a),axis=a.edge%2?y-b.y:x-b.x,size=a.edge%2?b.h:b.w
                grab={edge:a.edge,span:a.end-a.start,unit:a.unit,start:a.start,end:a.end,
                    side:axis<8?1:axis>size-8?2:0,offset:axis/size}
            }
            onPositionChanged:m=>{
                const x=m.x-8,y=m.y-8,i=near(x,y)
                if(desk.editor.testing){
                    if(!desk.plan.stages.length)return
                    if(pressed&&grab)motion.move(Plan.normal(desk.edge,x-grab.x,y-grab.y)/desk.factor)
                    else if(i>=0 && !motion.inside){desk.editor.selectZone(i);motion.enter(true)}
                    else if(i<0&&motion.inside&&!surface.contains(surface.mapFromItem(input,m.x,m.y)))motion.exit()
                    return
                }
                if(!grab || !pressed)return
                const e=grab.side?grab.edge:nearest(x,y)
                const max=grab.unit==="%"?100:e%2?desk.sh:desk.sw
                const t=Math.round(percent(e,x,y)*max/100),span=Math.min(max,grab.span)
                const start=grab.side===1?Math.min(grab.end-1,t):grab.side===2?grab.start:G.clamp(t-Math.round(grab.offset*span),0,max-span)
                desk.editor.patch("zone",{edge:e,start,end:grab.side===2?Math.max(start+1,t):grab.side===1?grab.end:start+span},"move")
            }
            onReleased: {
                if(desk.editor.testing && grab){
                    if(motion.value===0)motion.settle(1)
                    else motion.end(0)
                }
                grab=null;desk.editor.merge=""
            }
            onExited:if(!pressed)motion.exit()
            onCanceled:{grab=null;motion.reset()}
        }
    }
}
