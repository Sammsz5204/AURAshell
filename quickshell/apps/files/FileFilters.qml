pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

ColumnLayout {
    id: form
    required property var pane
    signal done
    component Field: AuraSearchField {
        Layout.fillWidth: true
        Layout.minimumWidth: 38
        implicitHeight: 35
        leftPadding: 10
        font.pixelSize: 13
        color: Theme.textColor
        placeholderTextColor: Theme.variant
        background: Rectangle {
            radius: 13
            color: Theme.high
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Field {
            id: ext
            placeholderText: "Ext. jpg,png"
            text: form.pane.filter.ext || ""
        }
        Field {
            id: days
            placeholderText: "Dias"
            validator: IntValidator {
                bottom: 0
            }
            text: form.pane.filter.days || ""
        }
        Field {
            id: minSize
            placeholderText: "Mín. KB"
            validator: IntValidator {
                bottom: 0
            }
            text: form.pane.filter.min || ""
        }
        Field {
            id: maxSize
            placeholderText: "Máx. KB"
            validator: IntValidator {
                bottom: 0
            }
            text: form.pane.filter.max || ""
        }
    }
    RowLayout {
        Layout.fillWidth: true
        TypeSelector {
            id: kind
            Layout.fillWidth: true
            Layout.maximumWidth: 180
            Layout.minimumWidth: 66
            model: ["Todos", "Pastas", "Imagem", "Vídeo", "Áudio", "Texto", "PDF"]
            readonly property var types: ["", "inode/directory", "image/", "video/", "audio/", "text/", "application/pdf"]
            currentIndex: Math.max(0, types.indexOf(form.pane.filter.type || ""))
        }
        FileButton {
            id: deep
            glyph: "󰙅"
            hint: "Incluir subpastas"
            checkable: true
            checked: !!form.pane.filter.recursive
            selected: checked
        }
        FileButton {
            glyph: "󰈉"
            hint: "Mostrar ocultos"
            selected: Files.prefs.showHidden
            onClicked: Files.set("showHidden", !selected)
        }
        FileButton {
            id: here
            visible: form.pane.selected.some(i => form.pane.rows[i]?.dir)
            glyph: "󰉋"
            hint: "Buscar nas pastas selecionadas"
            checkable: true
            selected: checked
        }
        FileButton {
            text: "Buscar"
            selected: true
            onClicked: {
                if (!form.pane.local)
                    form.pane.go(Files.home);
                form.pane.filter = {
                    recursive: deep.checked,
                    type: kind.types[kind.currentIndex],
                    days: days.text,
                    min: minSize.text,
                    max: maxSize.text,
                    ext: ext.text
                };
                form.pane.roots = here.checked ? form.pane.selected.map(i => form.pane.rows[i]).filter(f => f?.dir && !f.link).map(f => f.path) : [];
                form.pane.load();
                form.done();
            }
        }
    }
}
