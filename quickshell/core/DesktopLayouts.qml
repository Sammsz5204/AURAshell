pragma Singleton
import QtQuick
import "DesktopLayout.js" as Desktop

LayoutLibrary {
    property var editing: null
    property string editName: ""
    property string previousName: ""
    property string selectedWidget: ""
    property string feedback: ""
    function begin(layout, name, oldName) {
        if (Notices.locked || pending) return
        editName = name.trim().slice(0,40) || "Desktop"
        previousName = oldName
        selectedWidget = ""
        feedback = ""
        editing = Object.assign({}, Desktop.clean(layout), {enabled: true})
    }
    function place(id,x,y,w,h) {
        if (!editing) return
        editing = Object.assign({},editing,{modules:editing.modules.map(m=>
            m.id===id && !m.locked ? Object.assign({},m,Desktop.frame(x,y,w,h)) : m)})
    }
    function applyEdit() {
        if (!editing || pending) return
        const rows=entries.filter(e=>e.name!==previousName)
        if (rows.some(e=>e.name===editName) || rows.length>=16){feedback="Escolha outro nome no Studio";return}
        commit([...rows,{name:editName,layout:editing}],editName)
    }
    Connections {target:Notices;function onLockedChanged(){if(Notices.locked)editing=null}}
    onSaved: success=>{if(editing){if(success)editing=null;else feedback="Falha ao salvar"}}
    filename: "desktop-layouts.json"
    normalize: Desktop.clean
    fallbackLayout: () => Object.assign(Desktop.preset(0), {enabled:false})
}
