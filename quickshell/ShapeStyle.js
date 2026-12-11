.pragma library

// Persist enum names so layouts survive catalog reordering. Custom uses the native squircle generator.
var catalog = ["Custom", "Circle", "Square", "Slanted", "Arch", "Fan", "Arrow", "SemiCircle", "Oval", "Pill", "Triangle", "Diamond", "ClamShell", "Pentagon", "Gem", "Sunny", "VerySunny", "Cookie4Sided", "Cookie6Sided", "Cookie7Sided", "Cookie9Sided", "Cookie12Sided", "Ghostish", "Clover4Leaf", "Clover8Leaf", "Burst", "SoftBurst", "Boom", "SoftBoom", "Flower", "Puffy", "PuffyDiamond", "PixelCircle", "PixelTriangle", "Bun", "Heart"]
var defaults = {name: "legacy", angle: 0, size: 100, padding: 4, palette: "widget", morph: true, marks: 0}
var palettes = ["widget", "primary", "secondary", "tertiary", "surface"]
function clean(style) {
    const out = {}
    if (!style || typeof style !== "object") return out
    if (["legacy", "none", "rectangle", ...catalog].includes(style.name)) out.name = style.name
    if (palettes.includes(style.palette)) out.palette = style.palette
    if (typeof style.morph === "boolean") out.morph = style.morph
    for (const [key, low, high] of [["angle",-180,180], ["size",50,100], ["padding",0,22], ["opacity",0,100], ["marks",0,2]]) {
        if (Number.isFinite(style[key])) out[key] = Math.round(Math.max(low, Math.min(high, style[key])))
    }
    return out
}
function label(name) {
    if (name === "Custom") return "Squircle"
    return ({legacy:"Original", none:"Sem fundo", rectangle:"Retângulo"})[name]
        || name.replace(/([a-z])([A-Z0-9])/g, "$1 $2").replace(/([0-9])([A-Z])/g, "$1 $2")
}
