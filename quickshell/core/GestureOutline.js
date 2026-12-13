.pragma library
.import "Geometry.js" as G

// Local coordinates are depth from the edge and distance along it. Use the
// same interpolated cell viewports as GestureContent, including grid holes,
// alignment, weight and clipping. Parallel cells share an exterior boundary.
function bands(p,frame) {
    const list=[],incoming=[],step=p.stages[frame.i],reverse=p.e===1||p.e===2
    const replacing=frame.i>0 && step.order==="replace"
    frame.parts.forEach((part,j)=>{
        const r=part.view
        if(!r)return
        const spec=p.stages[j],rows=[]
        const size=p.v?r.w:r.h,start=p.v?r.x:r.y
        const n=reverse?frame.depth-start-size:start
        if(size<=0)return
        part.cells.forEach((c,k)=>{
            const ix=p.v?k%spec.columns:Math.floor(k/spec.columns)
            const x=p.v?c.x:c.y,w=p.v?c.w:c.h
            const y=p.v?r.y+c.y:r.x+c.x,h=p.v?c.h:c.w
            const pad=spec.items[k].rim??spec.padding
            const pos=n+(reverse?size-x-w:x)
            const row=rows[ix]??{start:pos,end:pos+w,top:frame.length,bottom:frame.length,
                radius:spec.baseRadius*part.scale}
            row.start=Math.min(row.start,pos)
            row.end=Math.max(row.end,pos+w)
            row.top=Math.min(row.top,Math.max(0,y-pad))
            row.bottom=Math.min(row.bottom,Math.max(0,frame.length-y-h-pad))
            rows[ix]=row
        })
        const group=replacing&&j===frame.i?incoming:list
        for(const row of rows)if(row.end>row.start || spec.tracks===1)group.push(row)
    })
    return [list,incoming].map(rows=>{
        rows.sort((a,b)=>a.start-b.start)
        // A new track starts with its neighbour's profile. Its own shoulders
        // take over as the viewport opens, in either direction of travel.
        if(rows.length>1)for(const i of [0,rows.length-1]){
            const a=rows[i],b=rows[i?i-1:1]
            const t=G.clamp((a.end-a.start)/Math.max(1,Math.min(20,a.radius)),0,1)
            if(t<1)mix(a,b,1-t)
        }
        return rows
    })
}

function mix(a,b,t) {
    a.top=G.interpolate(a.top,b.top,t)
    a.bottom=G.interpolate(a.bottom,b.bottom,t)
    a.radius=G.interpolate(a.radius,b.radius,t)
}

// A closed outline with two monotone sides. Each shoulder is tangent to
// both sections. The straight gap belongs to the curve, not a separate plate.
function profile(p,frame) {
    const {depth,length}=frame
    const [old,next]=bands(p,frame)
    let rows=old.length?old:next
    // Replace cross-fades two overlapping groups. Morph the detailed contour
    // into the opposite cap instead of drawing both contours on the same span.
    if(old.length && next.length){
        if(next.length===1){
            for(const row of old)mix(row,next[0],frame.f)
        }else if(old.length===1){
            rows=next
            for(const row of next)mix(row,old[0],1-frame.f)
        }else{
            const bridge=Object.assign({},old[0])
            mix(bridge,next[0],frame.f)
            rows=frame.f<.5?old:next
            for(const row of rows)mix(row,bridge,1-Math.abs(2*frame.f-1))
        }
    }
    if(!rows.length)rows.push({start:0,end:depth,top:0,bottom:0,radius:frame.radius})
    return {edge:p.e,rows,depth,length,joined:!!p.src,junctionRadius:p.junctionRadius}
}

// Two equal, opposite circular arcs. For a shallow step the arcs meet at
// half the rise with a shared tangent. Taller steps use quarter turns and
// a common perpendicular tangent. Both painter and input use these spans.
function shoulder(delta,r){
    const rise=Math.min(Math.abs(delta)/2,r)
    return {rise,run:Math.sqrt(rise*(2*r-rise))}
}

