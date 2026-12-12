pragma ComponentBehavior: Bound
import qs.core
import qs.design
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

ColumnLayout {
    id: studio
    Layout.fillWidth: true
    property var binds: ({})
    property string problem: ""
    property string listening: ""
    readonly property var labels: ({
            gaming: "Modo de jogo", games: "Aura Game Hub",
            monitor: "Aura Monitor",
            reveal:"Revelar barras", barstudio:"Bar Studio",
            launcher: "Busca universal",
            files: "Aura Files",
            region: "Selecionar região",
            desktop: "Capturar desktop",
            window: "Capturar janela",
            clipboard: "Histórico",
            color: "Amostra de cor",
            record: "Gravação",
            center: "Centro de controle",
            notices: "Notificações",
            studio: "Desktop Widgets Studio"
        })
    function run(args) {
        if (job.running)
            return;
        job.command = ["python3", "-B", Utilities.path("keys"), ...args];
        job.running = true;
    }
    Component.onCompleted: run(["list"])
    Process {
        id: job
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    studio.problem = r.error || "";
                    if (!r.error)
                        studio.binds = r;
                } catch (e) {
                    studio.problem = e.message;
                }
            }
        }
    }
    RoleLabel {
        text: "Launcher · Super + A"
        role: "title"
    }
    Repeater {
        model: Object.keys(studio.labels)
        RowLayout {
            id: line
            required property string modelData
            Layout.fillWidth: true
            RoleLabel {
                Layout.fillWidth: true
                text: studio.labels[line.modelData]
            }
            ChoiceButton {
                text: studio.listening === line.modelData ? "Pressione as teclas…" : studio.binds[line.modelData] === "-" ? "Definir" : studio.binds[line.modelData] || "…"
                onClicked: {
                    studio.listening = line.modelData;
                    forceActiveFocus();
                }
                Keys.onPressed: e => {
                    if (studio.listening !== line.modelData)
                        return;
                    e.accepted = true;
                    if (e.key === Qt.Key_Escape) {
                        studio.listening = "";
                        return;
                    }
                    const key = e.key >= Qt.Key_A && e.key <= Qt.Key_Z || e.key >= Qt.Key_0 && e.key <= Qt.Key_9 ? String.fromCharCode(e.key) : e.key >= Qt.Key_F1 && e.key <= Qt.Key_F24 ? "F" + (e.key - Qt.Key_F1 + 1) : ({
                            "32": "space",
                            [Qt.Key_Print]: "Print",
                            [Qt.Key_Insert]: "Insert",
                            [Qt.Key_Home]: "Home",
                            [Qt.Key_End]: "End"
                        })[String(e.key)];
                    if (!key)
                        return;
                    const mods = [[Qt.MetaModifier, "SUPER"], [Qt.ControlModifier, "CTRL"], [Qt.AltModifier, "ALT"], [Qt.ShiftModifier, "SHIFT"]].filter(m => e.modifiers & m[0]).map(m => m[1]);
                    studio.listening = "";
                    studio.run(["set", line.modelData, [...mods, key].join(" + ")]);
                }
            }
            IconButton {
                glyph: "×"
                hint: "Desativar atalho"
                onClicked: studio.run(["set", line.modelData, "-"])
            }
        }
    }
    RowLayout {
        ChoiceButton {
            text: "Restaurar padrões"
            onClicked: studio.run(["reset"])
        }
        ChoiceButton {
            text: "Voltar ao backup"
            onClicked: studio.run(["restore"])
        }
    }
    RoleLabel {
        visible: !!studio.problem
        text: studio.problem
        color: Theme.error
        Layout.fillWidth: true
        wrapMode: Text.Wrap
    }
}
