"""Aggregate raw --playback input and matrix samples without truncating tails."""
import argparse
import json
import math
import statistics
from pathlib import Path


def distribution(values):
    a=sorted(values)
    if not a:
        return {"n":0}
    return dict(n=len(a), median=statistics.median(a), p95=a[math.ceil(.95*len(a))-1],
                p99=a[math.ceil(.99*len(a))-1], maximum=a[-1])


def timing(v):
    # Swaps are counted after dispatch. Some swaps can serve multiple edits.
    records=v['input']
    frames=[b-a for a,b in zip(v['frames'],v['frames'][1:])
            if b>a and records[0][1]<=a<records[-1][1]]
    responses=[]
    for i,(_,begin,end,*_) in enumerate(records):
        swap=next((t for n,t in v['swaps'] if n>i and t>=end),None)
        if swap is not None:
            responses.append(swap-begin)
    return frames,responses


def trace(rows):
    frames,responses=[],[]
    for row in rows:
        f,r=timing(row["data"])
        frames.extend(f)
        responses.extend(r)
    return dict(interval=distribution(frames),above15=sum(t>15 for t in frames),
                response=distribution(responses),inputs=sum(len(x['data']['input']) for x in rows),
                handler=distribution([end-begin for x in rows for _,begin,end,*_ in x['data']['input']]),
                cpu=[x['load']['cpu'] for x in rows],
                gui=[x['load']['threads'].get('gui',0) for x in rows],
                render=[x['load']['threads'].get('QSGRenderThread',0) for x in rows],
                counters={k:[x['data'].get(k,0) for x in rows] for k in
                          ('created','destroyed','search','model','startPlayer','stopPlayer','placement','corners','height')})


def openings(shots):
    return {**{key:distribution([q[key]-q["epoch"] for q in shots if key in q])
             for key in ("requested","focusSignal","focus","results","interactive","displayed")},
            "afterRequest":distribution([q["displayed"]-q["requested"] for q in shots if "displayed" in q]),
            "mapped":distribution([q['mapped'] for q in shots]),
            "close":distribution([q['close'] for q in shots]),
            "focused":sum(q['focusEnd'] for q in shots)}


def spectrum_run(v):
    # Fast query changes can replace the capture process. CPU from common
    # PIDs is a lower bound if a PID did not survive an individual segment.
    windows=[v['spectrum-'+k]['load'] for k in ('typing','selection','scroll')]
    return round(sum(w['cpu']*w['seconds'] for w in windows)/sum(w['seconds'] for w in windows),2)


def summarize(inputs,matrix):
    assert all(len(i["openings"])==10 for i in inputs)
    assert all(set(m)==set(matrix[0]) and "mprisHidden" in m for m in matrix)
    return dict(cold=openings([v["openings"][0] for v in inputs]),
                warm=openings([q for v in inputs for q in v["openings"][1:]]),
                firstVisible=[[q.get("displayed",q["epoch"])-q["epoch"] if "displayed" in q else None
                               for q in v['openings']] for v in inputs],
                spectrumSequence=[spectrum_run(v) for v in inputs],
                memory={k:[dict(pss=v[k]['pss'],cpu=v[k]['cpu'],resident=len(v[k]['processes'])) for v in inputs]
                        for k in ('closed','openIdle','warmMemory','retained')},
                interactions={k:trace([v[k] for v in inputs]) for k,item in inputs[0].items()
                              if isinstance(item,dict) and 'data' in item},
                providers={k:[v["sources"][k] for v in inputs] for k in inputs[0]["sources"]},
                playback={k:dict(idle=[v[k]["idle"]["cpu"] for v in matrix],
                                 gui=[v[k]["idle"]["threads"].get('gui',0) for v in matrix],
                                 render=[v[k]["idle"]["threads"].get('QSGRenderThread',0) for v in matrix],
                                 navigation=[v[k]['navigation']['cpu'] for v in matrix],
                                 typing=[v[k]['typing']['cpu'] for v in matrix],
                                 roundtrip=distribution([t for v in matrix for t in v[k]['dispatch']]),
                                 generations=[v[k]['settled']['version']-v[k]['initial']['version'] for v in matrix])
                          for k in matrix[0]})


if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    for k in ('input','matrix'):
        cli.add_argument('--'+k,nargs='+',type=Path,required=True)
    def read(paths):
        return [json.loads((p/'data.json').read_text()) for p in paths]
    args=cli.parse_args()
    print(json.dumps(summarize(read(args.input),read(args.matrix)),indent=2))
