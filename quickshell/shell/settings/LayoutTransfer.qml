import QtQuick
import QtQuick.Dialogs
import Quickshell.Io
import "../../core/DesktopLayout.js" as Desktop

Item {
    id: transfer
    property var draft
    signal imported(var layout)
    signal message(string value)
    function choose(save) {
        chooser.fileMode=save ? FileDialog.SaveFile : FileDialog.OpenFile
        chooser.open()
    }
    FileDialog {
        id: chooser
        nameFilters:["AURA desktop (*.json)"]
        defaultSuffix:"json"
        onAccepted:transfer.transferFile(selectedFile,fileMode===FileDialog.SaveFile)
    }
    function transferFile(url,save) {
        const uri=url.toString()
        if(!uri.startsWith("file:///")){message("Escolha um arquivo local");return}
        const path=decodeURIComponent(uri.slice(7))
        if(save){
            output.path=path
            output.setText(JSON.stringify({format:"aura-desktop",version:1,layout:draft},null,2))
        } else if(input.path===path)input.reload()
        else input.path=path
    }
    FileView {
        id:input
        printErrors:false
        onLoaded:{
            try {
                const d=JSON.parse(text())
                if(d.format!=="aura-desktop"||d.version!==1||!Array.isArray(d.layout?.modules))throw Error()
                const layout=Desktop.clean(d.layout)
                if(layout.modules.length!==d.layout.modules.length)throw Error()
                transfer.imported(layout)
            } catch(e){transfer.message("Arquivo de layout inválido")}
        }
        onLoadFailed:if(path)transfer.message("Falha ao abrir o arquivo")
    }
    FileView {id:output;printErrors:false;onSaved:transfer.message("Layout exportado");onSaveFailed:transfer.message("Falha ao exportar")}
}
