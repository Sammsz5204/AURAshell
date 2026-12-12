.pragma library

// Only retain detached data for unloaded, edited pages. Never retain QML objects.
const parked = new Map()
function take(key) {
    const data = parked.get(key)
    parked.delete(key)
    return data
}
function keep(key, data) {
    if (data) parked.set(key, data)
    else parked.delete(key)
}
function equal(a,b) {
    if (a === b) return true
    if (!a || !b || typeof a !== "object" || typeof b !== "object" || Array.isArray(a) !== Array.isArray(b)) return false
    const keys = Object.keys(a)
    return keys.length === Object.keys(b).length && keys.every(k => Object.prototype.hasOwnProperty.call(b,k) && equal(a[k],b[k]))
}
