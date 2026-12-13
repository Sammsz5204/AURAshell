pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import qs.core
import qs.design

// Keep selection inside the settings layer's focus grab. The parent destroys
// this model (including its directory watch) as soon as the chooser closes.
ColumnLayout {
    id: picker
    property string initial:""
    readonly property string home:Quickshell.env("HOME")
    signal picked(string uri)
    spacing:4
    FolderListModel {
        id: files
        folder:Appearance.url(picker.initial?picker.initial.slice(0,picker.initial.lastIndexOf("/"))||"/":picker.home)
        showDirsFirst:true
        showOnlyReadable:true
        caseSensitive:false
        nameFilters:["*.png","*.gif","*.jpg","*.jpeg","*.webp","*.bmp"]
        onFolderChanged:list.positionViewAtBeginning()
    }
    RowLayout {
        IconButton {glyph:"󰋜";hint:"Pasta pessoal";onClicked:files.folder=Appearance.url(picker.home)}
        IconButton {
            glyph:"󰁝";hint:"Pasta acima"
            enabled:files.folder.toString()!=="file:///"
            onClicked:files.folder=files.parentFolder
        }
        TextField {
            id: path
            Layout.fillWidth:true;Layout.minimumWidth:0
            text:decodeURIComponent(files.folder.toString().slice(7))
            color:Theme.textColor;font.family:Theme.sans
            selectByMouse:true
            background:Rectangle {color:Theme.surface;radius:12}
            onAccepted:if(text.startsWith("/"))files.folder=Appearance.url(text)
        }
    }
    ListView {
        id:list
        Layout.fillWidth:true;Layout.preferredHeight:164
        clip:true;spacing:2
        boundsBehavior:Flickable.StopAtBounds
        model:files
        ScrollBar.vertical:ScrollBar {}
        delegate:ChoiceButton {
            required property string fileName
            required property string filePath
            required property bool fileIsDir
            width:ListView.view.width-10
            height:31
            glyph:fileIsDir?"󰉋":"󰋩"
            text:fileName
            onClicked:{
                const uri=Appearance.url(filePath)
                if(fileIsDir)files.folder=uri
                else picker.picked(uri)
            }
        }
        Text {
            anchors.centerIn:parent
            text:"Nenhuma imagem nesta pasta"
            color:Theme.variant;font.family:Theme.sans
            visible:!list.count && files.status===FolderListModel.Ready
        }
    }
}
