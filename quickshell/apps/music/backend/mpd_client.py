"""Small, UTF-8 MPD client. One idle subscription, short-lived control sessions."""
import os
import socket
from pathlib import Path


class CommandError(Exception):
    pass


def quoted(value):
    value = str(value)
    if any(c in value for c in "\r\n\0"):
        raise ValueError("Nome inválido para o MPD")
    return '"' + value.replace('\\', '\\\\').replace('"', '\\"') + '"'


class Client:
    def __enter__(self):
        host = os.getenv("MPD_HOST", "127.0.0.1")
        password, _, host = host.rpartition("@")
        if host.startswith("/"):
            self.sock = socket.socket(socket.AF_UNIX)
            self.sock.settimeout(4)
            self.sock.connect(host)
        else:
            self.sock = socket.create_connection((host, int(os.getenv("MPD_PORT", 6600))), 4)
        self.stream = self.sock.makefile("rb")
        try:
            if not self.stream.readline().startswith(b"OK MPD "):
                raise OSError("MPD indisponível")
            if password:
                self.call("password", password)
            return self
        except Exception:
            self.__exit__()
            raise

    def __exit__(self, *args):
        self.stream.close()
        self.sock.close()

    def lines(self, cmd, *args):
        request = " ".join([cmd, *map(quoted, args)]) + "\n"
        self.sock.sendall(request.encode())
        yield from self.response()

    def add_batch(self, uris):
        # Bounded batches avoid one round trip per track on large selections.
        for start in range(0, len(uris), 128):
            lines = ["command_list_begin"]
            lines.extend("addid " + quoted(u) for u in uris[start:start + 128])
            lines.append("command_list_end")
            self.sock.sendall(("\n".join(lines) + "\n").encode())
            for key, value in self.response():
                if key == "id":
                    yield value

    def response(self):
        while True:
            line = self.stream.readline()
            if not line:
                raise OSError("MPD desconectado")
            if line == b"OK\n":
                return
            if line.startswith(b"ACK "):
                raise CommandError(line.decode(errors="replace").split("}", 1)[-1].strip())
            key, _, value = line[:-1].decode(errors="replace").partition(": ")
            if key == "binary":
                length = int(value)
                if length > 8 * 1024 * 1024:
                    raise ValueError("Capa grande demais")
                value = self.stream.read(length)
                if self.stream.read(1) != b"\n":
                    raise OSError("Capa incompleta")
            yield key.lower(), value

    def call(self, *args):
        return dict(self.lines(*args))

    def tracks(self, *args):
        row = {}
        for key, value in self.lines(*args):
            if key in ("file", "directory", "playlist"):
                if "file" in row:
                    yield track(row)
                row = {}
            row.setdefault(key, value)
        if "file" in row:
            yield track(row)

    def picture(self, uri):
        for command in ("readpicture", "albumart"):
            data = bytearray()
            try:
                while True:
                    chunk = self.call(command, uri, len(data))
                    if not chunk.get("binary") or int(chunk.get("size", 0)) > 16 * 1024 * 1024:
                        break
                    data.extend(chunk["binary"])
                    if len(data) >= int(chunk["size"]):
                        return bytes(data)
            except CommandError:
                continue
        return b""


def track(raw):
    uri = raw.get("file", "")
    if not uri:
        return {}
    name = Path(uri).stem.strip()
    artist, sep, title = name.partition(" - ")
    return dict(uri=uri, title=raw.get("title") or title.strip() or name,
                artist=raw.get("artist") or (artist if sep else ""),
                album=raw.get("album", ""), albumArtist=raw.get("albumartist") or raw.get("artist", ""),
                folder=str(Path(uri).parent), genre=raw.get("genre", ""),
                added=raw.get("added") or raw.get("last-modified", ""),
                stamp=raw.get("last-modified", ""), number=raw.get("track", "").split("/")[0],
                disc=raw.get("disc", "").split("/")[0], length=float(raw.get("duration") or raw.get("time") or 0),
                qid=raw.get("id",""), pos=int(raw.get("pos", -1)))
