"""Aura Music JSON-lines bridge. MPD owns playback and survives all UI lifetimes."""
import json
import os
from pathlib import Path
from queue import Queue
import sqlite3
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor

from assets import Assets
from library import Library, scan, search_snapshot
from mpd_client import Client, CommandError, track


def send(event, **data):
    print(json.dumps(dict(event=event, **data), ensure_ascii=False, separators=(",",":")), flush=True)


def listen(events, notify, reconnect):
    delay = 1
    while True:
        try:
            with Client() as client:
                client.sock.settimeout(None)
                notify(["connected"])
                delay = 1
                while True:
                    parts = list(client.lines("idle", "player", "playlist", "mixer", "options", "database", "update"))
                    notify([v for k,v in parts])
        except (OSError,ValueError,CommandError):
            events.put(dict(op="_offline"))
            reconnect.wait(delay)
            reconnect.clear()
            delay = min(30,delay*2)


def receive(events):
    for line in sys.stdin:
        try:
            events.put(json.loads(line))
        except ValueError:
            send("error", message="Pedido inválido")
    events.put(dict(op="_quit"))


class Service:
    def __init__(self, state, cache):
        self.lib = Library(state)
        self.assets = Assets(cache)
        self.events = Queue()
        self.io = ThreadPoolExecutor(max_workers=2)
        self.artwork = ThreadPoolExecutor(max_workers=1)
        self.pending = {}
        self.search = None
        self.cancel_search = threading.Event()
        self.indexed = False
        self.open = self.scanning = self.dirty = False
        self.history = False
        self.anchor = 0
        self.changed = set()
        self.lock = threading.Lock()
        self.reconnect = threading.Event()
        self.now = {}
        self.last_play = None
        self.last_queue = None
        self.connected = False

    def submit(self, executor, kind, fn, *args, **fields):
        future = executor.submit(fn, *args)
        future.add_done_callback(lambda f: self.events.put(dict(op=kind, future=f, **fields)))
        return future

    def release_catalog(self):
        if self.open or self.search:
            return
        for uri, task in self.pending.items():
            if uri != self.now.get("uri"):
                task.cancel()
        self.lib.tracks = {}
        self.lib.configure([])
        self.indexed = False

    def query_catalog(self):
        req = self.search
        if not req:
            return
        if not self.connected:
            send("launcher", token=req["token"], rows=[], error="MPD indisponível")
            return
        if not self.indexed:
            if not self.scanning:
                self.index()
            return
        self.cancel_search.set()
        self.cancel_search = threading.Event()
        recent = {}
        if self.history and req.get("recent"):
            recent = {u:100-i for i,(u,) in enumerate(self.lib.db.execute(
                "SELECT uri FROM plays ORDER BY recent DESC LIMIT 100"))}
        groups = []
        if req["query"]:
            groups = [self.lib.group(k,v) for k in ("artist","album","genre")
                      for v in self.lib.groups[k] if v]
            groups.extend(self.lib.lists())
        self.submit(self.io, "_matches", search_snapshot, self.lib.visible, groups,
                    set(self.lib.favorites), recent, req["query"], min(80, req["limit"]),
                    self.cancel_search, token=req["token"], cancelled=self.cancel_search)

    def index(self):
        if not (self.open or self.search) or not self.connected:
            return
        if self.scanning:
            self.dirty = True
            return
        self.scanning = True
        if self.open: send("indexing")
        self.submit(self.io, "_index", scan)

    def library(self):
        folders = set()
        for row in self.lib.tracks.values():
            folders.add(row["folder"])
            folders.update(str(p) for p in Path(row["folder"]).parents if str(p)!=".")
        send("library", count=len(self.lib.visible), folders=sorted(folders),
             root=str(self.assets.root), favorites=list(self.lib.favorites), lists=self.lib.lists())

    def cover(self, row):
        uri = row.get("uri")
        if not uri or uri in self.pending or "://" in uri:
            return
        if len(self.pending) >= 64:
            for key, future in self.pending.items():
                if key != self.now.get("uri") and future.cancel():
                    self.pending.pop(key)
                    break
        # Prioritize the playing song over a scroll backlog.
        worker = self.io if uri == self.now.get("uri") else self.artwork
        self.pending[uri] = self.submit(worker,"_art",self.assets.art,row,uri=uri,stamp=row["stamp"])

    def notify(self, changes):
        # An idle burst (e.g. adding an album) needs only one fresh snapshot.
        with self.lock:
            if not self.changed:
                self.events.put(dict(op="_update"))
            self.changed.update(changes)

    def checkpoint(self):
        if self.history and self.last_play and self.now.get("playing"):
            seconds = self.now["elapsed"] + time.monotonic() - self.anchor
            self.lib.record(self.now["uri"], seconds, False)

    def snapshot(self, changes):
        with Client() as client:
            status = client.call("status")
            # Mixer/options events do not change metadata. Check song ID in
            # case a track also advanced between the idle event and status.
            if (self.now and changes and set(changes) <= {"mixer", "options"}
                    and status.get("songid") == self.now.get("qid")):
                current = self.now.copy()
            else:
                current = track(client.call("currentsong"))
        self.connected = True
        playing = status["state"] == "play"
        current.update(playing=playing,state=status["state"],elapsed=float(status.get("elapsed",0)),
                       volume=int(status.get("volume",-1)),random=status["random"]=="1",
                       repeat=2 if status["repeat"]=="1" and status["single"]=="1" else int(status["repeat"]),
                       total=int(status["playlistlength"]),updating="updating_db" in status)
        uri = current.get("uri")
        changed = self.now.get("qid") != current.get("qid") or self.now.get("uri") != uri
        if changed or status["state"] == "stop":
            self.checkpoint()
        self.anchor = time.monotonic()
        if uri and self.history and "://" not in uri and (playing or status["state"]=="pause"):
            if changed or self.now.get("playing") != playing or "player" in changes or "connected" in changes:
                new = playing and self.last_play != (uri,current["qid"]) and "connected" not in changes
                if playing or self.last_play:
                    self.lib.record(uri, current["elapsed"], new)
                if playing:
                    self.last_play = (uri,current["qid"])
        if status["state"]=="stop":
            self.last_play = None
        self.now = current
        send("state", item=current)
        if changed or "connected" in changes:
            self.cover(current)
        if self.open and (self.last_queue != status["playlist"] or "connected" in changes):
            self.last_queue = status["playlist"]
            send("queueChanged")
        if "database" in changes or "connected" in changes:
            self.index()

    def control(self, req):
        op = req["op"]
        with Client() as c:
            if op in ("next","prev","toggle"):
                if op=="toggle":
                    state = c.call("status")["state"]
                    if state=="stop":
                        c.call("play")
                    else:
                        c.call("pause", int(state=="play"))
                else:
                    c.call("previous" if op=="prev" else "next")
            elif op=="seek":
                c.call("seekid", int(req["id"]), max(0,float(req["seconds"])))
            elif op=="volume":
                c.call("setvol",max(0,min(100,int(req["value"]))))
            elif op=="shuffle":
                c.call("random", int(req["value"]))
            elif op=="repeat":
                c.call("single", int(req["value"]==2))
                c.call("repeat", int(req["value"]>0))
            elif op=="update":
                c.call("update")
            elif op=="queue":
                offset = req.get("offset",0)
                rows = list(c.tracks("playlistinfo", f"{offset}:{offset+250}"))
                send("queue", rows=rows, offset=offset)
            elif op=="qmove":
                item = c.call("playlistid",int(req["id"]))
                if item:
                    c.call("moveid",int(req["id"]),max(0,min(self.now["total"]-1,int(item["pos"])+req["delta"])))
            elif op=="qremove":
                c.call("deleteid",int(req["id"]))
            elif op=="qplay":
                c.call("playid",int(req["id"]))
            elif op in ("playNext","replaceTrack"):
                uri = req["uri"]
                if uri not in self.lib.tracks:
                    raise ValueError("Faixa indisponível")
                if op == "playNext":
                    status = c.call("status")
                    c.call("addid",uri,int(status.get("song",-1))+1)
                else:
                    # Replace is an explicit preference. Publish the new item before
                    # removing only the IDs that were present when the user chose it.
                    ids = [value for key,value in c.lines("playlistinfo") if key=="id"]
                    added = c.call("addid",uri)["id"]
                    c.call("playid",added)
                    for key in ids:
                        c.call("deleteid",key)
            elif op in ("play","append","playGroup"):
                rows = req.get("uris",[])
                if op=="playGroup":
                    rows = [t["uri"] for t in self.lib.browse(req)]
                if not rows or any(uri not in self.lib.tracks for uri in rows):
                    raise ValueError("Faixa indisponível · atualize a biblioteca")
                if op=="play":
                    found = c.call("playlistfind","file",rows[0])
                    qid = found.get("id") or c.call("addid",rows[0])["id"]
                    c.call("playid",qid)
                    if req.get("resume",0)>0:
                        c.call("seekid",qid,req["resume"])
                else:
                    # Never clear a shared queue. Roll back only the entries of a failed batch.
                    added = []
                    try:
                        added.extend(c.add_batch(rows))
                        if op=="playGroup":
                            c.call("playid",added[0])
                    except CommandError:
                        for key in added:
                            try:
                                c.call("deleteid",key)
                            except CommandError:
                                pass
                        raise
                    send("info",message=f"{len(added)} na fila")

    def handle(self,r):
        op = r["op"]
        if op=="_update":
            with self.lock:
                changes, self.changed = self.changed, set()
            self.snapshot(changes)
        elif op=="_offline":
            self.checkpoint()
            self.connected = False
            self.now = {}
            send("offline")
        elif op=="launcher":
            self.cancel_search.set()
            self.search = r
            if r["folders"] != self.lib.folders:
                self.lib.configure(r["folders"])
            self.query_catalog()
        elif op=="endLauncher":
            if self.search and self.search["token"] == r["token"]:
                self.cancel_search.set()
                self.search = None
                self.release_catalog()
        elif op=="_matches":
            if not r["cancelled"].is_set():
                send("launcher",token=r["token"],rows=r["future"].result(),
                     root=str(self.assets.root) if self.assets.root else "")
        elif op=="open":
            self.open = True
            self.lib.configure(r["folders"])
            self.last_queue = None
            if self.indexed:
                self.library()
            elif not self.scanning:
                self.index()
            if not self.connected:
                send("offline")
        elif op=="close":
            self.checkpoint()
            self.open = False
            self.release_catalog()
        elif op=="config":
            enabled = r["history"]
            if self.history != enabled:
                self.history = enabled
                self.last_play = None
                if enabled and self.connected and self.now.get("playing"):
                    self.notify(["player", "connected"])
            if self.open and r["folders"] != self.lib.folders:
                self.lib.configure(r["folders"])
                self.library()
        elif op=="_index":
            self.scanning = False
            if self.open or self.search:
                self.lib.tracks = r["future"].result()
                self.lib.configure(self.lib.folders)
                self.indexed = True
                if self.open:
                    self.library()
                self.query_catalog()
            if self.dirty:
                self.dirty = False
                self.index()
        elif op=="art":
            self.cover(self.lib.tracks.get(r["uri"],{}))
        elif op=="_art":
            task = r["future"]
            if self.pending.get(r["uri"]) is task:
                self.pending.pop(r["uri"])
            if task.cancelled():
                if r["uri"] not in self.pending:
                    send("art",uri=r["uri"],cancelled=True)
                return
            try:
                url = r["future"].result()
            except Exception:
                url = ""
            send("art",uri=r["uri"],url=url,stamp=r["stamp"])
        elif op=="lyrics":
            if self.now.get("uri"):
                self.submit(self.io, "_lyrics", self.assets.lyrics, self.now, r["online"], uri=self.now["uri"],token=r["token"])
        elif op=="_lyrics":
            try:
                rows, source = r["future"].result()
            except Exception:
                rows, source = [], "Letra indisponível · verifique a conexão"
            send("lyrics", rows=rows,source=source,uri=r["uri"],token=r["token"])
        elif op=="home":
            self.checkpoint()
            send("home",sections=self.lib.home())
        elif op=="browse":
            rows = self.lib.browse(r)
            offset = r.get("offset",0)
            send("results",rows=rows[offset:offset+160],total=len(rows),offset=offset,token=r["token"])
        elif op in ("favorite","create","rename","delete","insert","remove","move"):
            self.lib.change(op,r)
            send("personal", favorites=list(self.lib.favorites), lists=self.lib.lists(),action=op)
        elif op=="retry":
            # Wake a sleeping idle subscription as well as reopening the control socket.
            self.reconnect.set()
            self.snapshot(["connected"])
        else:
            self.control(r)

    def run(self):
        threading.Thread(target=listen,args=(self.events,self.notify,self.reconnect),daemon=True).start()
        threading.Thread(target=receive,args=(self.events,),daemon=True).start()
        send("ready")
        while True:
            r = self.events.get()
            if r["op"]=="_quit":
                self.checkpoint()
                break
            try:
                self.handle(r)
            except sqlite3.IntegrityError:
                send("error",message="Já existe uma playlist com esse nome")
            except OSError:
                self.connected = False
                send("offline")
            except (ValueError, KeyError, IndexError, CommandError, sqlite3.Error) as e:
                send("error",message=str(e)[:200])
        self.io.shutdown(wait=False,cancel_futures=True)
        self.artwork.shutdown(wait=False,cancel_futures=True)


if __name__=="__main__":
    os.umask(0o077)
    Service(Path(sys.argv[1]), Path(sys.argv[2])).run()
