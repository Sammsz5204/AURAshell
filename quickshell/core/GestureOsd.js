.pragma library

// Stored on each session item, in visual order. Keep hidden slots editable.
// Only these identifiers can reach the session action registry.
const ids = ["lock","suspend","image","logout","reboot","poweroff"]
const defaults = {size:48, gap:8, width:56, height:56, background:false, animate:true, source:""}
const limits = {size:[32,96], gap:[0,36], width:[16,256], height:[16,256]}

function buttons(item) {
    return item?.buttons ?? ids.map(id=>({id,show:id!=="image"}))
}
function localImage(uri) {
    if(typeof uri!=="string" || uri.length>16384 || !/^file:\/\/\/[^/][^?#]*\.(gif|png|jpe?g|webp|bmp)$/i.test(uri))return false
    try {return !/[\x00-\x1f]/.test(decodeURIComponent(uri))}
    catch(e){return false}
}
function valid(list) {
    if(!Array.isArray(list) || list.length!==ids.length)return false
    const seen=new Set()
    for(const entry of list){
        if(!entry || !ids.includes(entry.id) || seen.has(entry.id))return false
        seen.add(entry.id)
        const image=entry.id==="image"
        const fields=image?["width","height","background","animate","source"]:["size"]
        for(const key of Object.keys(entry)){
            if(key==="id")continue
            if(!fields.includes(key) && key!=="show" && key!=="gap")return false
            const v=entry[key],range=limits[key]
            if(range ? !Number.isInteger(v)||v<range[0]||v>range[1] :
                key==="source" ? v!==""&&!localImage(v) : typeof v!=="boolean")return false
        }
    }
    return true
}
function enabled(b){return b.show!==false && (b.id!=="image" || !!b.source)}
function visible(item){return item.show!==false && (!item.buttons || item.buttons.some(enabled))}

// Measure once per plan, in coordinates along / across the screen edge.
// Unedited columns retain the previous five equally spaced hit targets.
function measure(item,vertical) {
    const entries=buttons(item).filter(enabled)
    let cross=0,along=0,gaps=0
    const slots=entries.map((b,i)=>{
        const size=b.size??defaults.size
        const width=b.id==="image"?b.width??defaults.width:size
        const height=b.id==="image"?b.height??defaults.height:size
        const gap=i===entries.length-1?0:b.gap??defaults.gap
        cross=Math.max(cross,vertical?width:height)
        along+=vertical?height:width
        gaps+=gap
        return {button:b,width,height,gap}
    })
    return {slots,cross,along,gaps,custom:!!item.buttons}
}

// Reserve no space for hidden entries or a trailing gap. Compress gaps
// before reducing button targets on a constrained screen.
function layout(metrics,vertical,w,h,limit) {
    const length=vertical?h:w,cross=vertical?w:h
    const {slots,along,gaps,custom}=metrics
    if(!slots.length)return []
    const pitch=length/slots.length
    const scales=slots.map(s=>Math.min(1,cross/(vertical?s.width:s.height)))
    const used=cross>=metrics.cross?along:slots.reduce((sum,s,i)=>sum+scales[i]*(vertical?s.height:s.width),0)
    const gapScale=gaps?Math.min(1,Math.max(0,length-used)/gaps):0
    const fit=used?Math.min(1,length/used):1
    let at=Math.max(0,(length-used*fit-gaps*gapScale)/2)
    return slots.map((s,i)=>{
        const scale=scales[i]*fit
        const legacy=Math.max(0,Math.min(cross,pitch-4,limit))
        const width=custom?s.width*scale:legacy,height=custom?s.height*scale:legacy
        const mid=custom?at+(vertical?height:width)/2:pitch*(i+.5)
        at+=(vertical?height:width)+s.gap*gapScale
        return {x:((vertical?w/2:mid)-width/2),y:((vertical?mid:h/2)-height/2),width,height}
    })
}
