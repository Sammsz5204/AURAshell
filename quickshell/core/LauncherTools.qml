pragma Singleton
import QtQuick

QtObject {

    readonly property var actions: [["files","Aura Files","Arquivos · pastas, downloads e lixeira","system-file-manager"], ["music", "Aura Music", "Música · biblioteca, playlists e letras", "multimedia-player"], ["region", "Capturar região", "Screenshot · selecionar área", "camera-photo"], ["desktop", "Capturar desktop", "Screenshot · tela inteira", "camera-photo"], ["window", "Capturar janela", "Screenshot · janela ativa", "camera-photo"], ["record", "Gravação de tela", "Screen recording · escolher opções", "media-record"], ["clipboard", "Histórico da área de transferência", "Clipboard · textos e imagens", "edit-paste"], ["color", "Selecionar cor", "Color picker · HEX, RGB, HSL", "color-select"], ["timers", "Timer e cronômetro", "Stopwatch · Pomodoro", "preferences-system-time"], ["settings", "AURA Settings", "Configurações do desktop", "preferences-system"], ["studio", "Desktop Widgets Studio", "Editar widgets do desktop", "preferences-desktop"]]
    function item(action, name, comment, icon, value) {
        return {
            entry: {
                id: "aura-" + action + "-" + (value || ""),
                action: action,
                name: name,
                comment: comment,
                icon: icon,
                value: value || "",
                categories: ["Utility"]
            }
        };
    }
    function providers(query) {
        const q = query.trim().toLocaleLowerCase();
        if (!q)
            return [];
        const results = actions.filter(a => a.slice(0, 3).join(" ").toLocaleLowerCase().includes(q)).map(a => item(...a));
        const result = calculate(q);
        if (result !== null)
            results.unshift(item("copy", result, "Calculadora · Enter para copiar", "accessories-calculator", result));
        return results;
    }
    // Recursive descent over a fixed grammar. Input length also bounds recursion depth.
    function calculate(input) {
        let q = input.trim().replace(/^=\s*/, "").replace(/×/g, "*").replace(/÷/g, "/");
        if (!q || q.length > 128)
            return null;
        const factors = {
            mm: [0, .001],
            cm: [0, .01],
            m: [0, 1],
            km: [0, 1000],
            in: [0, .0254],
            ft: [0, .3048],
            g: [1, 1],
            kg: [1, 1000],
            lb: [1, 453.59237],
            s: [2, 1],
            min: [2, 60],
            h: [2, 3600]
        };
        const conversion = q.match(/^([-+]?\d+(?:\.\d+)?)\s*([a-z]+)\s+(?:to|em|para)\s+([a-z]+)$/);
        if (conversion) {
            const a = factors[conversion[2]], b = factors[conversion[3]];
            if (!a || !b || a[0] !== b[0])
                return null;
            return String(Number((Number(conversion[1]) * a[1] / b[1]).toPrecision(12))) + " " + conversion[3];
        }
        q = q.replace(/\s+/g, "");
        const tokens = q.match(/(?:\d*\.\d+|\d+\.?\d*)(?:e[+-]?\d+)?|[a-z]+|[()+*/^%-]/g);
        if (!tokens || tokens.join("") !== q)
            return null;
        const functions = {
            sqrt: Math.sqrt,
            abs: Math.abs,
            sin: Math.sin,
            cos: Math.cos,
            tan: Math.tan,
            ln: Math.log,
            log: Math.log10,
            round: Math.round,
            floor: Math.floor,
            ceil: Math.ceil
        };
        let i = 0;
        function atom() {
            const t = tokens[i++];
            let v;
            if (t === "(") {
                v = sum();
                if (tokens[i++] !== ")")
                    throw 0;
            } else if (t === "pi" || t === "e")
                v = t === "pi" ? Math.PI : Math.E;
            else if (Object.prototype.hasOwnProperty.call(functions, t)) {
                if (tokens[i++] !== "(")
                    throw 0;
                v = functions[t](sum());
                if (tokens[i++] !== ")")
                    throw 0;
            } else {
                if (!t || !/^[\d.]/.test(t))
                    throw 0;
                v = Number(t);
            }
            while (tokens[i] === "%") {
                i++;
                v /= 100;
            }
            return v;
        }
        function unary() {
            if (tokens[i] === "-" || tokens[i] === "+") {
                const sign = tokens[i++];
                return unary() * (sign === "-" ? -1 : 1);
            }
            const a = atom();
            if (tokens[i] === "^") {
                i++;
                return Math.pow(a, unary());
            }
            return a;
        }
        function product() {
            let a = unary();
            while (tokens[i] === "*" || tokens[i] === "/") {
                const op = tokens[i++], b = unary();
                a = op === "*" ? a * b : a / b;
            }
            return a;
        }
        function sum() {
            let a = product();
            while (tokens[i] === "+" || tokens[i] === "-") {
                const op = tokens[i++], b = product();
                a = op === "+" ? a + b : a - b;
            }
            return a;
        }
        try {
            const v = sum();
            return i === tokens.length && Number.isFinite(v) ? String(Number(v.toPrecision(12))) : null;
        } catch (err) {
            return null;
        }
    }
}
