"""Window-scoped index backed by MPD, with private, transactional listening data."""
from collections import Counter, defaultdict
from pathlib import Path
import sqlite3
import time
import unicodedata

from mpd_client import Client


def normalize(text):
    return "".join(ch for ch in unicodedata.normalize("NFKD", text.casefold()) if not unicodedata.combining(ch))


def group_key(track, field):
    if field == "album":
        return track["album"] + "\x1f" + track["albumArtist"] if track["album"] else ""
    return track[field]


def number(value):
    return int(value) if value.isdecimal() else 0


def disc_order(row):
    return number(row["disc"]), number(row["number"]), row["title"].casefold()


def scan():
    tracks = {}
    with Client() as client:
        start = 0
        while True:
            batch = list(client.tracks("search", "file", "", "window", f"{start}:{start+500}"))
            for track in batch:
                tracks[track["uri"]] = track
            if len(batch) < 500:
                return tracks
            start += len(batch)


class Library:
    def __init__(self, location):
        location.mkdir(parents=True, exist_ok=True)
        self.db = sqlite3.connect(location/"library.sqlite")
        self.db.executescript("""
            PRAGMA foreign_keys = ON;
            CREATE TABLE IF NOT EXISTS favorites (uri TEXT PRIMARY KEY);
            CREATE TABLE IF NOT EXISTS plays (uri TEXT PRIMARY KEY, count INTEGER, recent REAL, resume REAL);
            CREATE TABLE IF NOT EXISTS lists (id INTEGER PRIMARY KEY, name TEXT UNIQUE COLLATE NOCASE);
            CREATE TABLE IF NOT EXISTS entries (list_id INTEGER REFERENCES lists ON DELETE CASCADE,
                uri TEXT, rank INTEGER, PRIMARY KEY(list_id,uri));
        """)
        self.tracks = {}
        self.visible = []
        self.configure([])
        self.favorites = {r[0] for r in self.db.execute("SELECT uri FROM favorites")}

    def configure(self, folders):
        self.folders = folders
        self.visible = []
        self.groups = {kind:defaultdict(list) for kind in ("album","artist","folder","genre")}
        for item in self.tracks.values():
            if folders and not any(item["folder"] == f or item["uri"].startswith(f+"/") for f in folders):
                continue
            self.visible.append(item)
            for field, groups in self.groups.items():
                groups[group_key(item,field)].append(item)
        self.visible.sort(key=lambda row: row["title"].casefold())

    def lists(self):
        data = []
        for key, name in self.db.execute("SELECT * FROM lists ORDER BY name COLLATE NOCASE"):
            uris = self.members(key)
            first = next((self.tracks[u] for u in uris if u in self.tracks), {})
            data.append(dict(kind="playlist", key=key, title=name, count=len(uris),
                             uri=first.get("uri", ""), stamp=first.get("stamp", "")))
        return data

    def members(self, key):
        return [r[0] for r in self.db.execute("SELECT uri FROM entries WHERE list_id=? ORDER BY rank", (key,))]

    def change(self, op, request):
        key = request.get("id")
        uris = request.get("uris", [])
        name = request.get("name","").strip()[:90]
        with self.db:
            if op in ("create", "rename") and not name:
                raise ValueError("Escolha um nome para a playlist")
            if op == "create":
                key = self.db.execute("INSERT INTO lists(name) VALUES(?)", (name,)).lastrowid
            elif op == "rename":
                self.db.execute("UPDATE lists SET name=? WHERE id=?", (name,key))
            elif op == "delete":
                self.db.execute("DELETE FROM lists WHERE id=?", (key,))
            elif op == "favorite":
                uri = uris[0]
                if uri in self.favorites:
                    self.db.execute("DELETE FROM favorites WHERE uri=?", (uri,))
                else:
                    self.db.execute("INSERT INTO favorites VALUES(?)", (uri,))
            if op in ("create","insert","remove","move"):
                members = self.members(key)
                if op == "remove":
                    members = [v for v in members if v not in uris]
                elif op == "move":
                    i = members.index(uris[0])
                    j = max(0, min(len(members)-1, i+request["delta"]))
                    members.insert(j, members.pop(i))
                else:
                    members = list(dict.fromkeys(members+uris))
                self.db.execute("DELETE FROM entries WHERE list_id=?", (key,))
                self.db.executemany("INSERT INTO entries VALUES(?,?,?)",
                                    ((key, uri, i) for i, uri in enumerate(members)))
        if op == "favorite":
            self.favorites.symmetric_difference_update(uris)
        return key

    def record(self, uri, elapsed, new):
        with self.db:
            self.db.execute("""INSERT INTO plays VALUES(?,1,?,?) ON CONFLICT(uri)
                DO UPDATE SET count=count+?, recent=excluded.recent, resume=excluded.resume""",
                (uri,time.time(),elapsed,int(new)))

    def collection(self, field, key):
        if field == "playlist":
            return [self.tracks[u] for u in self.members(key) if u in self.tracks]
        if field == "favorite":
            return [t for t in self.visible if t["uri"] in self.favorites]
        if field in self.groups:
            return sorted(self.groups[field].get(key, []), key=disc_order)
        return self.visible

    def group(self, field, key):
        tracks = self.groups[field][key]
        item = tracks[0]
        title = key.split("\x1f")[0] or "Sem informação"
        if field == "folder" and key == ".":
            title = "Pasta principal"
        return dict(kind=field, key=key, title=title, uri=item["uri"], stamp=item["stamp"],
                    artist=item["albumArtist"] if field == "album" else "", count=len(tracks))

    def home(self):
        allowed = {t["uri"] for t in self.visible}
        history = [r for r in self.db.execute("SELECT * FROM plays ORDER BY recent DESC") if r[0] in allowed]
        albums = Counter()
        for uri, count, _, _ in history:
            key = group_key(self.tracks[uri],"album")
            if key:
                albums[key] += count
        rows = [
            ("Continuar ouvindo", [dict(self.tracks[u], resume=s) for u, _, _, s in history
                                     if 5 < s < self.tracks[u]["length"]-5][:6]),
            ("Tocadas recentemente", [self.tracks[r[0]] for r in history[:12]]),
            ("Adicionadas recentemente", sorted(self.visible, key=lambda r:(r["added"],r["stamp"]), reverse=True)[:16]),
            ("Álbuns mais ouvidos", [self.group("album", k) for k, _ in albums.most_common(12)]),
            ("Favoritas", self.collection("favorite", None)[:16])]
        return [dict(title=t, items=items) for t, items in rows if items]

    def browse(self, request):
        field = request["kind"]
        key = request.get("key")
        query = normalize(request.get("query","").strip())
        def matches(t):
            return query in normalize(" ".join(t.get(k,"") for k in ("title","artist","album")))
        if field == "search":
            rows = []
            for kind in ("playlist","artist","album","track"):
                batch = self.browse(dict(kind=kind,query=query))
                rows.extend(batch if kind=="track" else batch[:12])
            return rows
        if key is not None or field in ("track","favorite"):
            rows = self.collection(field,key)
        elif field == "playlist":
            rows = self.lists()
        else:
            rows = [self.group(field,k) for k in self.groups[field]]
        if query:
            rows = [t for t in rows if matches(t)]
        sort = request.get("sort",0)
        if sort == 1:
            return sorted(rows, key=lambda r:r["title"].casefold(),reverse=True)
        if sort == 2:
            return sorted(rows, key=lambda r:r.get("artist","").casefold())
        if sort == 3:
            return sorted(rows, key=lambda r:self.tracks.get(r["uri"],{}).get("added",""),reverse=True)
        if key is None and field in self.groups:
            return sorted(rows,key=lambda r:r["title"].casefold())
        return rows