// A compatible handoff gradually straightens the stepped sides as the
// Morph Engine moves and grows the same layer into the destination panel.
function shape(profile,w,h,caps,blend=0,wing=0) {
    const e=profile.edge,d=e%2?w:h,l=e%2?h:w
    if(d<.01||l<.01)return {path:"",runs:[],start:0,end:0}
    const rows=profile.rows,k=d/Math.max(.01,profile.depth)
    const q=(1-blend)*l/Math.max(.01,profile.length)
    const a=rows[0],b=rows[rows.length-1]
    const indices=[[0,1,3,2],[1,2,0,3],[3,2,0,1],[0,3,1,2]][e]
    function cap(row,i){
        const from=profile.joined&&i<2?0:row.radius
        return Math.min(d/2,Math.max(0,l-(row.top+row.bottom)*q)/2,G.interpolate(from,caps[indices[i]],blend))
    }
    const near=[cap(a,0),cap(a,1)],far=[cap(b,2),cap(b,3)]
    const segments=[]
    // Project the section boundaries into the space left by the end caps.
    const lo=Math.max(Math.min(wing,d/2),...near),hi=d-Math.max(...far)
    const seams=[lo]
    for(let i=1;i<rows.length;i++){
        const mid=(rows[i-1].end+rows[i].start)*k/2
        seams.push(G.clamp(mid,seams[i-1],hi))
    }
    seams.push(hi)
    for(let i=1;i<rows.length;i++){
        const u=rows[i-1],v=rows[i],mid=seams[i]
        const left=i===1?lo:(mid+seams[i-1])/2
        const right=i===rows.length-1?hi:(mid+seams[i+1])/2
        const room=Math.min(right-left,(v.end-u.end)*k,(v.start-u.start)*k)
        const r=Math.max(0,Math.min(profile.junctionRadius,room/2))
        const upper=shoulder((v.top-u.top)*q,r),lower=shoulder((v.bottom-u.bottom)*q,r)
        const half=Math.max(upper.run,lower.run)
        const x=G.clamp(mid,left+half,right-half)
        segments.push({x0:x-half,x1:x+half,x,r,upper,lower,top:v.top*q,bottom:v.bottom*q})
    }
    function pt(x,y){
        if(e===1||e===2)x=d-x
        return e%2?x+" "+y:y+" "+x
    }
    // Mirroring the depth axis or swapping axes reverses the SVG sweep.
    const clockwise=e===2||e===3
    const arc=(r,x,y,sweep=clockwise)=>r>0?"A"+r+" "+r+" 0 0 "+(sweep?1:0)+" "+pt(x,y):"L"+pt(x,y)
    let svg="M"+pt(0,a.top*q+near[0])
    svg+=arc(near[0],near[0],a.top*q)
    function curve(s,y0,y1,reverse=false){
        if(y0===y1)return ""
        const turn=reverse?s.lower:s.upper
        const run=reverse?-turn.run:turn.run
        const rise=y1>y0?turn.rise:-turn.rise
        const sweep=clockwise===((y1>y0)!==reverse)
        let path="L"+pt(s.x-run,y0)+arc(s.r,s.x,y0+rise,sweep)
        if(Math.abs(y1-y0)>2*s.r)path+="L"+pt(s.x,y1-rise)
        return path+arc(s.r,s.x+run,y1,!sweep)
    }
    let y=a.top*q
    for(const s of segments){svg+=curve(s,y,s.top);y=s.top}
    svg+="L"+pt(d-far[0],y)+arc(far[0],d,y+far[0])
    y=l-b.bottom*q
    svg+="L"+pt(d,y-far[1])+arc(far[1],d-far[1],y)
    for(let i=segments.length-1;i>=0;i--){
        const s=segments[i],next=l-rows[i].bottom*q
        svg+=curve(s,y,next,true);y=next
    }
    svg+="L"+pt(near[1],y)+arc(near[1],0,y-near[1])+"Z"
    return {path:svg,segments,near,far,start:a.top*q,end:a.bottom*q,d,l,e}
}

// Quickshell's mask is an integer QRegion. Scan normal pixel centres and
// merge adjacent equal spans. Walk only the curved intervals pixel by pixel.
function runs(s,x,y,wing) {
    if(!s.path)return []
    const vertical=s.e%2,reverse=s.e===1||s.e===2
    const origin=vertical?x:y,across=vertical?y:x
    const base=reverse?Math.round(origin+s.d):Math.round(origin)
    const shift=reverse?origin+s.d-base:base-origin
    const count=Math.round(s.d-shift)
    const boxes=[]
    let index=0,top=s.start,bottom=s.end
    function inset(r,n){return n>=r?0:r-Math.sqrt(Math.max(0,n*(2*r-n)))}
    function sample(from,to,turn,r,offset){
        const x=Math.max(0,turn.run-Math.abs(offset))
        const dy=r-Math.sqrt(Math.max(0,(r-x)*(r+x)))
        const delta=to>from?dy:-dy
        return offset<0?from+delta:to-delta
    }
    let begin=0,prevTop,prevBottom
    function flush(end){
        if(end<=begin||prevBottom<=prevTop)return
        const n=reverse?base-end:base+begin
        boxes.push(vertical?{x:n,y:prevTop,w:end-begin,h:prevBottom-prevTop}
            :{x:prevTop,y:n,w:prevBottom-prevTop,h:end-begin})
    }
    for(let i=0;i<count;){
        const n=i+shift+.5
        while(index<s.segments.length && n>=s.segments[index].x1){
            top=s.segments[index].top;bottom=s.segments[index].bottom;index++
        }
        const seg=s.segments[index]
        let a=top,b=bottom
        const curved=seg && n>seg.x0
        if(curved){
            a=sample(top,seg.top,seg.upper,seg.r,n-seg.x)
            b=sample(bottom,seg.bottom,seg.lower,seg.r,n-seg.x)
        }
        const wingAt=n<wing?Math.pow(Math.sqrt(wing)-Math.sqrt(n),2):0
        a=Math.round(across+a+inset(s.near[0],n)+inset(s.far[0],s.d-n)-wingAt)
        b=Math.round(across+s.l-b-inset(s.near[1],n)-inset(s.far[1],s.d-n)+wingAt)
        if(a!==prevTop||b!==prevBottom){
            flush(i)
            begin=i;prevTop=a;prevBottom=b
        }
        const flat=!curved && n>=Math.max(wing,...s.near)
        const stop=flat?Math.min(seg?.x0??s.d,s.d-Math.max(...s.far)):n
        i+=Math.max(1,Math.ceil(stop-n))
    }
    flush(count)
    return boxes
}
