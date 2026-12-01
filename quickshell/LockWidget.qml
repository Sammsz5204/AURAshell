pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import "LockLayout.js" as Layouts

Item {
    id: tile
    required property var module
    required property date moment
    required property bool preview
    required property bool mediaPresent
    required property bool light
    required property bool reduced
    readonly property string kind: module.type
    readonly property color accent: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.textColor][module.role]
    readonly property color fill: kind === "clock" ? accent : light ? Theme.mix(Theme.inverse, accent, .24) : [Theme.primaryContainer, Theme.secondaryContainer, Theme.tertiaryContainer, Theme.high][module.role]
    readonly property color ink: !module.back ? Theme.mix(accent, light ? Theme.primaryInk : Theme.textColor, light ? .88 : .30) : kind === "clock" || light ? Theme.primaryInk : Theme.textColor
    readonly property color mark: module.back && (kind === "clock" || light) ? Theme.primaryInk : accent
    readonly property bool playing: preview ? mediaPresent : MediaSession.playing
    readonly property bool available: preview ? mediaPresent : MediaSession.available
    readonly property var stats: preview ? ({
            cpu: 8,
            memory: 57,
            temp: 45,
            disk: 38,
            uptime: 126
        }) : Metrics.sample
    readonly property var forecast: preview ? ({
            city: "Clima simulado",
            temp: 22,
            hi: 25,
            lo: 16,
            next: [23, 25],
            code: 1
        }) : LockData.weather
    readonly property real heading: Math.min(17, height * .2)
    readonly property int align: [Text.AlignLeft, Text.AlignHCenter, Text.AlignRight][module.align]
    component Caption: Text {
        color: tile.mark
        font.family: Theme.sans
        font.weight: Font.DemiBold
        font.pixelSize: tile.heading
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }
    component Value: Text {
        color: tile.ink
        textFormat: Text.PlainText
        font.family: Theme.sans
        font.pixelSize: 19
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }
    component Transport: Rectangle {
        id: control
        required property string glyph
        required property string action
        required property string description
        width: action === "toggle" ? 42 : 31
        height: 32
        radius: action === "toggle" ? 16 : 7
        color: pointer.pressed ? tile.ink : tile.accent
        Accessible.role: Accessible.Button
        Accessible.name: description
        function trigger() {
            if (!tile.preview && tile.module.controls && tile.available)
                MediaSession.act(action);
        }
        Accessible.onPressAction: trigger()
        Text {
            anchors.centerIn: parent
            text: control.glyph
            font.family: Theme.mono
            font.pixelSize: 17
            color: Theme.primaryInk
        }
        MouseArea {
            id: pointer
            anchors.fill: parent
            onClicked: control.trigger()
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: tile.module.back && !(tile.kind === "clock" && tile.module.style === 4 && tile.module.shape === 0)
        radius: [tile.kind === "clock" ? Math.min(width, height) * .22 : Math.min(25, height * .3), 12, Math.min(width, height) / 2, 3][tile.module.shape]
        color: tile.fill
        opacity: tile.module.opacity
    }
    Loader {
        anchors.fill: parent
        anchors.margins: tile.kind === "clock" ? 5 : Math.min(13, height * .1)
        sourceComponent: ({
                clock: clockFace,
                date: dateFace,
                system: systemFace,
                media: mediaFace,
                weather: weatherFace,
                calendar: calendarFace,
                status: statusFace,
                profile: profileFace,
                text: textFace,
                spectrum: spectrumFace
            })[tile.kind] || null
    }
    Component {
        id: clockFace
        LockClock {
            module: tile.module
            moment: tile.moment
            ink: tile.ink
            tone: tile.fill
            reduced: tile.reduced
        }
    }
    Component {
        id: dateFace
        Value {
            horizontalAlignment: tile.align
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            text: tile.moment.toLocaleDateString(Qt.locale("pt_BR"), ["dddd, d 'de' MMMM", "d MMM yyyy", "dddd"][tile.module.style % 3])
            font.pixelSize: Math.max(12, Math.min(35, height * .4) * tile.module.scale)
            fontSizeMode: Text.Fit
            minimumPixelSize: 10
        }
    }
    Component {
        id: systemFace
        ColumnLayout {
            spacing: 3
            Caption {
                visible: tile.height > 83
                text: "Sistema"
            }
            Repeater {
                model: tile.module.metric ? [tile.module.metric - 1] : tile.height > 175 ? [0, 1, 2, 3, 4] : tile.height > 78 ? [0, 1, 2] : [0, 1]
                RowLayout {
                    required property int modelData
                    Layout.fillWidth: true
                    spacing: 6
                    readonly property var amount: [tile.stats.cpu, tile.stats.memory, tile.stats.temp, tile.stats.disk, tile.stats.uptime][modelData]
                    Caption {
                        Layout.preferredWidth: 47
                        text: ["CPU", "RAM", "Temp.", "Disco", "Ligado"][parent.modelData]
                        font.pixelSize: 13
                    }
                    Rectangle {
                        visible: parent.modelData !== 4
                        Layout.fillWidth: true
                        height: 7
                        radius: 4
                        color: Theme.mix(tile.fill, tile.mark, .23)
                        Rectangle {
                            width: parent.width * Math.min(1, (parent.parent.amount || 0) / 100)
                            height: parent.height
                            radius: 4
                            color: tile.mark
                        }
                    }
                    Value {
                        Layout.minimumWidth: 41
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: 14
                        text: parent.amount == null ? "—" : parent.modelData === 4 ? Math.floor(parent.amount / 60) + "h " + parent.amount % 60 + "m" : parent.amount + (parent.modelData === 2 ? "°" : "%")
                    }
                }
            }
        }
    }
    Component {
        id: mediaFace
        RowLayout {
            spacing: 10
            Rectangle {
                visible: tile.module.info && tile.available && tile.width > 285
                Layout.preferredWidth: Math.min(88, tile.height * .62)
                Layout.preferredHeight: width
                radius: width * .25
                color: tile.accent
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * .64
                    height: width
                    radius: width / 2
                    color: tile.fill
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width * .3
                        height: width
                        radius: width / 2
                        color: tile.accent
                    }
                }
                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                    sourceSize: Qt.size(112, 112)
                    source: tile.preview || !tile.module.info ? "" : MediaSession.art
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Caption {
                    Layout.fillWidth: true
                    text: !tile.available ? "Mídia" : tile.playing ? "Reproduzindo" : "Em pausa"
                }
                Value {
                    Layout.fillWidth: true
                    text: !tile.available ? "Sem reprodução" : !tile.module.info ? "Áudio" : tile.preview ? "Luz de dezembro" : MediaSession.title
                }
                Caption {
                    Layout.fillWidth: true
                    visible: tile.available && tile.module.info && tile.height > 82
                    text: tile.preview ? "AURA Sessions" : MediaSession.artist
                    font.pixelSize: 13
                }
                SeekStrip {
                    visible: tile.available && tile.module.progress && tile.height > 78
                    Layout.fillWidth: true
                    Layout.preferredHeight: 23
                    elapsed: tile.preview ? 84 : MediaSession.position
                    duration: tile.preview ? 192 : MediaSession.duration
                    // In the lock surface the wave is a read-only position indicator.
                    enabled: false
                    opacity: 1
                }
            }
            Row {
                visible: tile.module.controls && tile.available
                spacing: 3
                Transport {
                    visible: tile.width > 390
                    glyph: "󰒮"
                    action: "prev"
                    description: "Anterior"
                }
                Transport {
                    glyph: tile.playing ? "󰏤" : "󰐊"
                    action: "toggle"
                    description: tile.playing ? "Pausar" : "Reproduzir"
                }
                Transport {
                    visible: tile.width > 390
                    glyph: "󰒭"
                    action: "next"
                    description: "Próxima"
                }
            }
        }
    }
    Component {
        id: weatherFace
        ColumnLayout {
            spacing: 0
            Caption {
                Layout.fillWidth: true
                text: tile.forecast.city || LockLayouts.layout.city || "Clima"
            }
            Value {
                Layout.fillWidth: true
                font.pixelSize: tile.forecast.temp == null ? 16 : Math.min(43, tile.height * .34)
                text: tile.forecast.temp == null ? "Indisponível" : (tile.forecast.code < 2 ? "☀ " : tile.forecast.code < 49 ? "☁ " : tile.forecast.code >= 71 && tile.forecast.code <= 77 ? "❄ " : "☂ ") + tile.forecast.temp + "°"
            }
            Caption {
                visible: tile.height > 83 && tile.forecast.temp != null
                text: (tile.forecast.code < 2 ? "Sol" : tile.forecast.code <= 3 ? "Nublado" : tile.forecast.code < 50 ? "Neblina" : tile.forecast.code >= 71 && tile.forecast.code <= 77 ? "Neve" : tile.forecast.code >= 95 ? "Trovoada" : "Chuva") + " · " + tile.forecast.lo + "° / " + tile.forecast.hi + "°" + (tile.forecast.stale ? " · cache" : "")
                font.pixelSize: 13
            }
            Caption {
                visible: tile.module.forecast && tile.height > 140 && !!tile.forecast.next?.length
                Layout.fillWidth: true
                text: (tile.forecast.next || []).map((t, i) => (i ? "Depois" : "Amanhã") + " " + t + "°").join("  ·  ")
                font.pixelSize: 12
            }
        }
    }
    Component {
        id: calendarFace
        ColumnLayout {
            spacing: 2
            Caption {
                Layout.fillWidth: true
                text: tile.moment.toLocaleDateString(Qt.locale("pt_BR"), "MMMM yyyy")
                font.capitalization: Font.Capitalize
            }
            GridLayout {
                visible: tile.module.style % 2 === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 7
                rowSpacing: 0
                columnSpacing: 0
                readonly property int first: (new Date(tile.moment.getFullYear(), tile.moment.getMonth(), 1).getDay() + 6) % 7
                readonly property int days: new Date(tile.moment.getFullYear(), tile.moment.getMonth() + 1, 0).getDate()
                Repeater {
                    model: 49
                    Rectangle {
                        id: day
                        required property int index
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        readonly property int num: index - 6 - parent.first
                        color: index >= 7 && num === tile.moment.getDate() ? tile.accent : "transparent"
                        radius: 7
                        Text {
                            anchors.centerIn: parent
                            font.family: Theme.sans
                            font.pixelSize: Math.max(9, Math.min(16, parent.height * .78))
                            color: day.color.a ? Theme.primaryInk : tile.ink
                            text: day.index < 7 ? "STQQSSD"[day.index] : day.num > 0 && day.num <= day.parent.days ? day.num : ""
                        }
                    }
                }
            }
            Value {
                visible: tile.module.style % 2 === 1
                text: tile.moment.toLocaleDateString(Qt.locale("pt_BR"), "ddd, d")
                font.pixelSize: 28
            }
        }
    }
    Component {
        id: statusFace
        ColumnLayout {
            spacing: 1
            Caption {
                visible: tile.height > 80
                text: "Conexões"
            }
            Value {
                Layout.fillWidth: true
                text: tile.preview ? "Rede conectada" : LockData.device || "Sem conexão"
                font.pixelSize: 16
            }
            Caption {
                Layout.fillWidth: true
                font.pixelSize: 14
                text: (tile.preview ? "50%" : Audio.available ? (Audio.muted ? "Mudo" : Audio.percent + "%") : "—") + "  ·  Som"
            }
            Caption {
                visible: !tile.preview && (UPower.displayDevice?.isLaptopBattery ?? false)
                text: "Bateria  " + Math.round((UPower.displayDevice?.percentage || 0) * 100) + "%"
                font.pixelSize: 13
            }
        }
    }
    Component {
        id: profileFace
        RowLayout {
            spacing: 9
            Image {
                visible: !!tile.module.avatar && tile.module.info
                source: visible ? Appearance.url(tile.module.avatar) : ""
                asynchronous: true
                sourceSize: Qt.size(72, 72)
                Layout.preferredWidth: 42
                Layout.preferredHeight: 42
                fillMode: Image.PreserveAspectFit
            }
            Value {
                Layout.fillWidth: true
                text: tile.module.text || (tile.module.info ? (tile.preview ? "AURA" : Quickshell.env("USER")) : "Boas-vindas")
                horizontalAlignment: tile.align
            }
        }
    }
    Component {
        id: textFace
        Value {
            text: tile.module.text || "Boas-vindas"
            horizontalAlignment: tile.align
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
            maximumLineCount: 4
            font.family: [Theme.sans, Theme.mono, "serif"][tile.module.font]
            font.weight: tile.module.bold ? Font.Bold : Font.Normal
            font.pixelSize: 24 * tile.module.scale
        }
    }
    Component {
        id: spectrumFace
        RowLayout {
            spacing: 4
            Repeater {
                model: 12
                Item {
                    id: column
                    required property int index
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    property real level: tile.preview && tile.mediaPresent
                                         ? [12, 35, 65, 84, 54, 38, 80, 97, 68, 49, 29, 13][index]
                                         : !tile.preview && LockData.spectrumActive ? LockData.bars[index] || 0 : 0
                    Behavior on level {
                        id: levelMotion
                        enabled: !tile.preview && !tile.reduced && LockData.spectrumActive
                        NumberAnimation {
                            duration: column.level < levelMotion.targetValue ? 24 : 105
                            easing.type: Easing.OutQuad
                        }
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: Math.max(3, parent.height * column.level / 100)
                        radius: width / 2
                        color: tile.mark
                    }
                }
            }
        }
    }
}
