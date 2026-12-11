pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

ColumnLayout {
    id: browser
    required property string searchText
    readonly property var sections: [["track", "Faixas"], ["album", "Álbuns"], ["artist", "Artistas"], ["genre", "Gêneros"], ["folder", "Pastas"]]
    readonly property var detail: Music.group
    readonly property bool searching: Music.page === "search"
    readonly property bool playlists: Music.page === "playlists"
    readonly property bool listEditor: playlists && !!detail
    readonly property string kind: detail?.kind || (searching ? "search" : playlists ? "playlist" : Music.page === "favorite" ? "favorite" : Music.category)
    readonly property bool songs: !!detail || kind === "track" || kind === "favorite"
    readonly property bool useGrid: Music.prefs.grid && !searching && !listEditor
    property int sort: 0
    property var selection: []
    property var rows: []
    property int total: 0
    property int token: -1
    property bool fetching: false
    property bool initialized: false
    readonly property var params: ({
            kind: kind,
            key: detail?.key ?? null,
            sort: sort,
            query: searching ? searchText : filter.text
        })
    readonly property string title: detail?.title || (searching ? "Buscar" : playlists ? "Playlists" : Music.page === "favorite" ? "Favoritas" : "Biblioteca")
    spacing: 10
    function refresh(reset = true) {
        if (!initialized)
            return;
        if (reset) {
            selection = [];
            list.currentIndex = 0;
            list.positionViewAtBeginning();
            grid.positionViewAtBeginning();
        }
        if (!Music.online) {
            fetching = false;
            return;
        }
        token = ++Music.serial;
        fetching = true;
        Music.send("browse", Object.assign({}, params, {
            token
        }));
    }
    function more() {
        if (!fetching && rows.length < total) {
            fetching = true;
            Music.send("browse", Object.assign({}, params, {
                token,
                offset: rows.length
            }));
        }
    }
    function mark(uri) {
        selection = selection.includes(uri) ? selection.filter(u => u !== uri) : [...selection, uri];
    }
    onParamsChanged: {
        acceptFirst = false;
        delay.restart();
    }
    onDetailChanged: if (initialized) {
        filter.clear();
        sort = 0;
    }
    Component.onCompleted: {
        initialized = true;
        delay.restart();
    }
    Timer {
        id: delay
        interval: 70
        onTriggered: browser.refresh()
    }
    Connections {
        target: Music
        function onCatalogChanged(reason) {
            if (reason === "favorite" && browser.kind !== "favorite")
                return;
            if (reason === "insert" || reason === "create")
                browser.selection = [];
            if (browser.detail?.kind === "playlist") {
                const updated = Music.lists.find(m => m.key === browser.detail.key);
                if (!updated || updated.title !== browser.detail.title)
                    Music.group = updated || null;
            }
            browser.refresh(false);
        }
        function onResult(data) {
            if (data.token !== browser.token || delay.running)
                return;
            const y = list.contentY, index = list.currentIndex, gy = grid.contentY;
            browser.rows = data.offset ? browser.rows.concat(data.rows) : data.rows;
            browser.total = data.total;
            list.currentIndex = Math.max(0, Math.min(index, browser.rows.length - 1));
            list.contentY = Math.max(0, Math.min(y, list.contentHeight - list.height));
            grid.contentY = Math.max(0, Math.min(gy, grid.contentHeight - grid.height));
            browser.fetching = false;
        }
        function onSearchKey(direction) {
            if (!browser.searching)
                return;
            if (!browser.rows.length && direction)
                return;
            if (!direction) {
                if (!delay.running && !browser.fetching && browser.rows.length)
                    Music.activate(browser.rows[Math.max(0, list.currentIndex)]);
                else if (delay.running || browser.fetching)
                    browser.acceptFirst = true;
            } else
                list.currentIndex = Math.max(0, Math.min(list.currentIndex + direction, browser.rows.length - 1));
        }
    }
    property bool acceptFirst: false
    onFetchingChanged: if (!fetching && acceptFirst) {
        acceptFirst = false;
        if (rows.length)
            Music.activate(rows[0]);
    }
    RowLayout {
        Layout.fillWidth: true
        MusicButton {
            visible: !!browser.detail
            glyph: "󰁍"
            hint: "Voltar"
            onClicked: Music.group = null
        }
        MusicLabel {
            Layout.fillWidth: true
            text: browser.title
            font.pixelSize: browser.width > 600 ? 32 : 24
            font.weight: Font.Bold
        }
        MusicButton {
            visible: browser.songs && browser.total > 0
            chosen: true
            glyph: "󰐊"
            text: browser.width > 590 ? "Tocar tudo" : ""
            hint: "Tocar tudo"
            onClicked: {
                Music.transport("playGroup", browser.params);
                if (Music.prefs.openPlayer)
                    Music.navigate("playing");
            }
        }
        MusicButton {
            visible: browser.playlists && !browser.detail
            chosen: true
            glyph: "+"
            text: "Criar playlist"
            onClicked: Music.editList("create", null, [])
        }
        MusicButton {
            visible: browser.listEditor
            glyph: "󰏫"
            hint: "Renomear"
            onClicked: Music.editList("rename", browser.detail, [])
        }
        MusicButton {
            visible: browser.listEditor
            glyph: "󰆴"
            hint: "Excluir playlist"
            onClicked: Music.editList("delete", browser.detail, [])
        }
        MusicButton {
            visible: !browser.searching && !browser.listEditor
            glyph: browser.useGrid ? "󰍜" : "󰕰"
            hint: browser.useGrid ? "Lista" : "Grade"
            onClicked: Music.set("grid", !Music.prefs.grid)
        }
    }
    RowLayout {
        visible: Music.page === "library" && !browser.detail
        Layout.fillWidth: true
        spacing: 3
        Repeater {
            model: browser.sections
            MusicButton {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                first: index === 0
                last: index === browser.sections.length - 1
                text: modelData[1]
                chosen: browser.kind === modelData[0]
                onClicked: {
                    filter.clear();
                    Music.category = modelData[0];
                }
            }
        }
    }
    RowLayout {
        visible: !browser.searching
        Layout.fillWidth: true
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 38
            radius: 19
            color: MusicPalette.floor
            AuraSearchField {
                id: filter
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                color: MusicPalette.ink
                placeholderTextColor: MusicPalette.sub
                font.pixelSize: 14
                placeholderText: "Filtrar · " + browser.total
                Accessible.name: "Filtrar"
            }
        }
        TypeSelector {
            colors: MusicPalette
            visible: !browser.listEditor
            Layout.preferredWidth: 155
            model: [browser.detail ? "Ordem original" : "Nome · A–Z", "Nome · Z–A", "Artista", "Mais recentes"]
            currentIndex: browser.sort
            onActivated: i => browser.sort = i
        }
    }
    RowLayout {
        visible: browser.selection.length > 0
        Layout.fillWidth: true
        MusicButton {
            glyph: "×"
            text: String(browser.selection.length)
            hint: "Limpar seleção"
            onClicked: browser.selection = []
        }
        MusicButton {
            Layout.fillWidth: true
            text: "Na fila"
            glyph: "󰐕"
            onClicked: {
                Music.send("append", {
                    uris: browser.selection
                });
                browser.selection = [];
            }
        }
        MusicButton {
            Layout.fillWidth: true
            text: "Playlist"
            glyph: "󰐕"
            chosen: true
            onClicked: Music.editList("insert", null, browser.selection)
        }
        MusicButton {
            visible: browser.listEditor
            glyph: "󰆴"
            hint: "Remover da playlist"
            onClicked: {
                Music.send("remove", {
                    id: browser.detail.key,
                    uris: browser.selection
                });
                browser.selection = [];
            }
        }
    }
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        MusicLabel {
            anchors.centerIn: parent
            visible: !browser.rows.length && !browser.fetching && !Music.indexing
            text: browser.listEditor ? "Adicione faixas pela biblioteca" : browser.playlists ? "Crie sua primeira playlist" : browser.kind === "favorite" ? "Marque faixas com o coração" : "Nenhum resultado"
            color: MusicPalette.sub
        }
        GridView {
            id: grid
            anchors.fill: parent
            visible: browser.useGrid
            model: visible ? browser.rows : []
            cellWidth: width / Math.max(2, Math.floor(width / (browser.height < 400 ? 145 : 165)))
            cellHeight: cellWidth + 51
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            onContentYChanged: if (contentY + height > contentHeight - 400)
                browser.more()
            delegate: MusicCard {
                required property var modelData
                width: Math.max(1, grid.cellWidth - 13)
                height: Math.max(1, grid.cellHeight - 12)
                item: modelData
                selectionMode: !item.kind
                selected: selectionMode && browser.selection.includes(item.uri)
                onClicked: if (!item.kind && browser.selection.length)
                    browser.mark(item.uri)
                else
                    Music.activate(item)
                onMark: browser.mark(item.uri)
                onPressAndHold: if (!item.kind)
                    browser.mark(item.uri)
            }
        }
        ListView {
            id: list
            anchors.fill: parent
            visible: !browser.useGrid
            model: visible ? browser.rows : []
            clip: true
            spacing: 3
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: Music.transition
            ScrollBar.vertical: ScrollBar {}
            onContentYChanged: if (contentY + height > contentHeight - 320)
                browser.more()
            delegate: AbstractButton {
                id: row
                required property var modelData
                required property int index
                width: Math.max(0, list.width - 9)
                height: 62
                readonly property bool selectable: !modelData.kind
                readonly property bool selected: selectable && browser.selection.includes(modelData.uri)
                readonly property bool fav: Music.favorites.includes(modelData.uri)
                readonly property string category: ({
                        album: "Álbum",
                        artist: "Artista",
                        playlist: "Playlist",
                        track: "Faixa"
                    })[modelData.kind || "track"] || ""
                hoverEnabled: true
                Accessible.name: modelData.title
                onClicked: if (selectable && browser.selection.length)
                    browser.mark(modelData.uri)
                else
                    Music.activate(modelData)
                onPressAndHold: if (selectable)
                    browser.mark(modelData.uri)
                background: SegmentFace {
                    vertical: true
                    first: row.index === 0
                    last: row.index === list.count - 1
                    outer: 19
                    pressed: row.down
                    color: Theme.stateLayer(row.selected || (browser.searching && row.ListView.isCurrentItem) ? MusicPalette.panel : MusicPalette.floor, MusicPalette.ink, row.hovered || row.visualFocus, row.down)
                }
                contentItem: RowLayout {
                    spacing: 7
                    MusicCover {
                        item: row.modelData
                        Layout.leftMargin: 8
                        Layout.preferredWidth: 46
                        Layout.preferredHeight: 46
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 1
                        MusicLabel {
                            Layout.fillWidth: true
                            text: row.modelData.title
                            font.weight: Font.DemiBold
                            color: row.selectable && row.modelData.uri === Music.uri ? MusicPalette.accent : MusicPalette.ink
                        }
                        MusicLabel {
                            Layout.fillWidth: true
                            color: MusicPalette.sub
                            font.pixelSize: 13
                            text: (browser.searching ? row.category + "  ·  " : "") + (row.modelData.artist || row.modelData.album || (row.selectable ? row.modelData.folder : row.modelData.count + (row.modelData.count === 1 ? " faixa" : " faixas")))
                        }
                    }
                    MusicLabel {
                        visible: row.selectable && browser.width > 620
                        text: Music.time(row.modelData.length)
                        color: MusicPalette.sub
                        font.pixelSize: 13
                    }
                    MusicButton {
                        visible: row.selectable
                        glyph: row.fav ? "󰋑" : "󰋕"
                        ink: row.fav ? MusicPalette.contrast : MusicPalette.sub
                        flat: true
                        hint: "Favoritar " + row.modelData.title
                        onClicked: Music.favorite(row.modelData.uri)
                    }
                    MusicButton {
                        visible: row.selectable && !browser.listEditor
                        glyph: "󰐕"
                        hint: "Adicionar " + row.modelData.title
                        flat: true
                        onClicked: Music.editList("insert", null, [row.modelData.uri])
                    }
                    MusicButton {
                        visible: browser.listEditor
                        enabled: row.index > 0 && !filter.text
                        glyph: "↑"
                        flat: true
                        hint: "Subir"
                        onClicked: Music.send("move", {
                            id: browser.detail.key,
                            uris: [row.modelData.uri],
                            delta: -1
                        })
                    }
                    MusicButton {
                        visible: browser.listEditor
                        enabled: row.index < list.count - 1 && !filter.text
                        glyph: "↓"
                        flat: true
                        hint: "Descer"
                        onClicked: Music.send("move", {
                            id: browser.detail.key,
                            uris: [row.modelData.uri],
                            delta: 1
                        })
                    }
                    MusicButton {
                        visible: row.selectable
                        glyph: row.selected ? "󰄬" : "󰄱"
                        chosen: row.selected
                        flat: true
                        hint: "Selecionar " + row.modelData.title
                        onClicked: browser.mark(row.modelData.uri)
                    }
                    MusicButton {
                        visible: !row.selectable
                        flat: true
                        glyph: "›"
                        hint: "Abrir " + row.modelData.title
                        onClicked: Music.activate(row.modelData)
                    }
                }
            }
        }
    }
}