def search_snapshot(rows, collections, favorites, recent, query, limit, cancelled):
    """Search a read-only view of the current MPD scan away from the control loop."""
    from heapq import nlargest
    q = normalize(query.strip())
    only_favorites = q in ("favorites","favoritas","favoritos","favorite","★")
    only_recent = q in ("recent","recentes","recently played")
    words = q.split()

    def matches():
        for item in rows:
            if cancelled.is_set():
                return
            uri = item["uri"]
            fav = uri in favorites
            played = recent.get(uri,0)
            if only_favorites or only_recent:
                if not (fav if only_favorites else played):
                    continue
                score = played + 1
            elif not q:
                score = played + int(fav)
            else:
                title = normalize(item["title"])
                text = normalize(" ".join(item[k] for k in ("title","album","artist","genre")))
                if not all(w in text for w in words):
                    continue
                score = 110 if q == title else 89 if title.startswith(q) else 75 if q in title else 51
            yield score,dict(item, favorite=fav, recent=bool(played))
        if q and not only_recent and not only_favorites:
            for item in collections:
                if cancelled.is_set():
                    return
                title = normalize(item["title"])
                if title and q in title:
                    yield (104 if title==q else 83 if title.startswith(q) else 66),item

    return [dict(item,score=score) for score,item in nlargest(limit,matches(),key=lambda pair:pair[0])]
