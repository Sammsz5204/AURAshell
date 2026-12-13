pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core
import qs.design
import "../../core/Drafts.js" as Drafts
import "../../core/GesturePlan.js" as Plan
import "../../core/GestureOsd.js" as Osd
import "../../core/GestureModules.js" as Modules
import "../../core/Geometry.js" as G

ColumnLayout {
    id: editor
    property var draft:Drafts.take("gestures")||Gestures.data
    readonly property bool dirty:!Drafts.equal(draft,Gestures.data)
    readonly property var profile:draft.profiles[draft.active]
    readonly property var region:profile.zones[zi]||null
    readonly property var stepData:region?.stages[si]||null
    readonly property var moduleData:stepData?.items[mi]||null
    readonly property var zone:Plan.resolved(profile,region||{})
    readonly property var stage:Object.assign({},Plan.stageKeys,{order:zone.order,distance:zone.distance,threshold:zone.threshold,release:zone.release},stepData||{})
    readonly property var moduleSpec:Object.assign({},Plan.itemKeys,{rim:stage.padding},moduleData||{})
    readonly property var outputs:Quickshell.screens.map(s=>s.name)
    readonly property var compositions:Composition.data.profiles.map(p=>p.name)
    readonly property var sizes:[[0,0],[1280,720],[1920,1080],[2560,1440],[1080,1920]]
    readonly property var resolution:sizes[sizeIndex]
    property string monitor:Composition.focused
    property int composition:-1
    property int sizeIndex:0
    property int zi:0
    property int si:0
    property int mi:0
    property int tab:0
    property int bi:2
    readonly property var buttons:Osd.buttons(moduleData)
    readonly property var button:Object.assign({show:true},Osd.defaults,buttons[bi])
    onTabChanged:if(tab===5 && region && moduleData?.id!=="session"){
        const i=region.stages.findIndex(s=>s.items.some(m=>m.id==="session"))
        if(i>=0){selectStage(i);mi=region.stages[i].items.findIndex(m=>m.id==="session")}
    }
    onDraftChanged:if(tab===5)Gestures.trial=Drafts.equal(draft,Gestures.data)?null:draft
    function moveButton(delta){
        const list=copy(buttons),to=bi+delta
        list.splice(to,0,list.splice(bi,1)[0])
        set("item","buttons",list)
        bi=to
    }
    function chooseImage(uri){
        if(!Osd.localImage(uri)){status="Escolha uma imagem local compatível";return}
        if(moduleData?.id==="session" && button.id==="image")patch("button",{source:uri,show:true})
    }
    property bool testing:false
    property bool globalMotion:false
    property var past:[]
    property var future:[]
    property string merge:""
    property string status:""
    readonly property bool narrow:width<760
    readonly property var orders:["Inserir atrás · empurrar","Adicionar à frente","Substituir"]
    readonly property var sides:["↓  Topo","←  Direita","↑  Base","→  Esquerda"]
    spacing:10
    Component.onDestruction:{
        if(dirty)Drafts.keep("gestures",draft)
        Gestures.trial=null
    }
    function selectZone(i){if(zi!==i){zi=i;si=mi=0}}
    function selectStage(i){si=i;mi=0}
    function copy(v){return JSON.parse(JSON.stringify(v))}
    function current(d,level) {
        const p=d.profiles[d.active],z=p.zones[zi],s=z?.stages[si]
        const m=s?.items[mi]
        return ({data:d,profile:p,defaults:p.defaults,zone:z,stage:s,item:m,button:m?.buttons?.[bi]})[level]
    }
    function fix(){
        zi=Math.max(0,Math.min(zi,profile.zones.length-1))
        si=Math.max(0,Math.min(si,(region?.stages.length||1)-1))
        mi=Math.max(0,Math.min(mi,(stepData?.items.length||1)-1))
    }
    function record(d,group="") {
        try { Plan.validate(d) } catch(e){status=String(e);return false}
        if(Drafts.equal(d,draft))return false
        if(!group||group!==merge)past=past.slice(-31).concat([draft])
        merge=group;future=[];status=""
        draft=d;fix()
        return true
    }
    function patch(level,values,group=""){
        const d=copy(draft)
        if(level==="button")current(d,"item").buttons=copy(buttons)
        const target=current(d,level)
        if(!target)return
        for(const k of Object.keys(values)){
            if(values[k]===undefined)delete target[k]
            else target[k]=values[k]
        }
        record(d,group)
    }
    function set(level,key,v,group=""){patch(level,{[key]:v},group)}
    function undo(back=true){
        if(back?past.length:future.length){
            const stack=back?past:future
            if(back){future=future.concat([draft]);past=past.slice(0,-1)}
            else{past=past.concat([draft]);future=future.slice(0,-1)}
            draft=stack[stack.length-1];merge="";fix()
        }
    }
    function label(prefix,list,k){
        let n=1
        while(list.some(a=>a[k]===prefix+" "+n))n++
        return prefix+" "+n
    }
    function addProfile(p){
        const d=copy(draft),next=copy(p)
        if(d.profiles.some(a=>a.name===next.name))next.name=label(next.name.slice(0,58),d.profiles,"name")
        d.active=d.profiles.push(next)-1
        if(record(d))zi=si=mi=0
    }
    function addZone(edge=1,center=50,duplicate=false){
        const zones=copy(profile.zones)
        const a=duplicate?copy(region):Plan.zone("",edge,G.clamp(center-10,0,80),G.clamp(center-10,0,80)+20)
        a.id=label("Borda",zones,"id")
        zones.push(a)
        set("profile","zones",zones)
        selectZone(profile.zones.length-1)
    }
    function modify(list,from,to,op){
        const stages=list==="stages",a=copy(stages?region.stages:stepData.items)
        if(op==="add")a.push(stages?Plan.stage(to):Plan.item(to))
        else if(op==="delete")a.splice(from,1)
        else if(op==="copy")a.splice(from+1,0,copy(a[from]))
        else a.splice(to,0,a.splice(from,1)[0])
        const i=op==="add"?a.length-1:op==="delete"?Math.max(0,from-1):op==="copy"?from+1:to
        if(stages){set("zone","stages",a);selectStage(Math.min(i,region.stages.length-1))}
        else{patch("stage",{items:a,autoOpen:false});mi=Math.min(i,stepData.items.length-1)}
    }
    function cancel(){
        Gestures.trial=null;draft=Gestures.data;past=[];future=[];merge="";status="";fix()
    }
    function apply(save){
        if(save)Gestures.save(draft)
        else{Gestures.trial=draft;status="Teste ativo até fechar ou cancelar"}
    }
    Connections {
        target:Gestures
        function onCompleted(ok){editor.status=Gestures.message}
    }
    FileView {
        id:exchange
        path:Quickshell.stateDir+"/aura-gestures.json"
        atomicWrites:true;printErrors:false
        property bool reading:false
        onLoaded:if(reading){
            reading=false
            try {
                if(text().length>262144)throw Error("Arquivo grande demais")
                const v=JSON.parse(text())
                Plan.validate(v)
                editor.addProfile(v.profiles[v.active])
            } catch(e){editor.status=String(e)}
        }
        onLoadFailed:if(reading){reading=false;editor.status="Arquivo ausente"}
        onSaved:editor.status="Exportado · "+path
        onSaveFailed:editor.status="Falha ao exportar"
    }
    function effective(level,k){
        if(level==="defaults")return profile.defaults[k]??Plan.defaults[k]
        if(level==="item"&&k==="spacing")return moduleSpec.spacing??(mi>0?stage.gap:zone.stackGap)
        return ({zone,stage,item:moduleSpec,profile,button})[level]?.[k]
    }
    component Caption:Text {
        font.family:Theme.sans;font.pixelSize:13
        color:Theme.variant;elide:Text.ElideRight
    }
    component Head:Caption {
        Layout.fillWidth:true;color:Theme.textColor;font.pixelSize:17;font.weight:600
    }
    component Field:RowLayout {
        id:field
        required property string title
        required property string key
        property string level:"zone"
        property var options:Plan.choices[key]||[]
        property var names:options
        property var val:editor.effective(level,key)
        property bool resettable:true
        readonly property var limits:(level==="button"?Osd.limits[key]:Plan.bounds[key])||[0,100]
        property real upper:limits[1]
        Layout.fillWidth:true
        spacing:6
        Caption {Layout.preferredWidth:editor.narrow?114:150;text:field.title}
        TypeSelector {
            visible:field.options.length>0
            Layout.fillWidth:true;Layout.minimumWidth:0
            model:field.names
            currentIndex:field.options.indexOf(field.val)
            onActivated:i=>editor.set(field.level,field.key,field.options[i])
        }
        AuraSlider {
            visible:!field.options.length
            Layout.fillWidth:true;Layout.minimumWidth:0;Layout.preferredHeight:30
            style:AuraSlider.Thin
            from:field.limits[0];to:field.upper;step:1
            name:field.title;value:visible?Number(field.val||0):0
            format:n=>String(Math.round(n))
            onAdjusted:n=>editor.set(field.level,field.key,Math.round(n),field.level+field.key)
            onGestureEnded:editor.merge=""
        }
        Caption {visible:!field.options.length;Layout.preferredWidth:42;text:String(field.val??"");color:Theme.primary}
        IconButton {
            visible:field.resettable
            glyph:"󰑐";hint:"Herdar · "+field.title
            enabled:editor.current(editor.draft,field.level)?.[field.key]!==undefined
            onClicked:editor.set(field.level,field.key,undefined)
        }
    }
    component Flag:SettingSwitch {
        required property string key
        property string level:"zone"
        Layout.fillWidth:true
        checked:!!editor.effective(level,key)
        onToggled:editor.set(level,key,checked)
    }
    component Entry:TextField {
        Layout.fillWidth:true;Layout.minimumWidth:0
        color:Theme.textColor;font.family:Theme.sans;font.pixelSize:14
        placeholderTextColor:Theme.variant
        background:Rectangle {radius:14;color:Theme.surface;border.width:parent.activeFocus?2:0;border.color:Theme.primary}
    }
    RowLayout {
        Layout.fillWidth:true
        Head {text:"Gesture Studio";font.pixelSize:21;visible:!editor.narrow}
        TypeSelector {
            Layout.fillWidth:editor.narrow;Layout.preferredWidth:205
            model:editor.draft.profiles.map(p=>p.name)
            currentIndex:editor.draft.active
            onActivated:i=>{editor.set("data","active",i);editor.zi=editor.si=editor.mi=0}
        }
        IconButton {glyph:"󰑖";hint:"Desfazer";enabled:editor.past.length>0;onClicked:editor.undo()}
        IconButton {glyph:"󰑗";hint:"Refazer";enabled:editor.future.length>0;onClicked:editor.undo(false)}
        ChoiceButton {text:editor.draft.enabled?"Ativo":"Desativado";chosen:editor.draft.enabled;onClicked:editor.set("data","enabled",!editor.draft.enabled)}
    }
    GridLayout {
        Layout.fillWidth:true;Layout.fillHeight:true;columns:editor.narrow?1:2;columnSpacing:18
        ColumnLayout {
            Layout.fillWidth:true;Layout.preferredWidth:460;Layout.minimumWidth:0
            Layout.fillHeight:!editor.narrow;Layout.alignment:Qt.AlignTop
            RowLayout {
                Layout.fillWidth:true
                TypeSelector {Layout.fillWidth:true;Layout.minimumWidth:0;model:editor.outputs;currentIndex:editor.outputs.indexOf(editor.monitor);onActivated:i=>editor.monitor=editor.outputs[i]}
                TypeSelector {Layout.fillWidth:true;Layout.minimumWidth:0;model:["Atual","1280 × 720","1920 × 1080","2560 × 1440","1080 × 1920"];currentIndex:editor.sizeIndex;onActivated:i=>editor.sizeIndex=i}
                TypeSelector {Layout.fillWidth:true;Layout.minimumWidth:0;model:["Composição",...Composition.catalog.presets];currentIndex:editor.composition+1;onActivated:i=>editor.composition=i-1}
            }
            Rectangle {
                Layout.fillWidth:true;Layout.preferredHeight:editor.narrow?136:Math.min(300,editor.height*.41)
                radius:24;color:Theme.surface
                GestureDiagram {id:diagram;anchors.fill:parent;anchors.margins:5;editor:editor}
            }
            RowLayout {
                Layout.fillWidth:true
                ChoiceButton {text:"Editar";first:true;last:false;chosen:!editor.testing;onClicked:editor.testing=false}
                ChoiceButton {text:"Simular";first:false;chosen:editor.testing;onClicked:{diagram.controller.reset();editor.testing=true}}
                Caption {Layout.fillWidth:true;horizontalAlignment:Text.AlignRight;text:editor.testing?"Etapa "+diagram.progress.toFixed(2)+" / "+diagram.plan.stages.length:diagram.sw+" × "+diagram.sh}
                IconButton {glyph:"󰐕";hint:"Nova região";onClicked:editor.addZone()}
            }
            Caption {
                Layout.fillWidth:true
                wrapMode:Text.Wrap
                color:diagram.result.warnings.length?Theme.warning:Theme.variant
                text:diagram.result.warnings.join(" · ")||(editor.testing?"Passe na borda e puxe · prévia sem ações":"Arraste a faixa ou as pontas · clique numa borda para criar")
                maximumLineCount:2
            }
            ListView {
                visible:!editor.narrow
                Layout.fillWidth:true;Layout.fillHeight:true
                clip:true;spacing:4;model:editor.profile.zones
                delegate:ChoiceButton {
                    required property var modelData
                    required property int index
                    width:ListView.view.width;clip:true
                    chosen:index===editor.zi
                    text:editor.sides[modelData.edge??1]+"    "+modelData.id+"   ·   "+modelData.stages.length+" etapas"
                    onClicked:editor.selectZone(index)
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth:true;Layout.fillHeight:true;Layout.preferredWidth:477;Layout.minimumWidth:0
            RowLayout {
                Layout.fillWidth:true;spacing:2
                Repeater {
                    model:["Região","Etapas","Módulos","Gesto","Perfil","OSD"]
                    ChoiceButton {
                        required property int index
                        required property string modelData
                        Layout.fillWidth:true;Layout.minimumWidth:0;clip:true
                        first:index===0;last:index===5
                        text:modelData;chosen:editor.tab===index
                        onClicked:{editor.tab=index;scroll.contentY=0}
                    }
                }
            }
            Flickable {
                id:scroll
                Layout.fillWidth:true;Layout.fillHeight:true
                clip:true;contentHeight:body.height+12
                boundsBehavior:Flickable.StopAtBounds
                ScrollBar.vertical:ScrollBar {}
                Loader {
                    id:body
                    width:scroll.width-12
                    sourceComponent:editor.tab===4||!editor.region?profiles:editor.tab===5?osdPage:[regionPage,stages,modules,gestures][editor.tab]
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth:true
        Caption {Layout.fillWidth:true;text:editor.status||(editor.dirty?"Alterações pendentes":Gestures.message||"Salvo");color:Theme.primary}
        ChoiceButton {text:"Cancelar";onClicked:editor.cancel()}
        ChoiceButton {text:"Aplicar";enabled:editor.dirty;onClicked:editor.apply(false)}
        ChoiceButton {text:"Salvar";chosen:true;enabled:editor.dirty&&!Gestures.pending;onClicked:editor.apply(true)}
    }
    Component {
        id:regionPage
        ColumnLayout {
            spacing:8
            RowLayout {
                TypeSelector {
                    Layout.fillWidth:true;model:editor.profile.zones.map(a=>a.id);currentIndex:editor.zi
                    onActivated:i=>editor.selectZone(i)
                }
                IconButton {hint:"Duplicar região";glyph:"󰆏";onClicked:editor.addZone(1,50,true)}
                IconButton {hint:"Restaurar região";glyph:"󰑐";onClicked:{
                    const list=editor.copy(editor.profile.zones)
                    list[editor.zi]=Plan.zone(editor.zone.id)
                    editor.set("profile","zones",list);editor.selectStage(0)
                }}
                IconButton {hint:"Excluir região";glyph:"󰆴";onClicked:editor.set("profile","zones",editor.profile.zones.filter((a,i)=>i!==editor.zi))}
            }
            Entry {text:editor.zone.id||"";maximumLength:48;onEditingFinished:if(text.trim())editor.set("zone","id",text.trim())}
            RowLayout {
                Flag {text:"Ativa";key:"enabled"}
                Flag {text:"Alça";key:"handle"}
            }
            Field {title:"Borda";key:"edge";options:[0,1,2,3];names:editor.sides;resettable:false}
            Field {title:"Monitor";key:"output";options:["",...editor.outputs];names:["Todos",...editor.outputs]}
            Field {title:"Composição";key:"composition";options:["",...editor.compositions];names:["Todas",...editor.compositions]}
            Field {title:"Prioridade";key:"priority"}
            ChoiceButton {
                text:"Posição em "+editor.zone.unit+"  ·  converter"
                onClicked:{
                    const px=editor.zone.unit==="px",span=editor.zone.edge%2?diagram.sh:diagram.sw
                    const k=px?100/span:span/100,end=Math.min(px?100:span,Math.max(1,Math.round(editor.zone.end*k)))
                    editor.patch("zone",{unit:px?"%":"px",start:Math.min(end-1,Math.round(editor.zone.start*k)),end})
                }
            }
            Field {title:"Início";key:"start";upper:editor.zone.end-1;resettable:false}
            Field {title:"Fim";key:"end";upper:editor.zone.unit==="%"?100:editor.zone.edge%2?diagram.sh:diagram.sw;resettable:false}
            Field {title:"Espessura · px";key:"thickness"}
            Field {title:"Expansão";key:"order";names:editor.orders}
            Flag {text:"Unir à barra ou moldura contínua";key:"join"}
            Field {title:"Modo jogo";key:"game";names:["Desativar","Só manual","Exigir Shift","Só volume","Permitir"]}
            Caption {Layout.fillWidth:true;text:"Tela cheia sempre libera as bordas."}
        }
    }
    Component {
        id:stages
        ColumnLayout {
            spacing:6
            RowLayout {
                Head {text:"Etapas · arraste a alça"}
                IconButton {glyph:"󰐕";hint:"Adicionar etapa";onClicked:editor.modify("stages",0,"volume","add")}
                IconButton {glyph:"󰆏";hint:"Duplicar";onClicked:editor.modify("stages",editor.si,0,"copy")}
                IconButton {glyph:"󰑐";hint:"Restaurar etapa";onClicked:{
                    const a=editor.copy(editor.region.stages)
                    a[editor.si]=Plan.stage("volume")
                    editor.set("zone","stages",a);editor.mi=0
                }}
                IconButton {glyph:"󰆴";hint:"Excluir";enabled:editor.region?.stages.length>1;onClicked:editor.modify("stages",editor.si,0,"delete")}
            }
            Repeater {
                model:editor.region?.stages||[]
                Rectangle {
                    id:row
                    required property int index
                    required property var modelData
                    readonly property var s:diagram.plan.stages.find(step=>step.sourceIndex===index)
                    Layout.fillWidth:true;implicitHeight:56
                    color:editor.si===index?Theme.primaryContainer:Theme.surface
                    radius:editor.si===index?24:10
                    z:grip.pressed?2:0
                    transform:Translate {y:grip.offset}
                    MouseArea {anchors.fill:parent;onClicked:editor.selectStage(row.index)}
                    Column {
                        x:18;anchors.verticalCenter:parent.verticalCenter;width:parent.width-60
                        Caption {width:parent.width;text:(row.index+1)+"   "+row.modelData.items.map(m=>Modules.get(m.id).name).join("  +  ");color:Theme.textColor;font.weight:600}
                        Caption {width:parent.width;font.pixelSize:11;text:row.s?((row.index?["Atrás","À frente","Substituir"][Plan.choices.order.indexOf(row.s.order)]:"Revelar")+"  ·  "+row.s.layout+"  ·  "+Math.round(row.s.size)+" × "+Math.round(row.s.length)+"  ·  "+(row.s.threshold??editor.zone.threshold)+"%"):""}
                    }
                    Text {anchors.right:parent.right;anchors.rightMargin:16;anchors.verticalCenter:parent.verticalCenter;text:"󰍜";font.family:Theme.mono;color:Theme.variant}
                    MouseArea {
                        id:grip
                        anchors.right:parent.right;width:46;height:parent.height;preventStealing:true
                        property real offset:0
                        property real start:0
                        onPressed:m=>start=mapToItem(scroll,0,m.y).y
                        onPositionChanged:m=>{if(pressed)offset=mapToItem(scroll,0,m.y).y-start}
                        onReleased:{
                            const i=G.clamp(row.index+Math.round(offset/62),0,editor.region.stages.length-1)
                            offset=0;editor.modify("stages",row.index,i,"move")
                        }
                        onCanceled:offset=0
                    }
                }
            }
            ChoiceButton {text:"Editar módulos da etapa "+(editor.si+1);chosen:true;onClicked:{editor.tab=2;scroll.contentY=0}}
            Field {level:"stage";visible:editor.si>0;title:"Expansão";key:"order";names:editor.orders}
            Field {level:"stage";title:"Disposição";key:"layout";names:["Adaptável","Linha","Coluna","Grade"]}
            Field {level:"stage";title:"Alinhamento";key:"align";names:["Início","Centro","Fim"]}
            Field {level:"stage";title:"Fundo";key:"tone"}
            Flag {level:"stage";key:"autoOpen";text:"Abrir painel ao soltar";visible:editor.stepData?.items.length===1&&!!Modules.get(editor.moduleData?.id)?.route}
            Repeater {
                model:[["sizeScale","Escala · %"],["depth","Profundidade · 0 auto"],["length","Extensão · 0 auto"],["min","Mínimo"],["max","Máximo"],["gap","Intervalo"],["padding","Margem"],["radius","Raio"],["distance","Percurso · 0 auto"],["threshold","Abrir · %"],["release","Voltar · %"],["reveal","Mostrar após · %"]]
                Field {required property var modelData;level:"stage";key:modelData[0];title:modelData[1]}
            }
        }
    }
    Component {
        id:modules
        ColumnLayout {
            spacing:8
            TypeSelector {
                Layout.fillWidth:true
                model:(editor.region?.stages||[]).map((s,i)=> "Etapa "+(i+1)+"  ·  "+s.items.map(m=>Modules.get(m.id).name).join(" + "))
                currentIndex:editor.si;onActivated:i=>editor.selectStage(i)
            }
            RowLayout {
                TypeSelector {
                    Layout.fillWidth:true;Layout.minimumWidth:0
                    model:(editor.stepData?.items||[]).map(m=>Modules.get(m.id).name)
                    currentIndex:editor.mi;onActivated:i=>editor.mi=i
                }
                IconButton {glyph:"󰁝";hint:"Antes";enabled:editor.mi>0;onClicked:editor.modify("items",editor.mi,editor.mi-1,"move")}
                IconButton {glyph:"󰁅";hint:"Depois";enabled:editor.mi<editor.stepData?.items.length-1;onClicked:editor.modify("items",editor.mi,editor.mi+1,"move")}
                IconButton {glyph:"󰆴";hint:"Remover";enabled:editor.stepData?.items.length>1;onClicked:editor.modify("items",editor.mi,0,"delete")}
            }
            Field {level:"item";title:"Variante";key:"variant";names:["Compacta","Padrão","Expandida"];options:Modules.get(editor.moduleData?.id)?.variants||[]}
            Field {level:"item";title:"Peso · %";key:"weight"}
            Field {level:"item";title:"Margem externa · px";key:"rim"}
            Field {level:"item";title:"Cor";key:"tone"}
            Field {level:"item";title:"Raio";key:"radius"}
            Flag {level:"item";key:"show";text:"Visível"}
            Head {text:"Catálogo"}
            Entry {id:search;placeholderText:"Filtrar módulos"}
            Caption {Layout.fillWidth:true;text:"Toque no nome para substituir ou em + para combinar."}
            Repeater {
                model:Modules.catalog.filter(m=>(m.name+" "+m.id).toLowerCase().includes(search.text.toLowerCase()))
                RowLayout {
                    id:entry
                    required property var modelData
                    readonly property string why:Modules.reason(editor.stepData?.items||[],modelData.id,editor.zone.edge)
                    Layout.fillWidth:true
                    ChoiceButton {
                        Layout.fillWidth:true
                        text:entry.modelData.name;glyph:entry.modelData.icon
                        chosen:editor.moduleData?.id===entry.modelData.id
                        onClicked:{
                            const a=editor.copy(editor.stepData.items)
                            a[editor.mi]=Plan.item(entry.modelData.id)
                            editor.patch("stage",{items:a,autoOpen:a.length===1&&!!entry.modelData.route})
                        }
                    }
                    Caption {text:entry.why||(entry.modelData.route?"Painel":"Módulo");font.pixelSize:12}
                    IconButton {glyph:"󰐕";hint:"Combinar";enabled:!entry.why;onClicked:editor.modify("items",0,entry.modelData.id,"add")}
                }
            }
        }
    }
    Component {
        id:osdPage
        ColumnLayout {
            id:osd
            spacing:6
            readonly property bool session:editor.moduleData?.id==="session"
            readonly property bool image:session && editor.button.id==="image"
            readonly property bool grouped:(editor.stepData?.items.length??0)>1
            readonly property var items:{
                const result=[]
                for(const [i,s] of (editor.region?.stages||[]).entries())
                    for(const [j,m] of s.items.entries())
                        result.push({step:i,slot:j,label:(i+1)+"   "+Modules.get(m.id).name+(m.show===false?"  ·  oculto":"")})
                return result
            }
            function shift(delta){
                const i=grouped?editor.mi:editor.si
                editor.modify(grouped?"items":"stages",i,i+delta,"move")
            }
            RowLayout {
                Head {text:"Módulos do OSD"}
                ChoiceButton {text:"Etapas";onClicked:{editor.tab=1;scroll.contentY=0}}
            }
            RowLayout {
                TypeSelector {
                    Layout.fillWidth:true;Layout.minimumWidth:0
                    model:osd.items.map(m=>m.label)
                    currentIndex:osd.items.findIndex(m=>m.step===editor.si && m.slot===editor.mi)
                    onActivated:i=>{editor.selectStage(osd.items[i].step);editor.mi=osd.items[i].slot}
                }
                IconButton {glyph:"󰁝";hint:"Mover antes";enabled:osd.grouped?editor.mi>0:editor.si>0;onClicked:osd.shift(-1)}
                IconButton {glyph:"󰁅";hint:"Mover depois";enabled:osd.grouped?editor.mi+1<editor.stepData?.items.length:editor.si+1<editor.region?.stages.length;onClicked:osd.shift(1)}
            }
            Flag {level:"item";key:"show";text:"Mostrar módulo"}
            Field {level:"item";key:"moduleSize";title:"Tamanho · 0 auto"}
            Field {level:"item";key:"spacing";title:"Espaço antes · px";visible:editor.si>0 || editor.mi>0}
            RowLayout {
                visible:osd.session
                Head {text:"Coluna de energia"}
                IconButton {glyph:"󰑐";hint:"Restaurar coluna";enabled:!!editor.moduleData?.buttons;onClicked:editor.set("item","buttons",undefined)}
            }
            RowLayout {
                visible:osd.session
                spacing:3
                Repeater {
                    model:editor.buttons.length
                    ChoiceButton {
                        required property int index
                        readonly property var b:editor.buttons[index]
                        readonly property bool picture:b.id==="image"
                        Layout.fillWidth:true;Layout.minimumWidth:0
                        first:index===0;last:index===editor.buttons.length-1
                        glyph:picture?"󰋩":SystemPanelModules.byId(b.id).icon
                        Accessible.name:picture?"Imagem ou GIF":SystemPanelModules.byId(b.id).label
                        opacity:Osd.enabled(b)||chosen?1:.52
                        chosen:index===editor.bi
                        onClicked:editor.bi=index
                    }
                }
            }
            RowLayout {
                visible:osd.session
                Flag {
                    level:"button";key:"show"
                    text:osd.image?"Imagem ou GIF":SystemPanelModules.byId(editor.button.id)?.label??""
                    enabled:!osd.image || !!editor.button.source
                }
                IconButton {glyph:"󰁝";hint:"Mover antes";enabled:editor.bi>0;onClicked:editor.moveButton(-1)}
                IconButton {glyph:"󰁅";hint:"Mover depois";enabled:editor.bi+1<editor.buttons.length;onClicked:editor.moveButton(1)}
            }
            RowLayout {
                visible:osd.image
                ChoiceButton {
                    Layout.fillWidth:true;Layout.minimumWidth:0
                    glyph:browser.open?"󰅖":"󰉋"
                    text:browser.open?"Fechar seletor":editor.button.source?decodeURIComponent(editor.button.source.split("/").pop()):"Escolher imagem local"
                    onClicked:browser.open=!browser.open
                }
                IconButton {
                    glyph:"󰆴";hint:"Remover imagem";enabled:!!editor.button.source
                    onClicked:editor.patch("button",{source:undefined,show:false})
                }
            }
            Loader {
                id:browser
                property bool open:false
                Layout.fillWidth:true;Layout.minimumWidth:0
                active:open && osd.image
                visible:active
                sourceComponent:GestureImagePicker {
                    initial:decodeURIComponent(editor.button.source.slice(7))
                    onPicked:uri=>{editor.chooseImage(uri);browser.open=false}
                }
            }
            Field {visible:osd.session&&!osd.image;level:"button";key:"size";title:"Botão · px"}
            Field {visible:osd.image&&!browser.open;level:"button";key:"width";title:"Largura · px"}
            Field {visible:osd.image&&!browser.open;level:"button";key:"height";title:"Altura · px"}
            Field {visible:osd.session&&!browser.active&&editor.bi+1<editor.buttons.length;level:"button";key:"gap";title:"Espaço após · px"}
            RowLayout {
                visible:osd.image&&!browser.open
                Flag {level:"button";key:"background";text:"Fundo"}
                Flag {level:"button";key:"animate";text:"Animar GIF"}
            }
            Caption {
                Layout.fillWidth:true;wrapMode:Text.Wrap
                text:"A borda muda ao editar. Salve para manter as alterações."
            }
        }
    }
    Component {
        id:gestures
        ColumnLayout {
            id:options
            readonly property string scopeKey:editor.globalMotion?"defaults":"zone"
            Flag {key:"join";level:options.scopeKey;text:"Conectar onde houver barra"}
            ChoiceButton {text:editor.globalMotion?"Editando padrões do perfil":"Editando esta região";chosen:editor.globalMotion;onClicked:editor.globalMotion=!editor.globalMotion}
            Head {text:"Tamanho dos módulos"}
            Field {title:"Progressão";key:"sizing";level:options.scopeKey;names:["Uniforme","Maior na borda","Maior no interior"]}
            Repeater {
                model:[["baseSize","Base · 0 auto"],["growth","Aumento · px"],["minSize","Mínimo · px"],["maxSize","Máximo · px"]]
                Field {
                    required property var modelData
                    level:options.scopeKey;key:modelData[0];title:modelData[1]
                    visible:editor.effective(level,"sizing")!=="uniform"
                }
            }
            Field {title:"Raio dos cantos";key:"cornerMode";level:options.scopeKey;names:["Herdar","Proporcional"]}
            Field {title:"Raio da junção · px";key:"junctionRadius";level:options.scopeKey}
            Field {title:"Espaço entre etapas";key:"stackGap";level:options.scopeKey}
            Head {text:"Interação"}
            Field {title:"Ativação";key:"trigger";level:options.scopeKey;names:["Passar e puxar","Passar","Clicar","Arrastar"]}
            Field {title:"Aproximação";key:"approach";level:options.scopeKey;names:["Qualquer","Perpendicular","Direita ou baixo","Esquerda ou cima"]}
            Field {title:"Modificador";key:"modifier";names:["Nenhum","Shift","Ctrl","Super"];level:options.scopeKey}
            Field {title:"Roda";key:"scroll";level:options.scopeKey;names:["Etapas","Volume","Áreas","Mídia","Nenhuma"]}
            Field {title:"Expansão";key:"order";level:options.scopeKey;names:editor.orders}
            Field {title:"Fechamento";key:"collapse";level:options.scopeKey;names:["Ao sair","Voltar ao início","Clique fora","Manual","Inatividade"]}
            Field {title:"Animação";key:"animation";level:options.scopeKey;names:["Mola","Suave","Instantânea"]}
            Field {title:"Modo jogo";key:"game";level:options.scopeKey;names:["Desativar","Só manual","Exigir Shift","Só volume","Permitir"]}
            Repeater {
                model:[["clickStage","Etapa ao clicar"],["dwell","Espera · ms"],["exit","Saída · ms"],["timeout","Inatividade · ms"],["hysteresis","Histerese · px"],["activation","Ativação · px"],["distance","Percurso · 0 auto"],["velocity","Velocidade · px/s"],["threshold","Abrir · %"],["release","Voltar · %"],["stiffness","Mola · %"],["damping","Amortecer · %"],["resistance","Elasticidade · %"]]
                Field {required property var modelData;level:options.scopeKey;key:modelData[0];title:modelData[1]}
            }
        }
    }
    Component {
        id:profiles
        ColumnLayout {
            spacing:8
            Head {text:"Criar a partir de um modelo"}
            Flow {
                Layout.fillWidth:true;spacing:5
                Repeater {
                    model:Plan.presets
                    ChoiceButton {required property string modelData;required property int index;text:modelData;onClicked:editor.addProfile(Plan.preset(index))}
                }
            }
            Head {text:"Perfil atual"}
            Entry {text:editor.profile.name;maximumLength:48;onEditingFinished:if(text.trim())editor.set("profile","name",text.trim())}
            RowLayout {
                ChoiceButton {text:"Duplicar";onClicked:editor.addProfile(editor.profile)}
                ChoiceButton {text:"Remover";enabled:editor.draft.profiles.length>1;onClicked:{
                    const d=editor.copy(editor.draft)
                    d.profiles.splice(d.active,1);d.active=0;editor.record(d)
                }}
            }
            Flag {key:"zen";level:"profile";text:"Zen · ocultar barras e molduras"}
            Field {title:"Convivência";key:"policy";level:"profile";resettable:false;options:["monitor","edge","multiple","replace"];names:["Uma por monitor","Uma por borda","Independentes","Substituir até fixadas"]}
            Caption {Layout.fillWidth:true;wrapMode:Text.Wrap;text:"Botão direito para fixar ou soltar. Botão do meio para fechar. Aplicar testa o perfil até sair desta página."}
            RowLayout {
                ChoiceButton {text:"Importar";onClicked:{exchange.reading=true;exchange.reload()}}
                ChoiceButton {text:"Exportar";onClicked:exchange.setText(JSON.stringify({version:1,enabled:false,active:0,profiles:[editor.profile]},null,2))}
            }
            Caption {Layout.fillWidth:true;wrapMode:Text.WrapAnywhere;text:exchange.path}
        }
    }
}
