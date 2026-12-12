.pragma library

const fields={name:"Nome",pid:"PID",parent:"PPID",cpu:"CPU¹",memory:"RSS MiB",threads:"Threads",state:"Estado",nice:"Nice",exe:"Executável"}
const columns=Object.keys(fields).slice(1)
function match(s,q){
    let at=0
    for(const c of q){
        at=s.indexOf(c,at)
        if(at<0)return false
        at++
    }
    return true
}
function build(rows,mode,sort,reverse,query) {
    const dict={},children={},byPid={},groups=new Map(),keys=[],indent={}
    const q=query.trim().toLowerCase()
    const hits=q?rows.filter(r=>match((r.name+" "+r.exe+" "+r.pid).toLowerCase(),q)):rows.slice()
    function compare(a,b){
        const x=a[sort],y=b[sort]
        if(x==null || y==null)return (x==null)-(y==null)
        return (reverse?-1:1)*(typeof x==="string"?x.localeCompare(y):x-y)||a.pid-b.pid
    }
    hits.sort(compare)
    for(const r of hits){
        dict[r.key]=r;byPid[r.pid]=r
        if(mode===1)(children[r.parent]||(children[r.parent]=[])).push(r)
        if(mode===2){
            const id=r.path||r.key
            if(!groups.has(id))groups.set(id,[])
            groups.get(id).push(r)
        }
    }
    if(mode===1){
        const seen=new Set()
        function visit(r,depth){
            if(seen.has(r.key))return
            seen.add(r.key);keys.push(r.key);indent[r.key]=depth
            for(const sub of children[r.pid]||[])visit(sub,depth+1)
        }
        for(const r of hits)if(!byPid[r.parent])visit(r,0)
        for(const r of hits)visit(r,0)
    }else if(mode===2){
        for(const list of groups.values()){
            if(list.length>1){
                const key="group:"+list[0].path
                const sum=k=>list.reduce((n,r)=>n+r[k],0)
                dict[key]={group:true,name:(list[0].exe||list[0].name)+"  × "+list.length,
                    cpu:list.every(r=>r.cpu!=null)?sum("cpu"):null,memory:sum("memory"),threads:sum("threads")}
                keys.push(key)
            }
            for(const r of list){keys.push(r.key);indent[r.key]=list.length>1?1:0}
        }
    }else for(const r of hits)keys.push(r.key)
    return {keys,dict,indent,count:hits.length}
}
