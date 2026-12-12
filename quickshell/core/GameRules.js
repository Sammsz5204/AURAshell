.pragma library

function names(text) {
    return String(text || "").toLowerCase().split(/[,;\n]/).map(v=>v.trim()).filter(Boolean)
}
function identify(id, full, options, profiles) {
    const key = String(id || "").toLowerCase()
    if (!key || !options.auto || names(options.exclude).includes(key)) return null
    const rule = profiles.find(r=>r && typeof r.app==="string" && r.app.toLowerCase()===key)
    if (rule?.mode==="off") return null
    const steam = options.steam && /^steam_app_[0-9]+$/.test(key)
    if (!steam && !rule && !names(options.include).includes(key)) return null
    if (options.fullscreen && !full && !rule?.windowed) return null
    return {key,mode:rule?.mode || "default"}
}
function adapt(profile, options) {
    if (!options) return profile
    const bars = names(options.bars), hidden = names(options.groups)
    return Object.assign({},profile,{
        frame:options.frame ? profile.frame.map(f=>Object.assign({},f,{mode:"off"})) : profile.frame,
        bars:profile.bars.map((b,i)=>{
            const hide=bars.includes("*") || bars.includes(String(i+1))
            const groups=hide ? [] : b.groups.filter((g,j)=>!hidden.includes((i+1)+"."+(j+1)))
            return Object.assign({},b,{groups})
        })
    })
}
