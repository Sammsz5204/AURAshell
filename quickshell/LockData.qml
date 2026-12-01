pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: data
    property int spectra: 0
    property int climates: 0
    property int networks: 0
    property var bars: []
    readonly property bool spectrumActive: spectra > 0 && MediaSession.playing
    onSpectrumActiveChanged: if (!spectrumActive) bars = []
    property var weather: ({})
    property string device: ""
    readonly property string city: LockLayouts.layout.city
    property string requestedCity: ""
    function refreshWeather() {
        if (!climates || !city || weatherProc.running)
            return;
        requestedCity = city;
        weatherProc.command = ["python3", Quickshell.shellPath("lock_weather.py"), requestedCity, Quickshell.cacheDir];
        weatherProc.running = true;
    }
    onCityChanged: {
        weather = {};
        refreshWeather();
    }
    onClimatesChanged: {
        if (climates)
            refreshWeather();
        else
            weatherProc.running = false;
    }
    Process {
        id: weatherProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (data.requestedCity !== data.city || !data.climates)
                    return;
                try {
                    data.weather = JSON.parse(text);
                } catch (e) {
                    data.weather = {};
                }
            }
        }
        onExited: if (data.requestedCity !== data.city)
            Qt.callLater(data.refreshWeather)
    }
    Timer {
        interval: 1800000
        repeat: true
        running: data.climates > 0 && !!data.city
        onTriggered: data.refreshWeather()
    }
    Process {
        command: ["cava", "-p", Quickshell.shellPath("data/lock-cava.conf")]
        running: data.spectrumActive
        stdout: SplitParser {
            onRead: line => {
                if (!data.spectrumActive)
                    return;
                const values = line.split(";").slice(0, 12).map(Number);
                if (values.length === 12 && values.some((v, i) => v !== data.bars[i]))
                    data.bars = values;
            }
        }
    }
    Process {
        command: ["ip", "monitor", "route", "link"]
        running: data.networks > 0
        stdout: SplitParser {
            onRead: debounce.restart()
        }
    }
    Timer {
        id: debounce
        interval: 100
        onTriggered: route.running = true
    }
    onNetworksChanged: if (networks > 0)
        route.running = true
    Process {
        id: route
        command: ["ip", "-j", "route", "show", "default"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    data.device = JSON.parse(text)[0]?.dev || "";
                } catch (e) {
                    data.device = "";
                }
            }
        }
    }
}
