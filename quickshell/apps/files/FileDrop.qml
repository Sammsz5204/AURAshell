import qs.core
import QtQuick

DropArea {
    id: area
    required property string destination
    anchors.fill: parent
    enabled: destination.startsWith("/")
    onEntered: drag => {
        drag.accepted = drag.hasUrls || Files.dragPaths.length > 0;
    }
    onDropped: drop => {
        if (Files.dragPaths.length)
            Files.transfer(Files.dragPaths, destination, !!(drop.modifiers & Qt.ShiftModifier));
        else if (drop.hasUrls) {
            try {
                const paths = Array.from(drop.urls).map(u => u.toString()).filter(s => s.startsWith("file:///")).map(s => decodeURIComponent(s.slice(7)));
                if (!paths.length) {
                    drop.accepted = false;
                    return;
                }
                Files.transfer(paths, destination, false);
            } catch (e) {
                Files.info("Endereço de arquivo inválido");
                drop.accepted = false;
                return;
            }
        }
        drop.accept(Qt.CopyAction);
    }
}
