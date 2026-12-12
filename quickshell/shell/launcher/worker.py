"""On-demand JSON-lines bridge. Only the latest request per source can publish."""
import json
import os
from pathlib import Path
import sys
import threading
from concurrent.futures import ThreadPoolExecutor

root = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'utilities'))
sys.path.insert(0,str(root/'apps/files/backend'))
from files import results
from processes import processes

running = {}
output = threading.Lock()


def run(req, stop):
    op=req['op']
    try:
        if op=='files':
            rows=results(req,stop)
        elif op=='process':
            rows=processes(req['query'],req['limit'],stop)
        elif op=='thumb':
            from preview import thumbnail
            rows=[thumbnail(req['path'])]
        elif op=='entry':
            from gi.repository import GioUnix
            info=GioUnix.DesktopAppInfo.new(req['entry'].removesuffix('.desktop')+'.desktop')
            rows=[info.get_filename()] if info else []
        else:
            return
        packet=dict(rows=rows)
    except Exception:
        packet=dict(rows=[],error='Fonte indisponível')
    with output:
        if not stop.is_set():
            print(json.dumps(dict(op=op,token=req['token'],**packet)),flush=True)


if __name__=='__main__':
    os.umask(0o077)
    with ThreadPoolExecutor(max_workers=3) as pool:
        for line in sys.stdin:
            request=json.loads(line)
            op=request['op']
            for key in list(running):
                if key==op or op=='cancel':
                    flag,task=running.pop(key)
                    flag.set()
                    task.cancel()
            if op!='cancel':
                flag=threading.Event()
                running[op]=(flag,pool.submit(run,request,flag))
        for flag,task in running.values():
            flag.set()
            task.cancel()
