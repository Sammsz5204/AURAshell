"""Serialized local jobs. Publish complete entries with Linux RENAME_NOREPLACE."""
import ctypes
import datetime
import errno
import os
from pathlib import Path
import queue
import shutil
import stat
import tempfile
import threading
import time
from urllib.parse import quote, unquote

HOME = Path.home()
TRASH = Path(os.environ.get('XDG_DATA_HOME') or HOME/'.local/share')/'Trash'
libc = ctypes.CDLL(None, use_errno=True)
renameat2 = libc.renameat2
renameat2.argtypes = (ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint)
renameat2.restype = ctypes.c_int


def publish(src, dest):
    if renameat2(-100, os.fsencode(src), -100, os.fsencode(dest), 1):
        code = ctypes.get_errno()
        raise OSError(code, os.strerror(code), str(dest))


def entry(path):
    p = Path(path)
    if not p.is_absolute() or p.name in ('', '.', '..') or '\0' in str(p):
        raise ValueError('Caminho inválido')
    return p.parent.resolve(strict=True)/p.name


def child(parent, name):
    if name in ('', '.', '..') or '/' in name or '\0' in name:
        raise ValueError('Escolha um nome válido')
    return Path(parent).resolve(strict=True)/name


def revision(st):
    return f'{st.st_dev}:{st.st_ino}:{st.st_ctime_ns}'


def identity(p):
    s = p.lstat()
    return (s.st_dev, s.st_ino, s.st_size, s.st_mtime_ns, s.st_ctime_ns)


def exists(p):
    return os.path.lexists(p)


def volume(p):
    p = Path(p)
    while not os.path.ismount(p):
        p = p.parent
    return p


def private(path, create=False):
    if create:
        path.mkdir(mode=0o700, exist_ok=True)
    s = path.lstat()
    if not stat.S_ISDIR(s.st_mode) or s.st_uid != os.getuid() or s.st_mode & 0o022:
        raise PermissionError('Lixeira insegura')
    return path


def roots(mounts):
    yield TRASH, None
    for base in set(mounts):
        top = Path(base)
        if not os.path.ismount(top):
            continue
        shared = top/'.Trash'
        try:
            if not shared.is_symlink() and shared.stat().st_mode & stat.S_ISVTX:
                yield shared/str(os.getuid()), top
        except OSError:
            pass
        yield top/f'.Trash-{os.getuid()}', top


def trash_root(src):
    TRASH.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    if src.lstat().st_dev == TRASH.parent.stat().st_dev:
        return TRASH, None
    for root, base in roots([volume(src.parent)]):
        if base:
            try:
                return private(root, True), base
            except OSError:
                continue
    raise OSError('Este volume não oferece uma lixeira gravável')


def discard(src):
    root, top = trash_root(src)
    private(root, True)
    info = private(root/'info', True)
    files = private(root/'files', True)
    if root.resolve().is_relative_to(src) or src.is_relative_to(root.resolve()):
        raise ValueError('Destino da lixeira inválido')
    original = src.relative_to(top) if top else src
    date = datetime.datetime.now().isoformat(timespec='seconds')
    text = '[Trash Info]\nPath=' + quote(str(original)) + '\nDeletionDate=' + date + '\n'
    stem = os.fsencode(src.name)[:225].decode(errors='ignore') or 'item'
    for i in range(100000):
        name = stem if not i else f'{stem}.{i}'
        meta = info/(name+'.trashinfo')
        target = files/name
        if exists(target):
            continue
        try:
            handle = meta.open('x', encoding='utf-8')
        except FileExistsError:
            continue
        try:
            with handle:
                handle.write(text)
                handle.flush()
                os.fsync(handle.fileno())
            publish(src, target)
            return target, meta
        except BaseException:
            meta.unlink(missing_ok=True)
            raise
    raise OSError('Lixeira cheia')


def trashed(mounts):
    for root, base in roots(mounts):
        try:
            private(root)
            private(root/'info')
            files = private(root/'files')
            entries = list(files.iterdir())
        except OSError:
            continue
        for item in entries:
            try:
                meta = root/'info'/(item.name+'.trashinfo')
                st = meta.lstat()
                if not stat.S_ISREG(st.st_mode) or st.st_size > 65536:
                    continue
                lines = meta.read_text().splitlines()
                if not lines or lines[0] != '[Trash Info]':
                    continue
                fields = dict(line.split('=', 1) for line in lines[1:] if '=' in line)
                origin = Path(unquote(fields['Path'], errors='strict'))
                if '..' in origin.parts or not origin.name:
                    continue
                if base:
                    if origin.is_absolute() and not origin.is_relative_to(base):
                        continue
                    origin = base/origin
                if origin.is_absolute():
                    yield item, origin, fields.get('DeletionDate',''), meta
            except (KeyError, OSError, ValueError):
                continue


def snapshot(path, check):
    """Never recurse through a symlink or cross a nested mount."""
    result = {}
    def walk(p):
        check()
        s = p.lstat()
        if not (stat.S_ISDIR(s.st_mode) or stat.S_ISREG(s.st_mode) or stat.S_ISLNK(s.st_mode)):
            raise ValueError('Tipo de arquivo especial não suportado')
        result[p.relative_to(path)] = identity(p)
        if stat.S_ISDIR(s.st_mode):
            if os.path.ismount(p):
                raise ValueError('A pasta contém um ponto de montagem')
            for item in p.iterdir():
                walk(item)
    walk(path)
    return result


def remove_tree(path):
    if stat.S_ISDIR(path.lstat().st_mode):
        shutil.rmtree(path)
    else:
        path.unlink()


class Cancelled(Exception):
    pass


class Job:
    def __init__(self, job_id, request, event):
        self.id, self.r, self.event = job_id, request, event
        self.stop = threading.Event()
        self.gate = threading.Event()
        self.gate.set()
        self.answers = queue.Queue()
        self.all = None
        self.bytes = self.total = self.skipped = self.completed = 0
        self.last = self.started = time.monotonic()
        self.undo = []
        self.paused_at = None
        self.name = ''

    def report(self, state, **extra):
        elapsed = max(.001, (self.paused_at or time.monotonic())-self.started)
        if state == 'running' and self.paused_at:
            state = 'paused'
        self.event('job', id=self.id, state=state, name=self.name, kind=self.r['kind'],
                   done=self.bytes, total=self.total, speed=round(self.bytes/elapsed),
                   completed=self.completed, skipped=self.skipped, **extra)

    def check(self):
        self.gate.wait()
        if self.stop.is_set():
            raise Cancelled()

    def control(self, action, every=False):
        if action == 'cancel':
            self.stop.set()
            self.gate.set()
            self.answers.put('cancel')
        elif action == 'pause' and not self.paused_at:
            self.paused_at = time.monotonic()
            self.gate.clear()
            self.report('paused')
        elif action == 'resume' and self.paused_at:
            self.started += time.monotonic() - self.paused_at
            self.paused_at = None
            self.gate.set()
            self.report('running')
        elif action in ('keep','skip','replace'):
            if every:
                self.all = action
            self.answers.put(action)

    def destination(self, src, dest, duplicate=False):
        if not exists(dest):
            return dest, None
        changed = identity(dest)
        answer = 'keep' if duplicate else self.all
        if not answer:
            self.report('conflict', target=str(dest), source=str(src))
            answer = self.answers.get()
            self.check()
            self.report('running')
        if answer == 'skip':
            self.skipped += 1
            return None, None
        if answer == 'replace':
            if src == dest or src.is_relative_to(dest) or dest == HOME or os.path.ismount(dest):
                raise ValueError('Não é possível substituir a origem')
            return dest, changed
        for i in range(1,100000):
            other = dest.with_name(f'{dest.stem} ({i}){dest.suffix}')
            if not exists(other):
                return other, None
        raise ValueError('Escolha outro nome')

    def commit(self, temp, dest, replacing):
        self.check()
        # A replacement preserves the old destination in Trash. A concurrent
        # third party cannot be overwritten even between these two renames.
        saved = None
        if replacing:
            if identity(dest) != replacing:
                raise ValueError('O destino mudou. Tente novamente.')
            saved = discard(dest)
        try:
            publish(temp, dest)
        except BaseException:
            if saved and not exists(dest):
                publish(saved[0], dest)
                saved[1].unlink()
            raise

    def copy_tree(self, src, dst, records):
        for part, expected in records.items():
            self.check()
            p, out = src/part, dst/part
            if identity(p) != expected:
                raise ValueError('O arquivo de origem mudou')
            kind = p.lstat().st_mode
            if stat.S_ISDIR(kind):
                out.mkdir(mode=0o700)
            elif stat.S_ISLNK(kind):
                out.symlink_to(os.readlink(p))
            else:
                with os.fdopen(os.open(p, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK),'rb') as reader, out.open('xb') as writer:
                    if not stat.S_ISREG(os.fstat(reader.fileno()).st_mode):
                        raise ValueError('Tipo de arquivo alterado')
                    while True:
                        self.check()
                        chunk = reader.read(1024*1024)
                        if not chunk:
                            break
                        writer.write(chunk)
                        self.bytes += len(chunk)
                        if time.monotonic()-self.last >= .12:
                            self.last = time.monotonic()
                            self.report('running')
                    writer.flush()
                    os.fsync(writer.fileno())
        for part in reversed(records):
            p, out = src/part, dst/part
            if not p.is_symlink():
                shutil.copystat(p, out, follow_symlinks=False)
                # Never propagate privilege bits to a newly owned copy.
                os.chmod(out, stat.S_IMODE(out.stat().st_mode) & 0o777, follow_symlinks=False)

    def transfer(self, src, dest, replacing, move, records=None):
        if dest.is_relative_to(src):
            raise ValueError('Não é possível colocar uma pasta dentro dela mesma')
        if move and src.lstat().st_dev == dest.parent.stat().st_dev:
            self.commit(src, dest, replacing)
        else:
            if records is None:
                records = snapshot(src, self.check)
            with tempfile.TemporaryDirectory(prefix='.aura-transfer-', dir=dest.parent) as staging:
                tmp = Path(staging)/'content'
                self.copy_tree(src, tmp, records)
                if snapshot(src, self.check) != records:
                    raise ValueError('A origem mudou durante a transferência')
                self.commit(tmp, dest, replacing)
            if move:
                # Cross-device moves keep the original recoverable. Never
                # recursively unlink a source after a partial or failed copy.
                if snapshot(src, lambda: None) != records:
                    raise ValueError('Cópia pronta. A origem mudou e foi mantida.')
                try:
                    discard(src)
                except (OSError, ValueError) as e:
                    raise ValueError('Cópia pronta. A origem foi mantida. '+str(e)) from e
        if not replacing:
            self.remember('move' if move else 'created', dest, src)

    def remember(self, kind, path, previous=None, meta=None):
        # A modified subtree must never be silently rolled back.
        fingerprint = snapshot(path, lambda: None) if kind == 'created' else identity(path)
        self.undo.append((kind, path, fingerprint, previous, meta))

    def reverse(self, record):
        kind, path, saved, old, meta = record
        self.name = path.name
        if entry(path) != path or (kind != 'created' and entry(old) != old):
            raise ValueError('O diretório mudou. Desfazer bloqueado.')
        if (snapshot(path, self.check) if kind == 'created' else identity(path)) != saved:
            raise ValueError('O item foi alterado. Desfazer bloqueado.')
        if kind == 'created':
            discard(path)
        elif exists(old):
            raise FileExistsError('O caminho original está ocupado')
        else:
            self.transfer(path, old, None, True)
            if meta:
                meta.unlink(missing_ok=True)

    def run(self, history, mounts):
        kind = self.r['kind']
        self.started = time.monotonic()
        self.check()
        self.report('running')
        if kind == 'undo':
            if not history:
                raise ValueError('Nada para desfazer')
            last = history[-1]
            while last:
                self.check()
                try:
                    self.reverse(last[-1])
                except (ValueError, FileNotFoundError):
                    # A stale fingerprint cannot become valid again.
                    last.pop()
                    if not last:
                        history.pop()
                    raise
                last.pop()
                self.completed += 1
            history.pop()
            return
        # A confirmation applies only to the item shown in the dialog.
        # Compare string revisions to avoid 64-bit precision loss in QML.
        expected = self.r.get('revisions') or {}
        sources = {}
        for raw in self.r.get('paths', []):
            self.check()
            source = entry(raw)
            if expected.get(raw) and revision(source.lstat()) != expected[raw]:
                raise ValueError('O item mudou desde a seleção. Confira e tente novamente.')
            sources[source] = expected.get(raw)
        target = self.r.get('dest', '')
        label = self.r.get('name', '')
        if kind in ('mkdir','touch'):
            dest = child(target, label)
            if kind == 'mkdir':
                dest.mkdir()
            else:
                dest.open('x').close()
            self.remember('created',dest)
            self.completed = 1
            return
        if kind in ('rename', 'permissions') and len(sources) != 1:
            raise ValueError('Selecione um único item')
        if not sources or any(p == HOME or os.path.ismount(p) for p in sources):
            raise ValueError('Seleção inválida ou protegida')
        if kind in ('delete','purge') and self.r.get('confirmed') is not True:
            raise ValueError('Confirme a exclusão permanente')
        trash = {p:(origin,meta) for p,origin,date,meta in trashed(mounts)} if kind in ('restore','purge') else {}
        if kind in ('copy','move','duplicate','link'):
            parent = Path(target).resolve(strict=True)
            if not parent.is_dir():
                raise NotADirectoryError(str(parent))
        plans = []
        for src in sources:
            self.check()
            self.name = src.name
            if sources[src] and revision(src.lstat()) != sources[src]:
                raise ValueError('O item mudou desde a seleção.')
            stamp = identity(src)
            meta = None
            if kind in ('restore','purge'):
                if src not in trash:
                    raise ValueError('Item indisponível na lixeira')
                original, meta = trash[src]
                dest = entry(original) if kind == 'restore' else None
            elif kind == 'rename':
                dest = child(src.parent, label)
            elif kind in ('copy','move','duplicate','link'):
                dest = parent/src.name
            else:
                dest = None
            records = None
            if dest:
                if kind in ('rename','move') and dest == src:
                    self.skipped += 1
                    continue
                if dest != src and dest.is_relative_to(src):
                    raise ValueError('Pasta de destino dentro da origem')
                if kind in ('copy','duplicate') or (kind != 'link' and dest.parent.stat().st_dev != src.lstat().st_dev):
                    records = snapshot(src, self.check)
                    self.total += sum(val[2] for key,val in records.items() if stat.S_ISREG((src/key).lstat().st_mode))
            plans.append((src,dest,stamp,records,meta))
        self.report('running')
        for src,dest,stamp,records,meta in plans:
            self.check()
            self.name = src.name
            if dest:
                dest,replacing = self.destination(src,dest,kind=='duplicate' or dest==src)
                if not dest:
                    continue
            self.check()
            if identity(src) != stamp:
                raise ValueError('A origem mudou desde a seleção')
            if kind == 'trash':
                p,info = discard(src)
                self.remember('trash',p,src,info)
            elif kind in ('purge','delete'):
                if src.is_dir() and not src.is_symlink():
                    snapshot(src, self.check)
                remove_tree(src)
                if meta:
                    meta.unlink(missing_ok=True)
            elif kind == 'link':
                with tempfile.TemporaryDirectory(dir=dest.parent,prefix='.aura-link-') as td:
                    tmp = Path(td)/'link'
                    tmp.symlink_to(src)
                    self.commit(tmp,dest,replacing)
                if not replacing:
                    self.remember('created', dest)
            elif kind == 'permissions':
                if src.is_symlink() or src.lstat().st_uid != os.getuid() or not stat.S_ISREG(src.lstat().st_mode) and not src.is_dir():
                    raise PermissionError('Permissão negada')
                if len(label)!=3 or any(c not in '01234567' for c in label):
                    raise ValueError('Use três dígitos de 0 a 7')
                os.chmod(src,int(label,8),follow_symlinks=False)
            elif kind in ('copy','move','duplicate','rename','restore'):
                self.transfer(src,dest,replacing,kind in ('move','rename','restore'),records)
                if meta:
                    meta.unlink(missing_ok=True)
                    self.undo.clear()
            else:
                raise ValueError('Operação desconhecida')
            if meta:
                # A restored/purged trash record has no further undo target.
                for group in history:
                    group[:] = [record for record in group if record[-1] != meta]
                history[:] = [group for group in history if group]
            self.completed += 1


class Manager:
    def __init__(self, event):
        self.event = event
        self.history = []
        self.jobs = {}
        self.tasks = queue.Queue()
        self.mounts = set()
        threading.Thread(target=self.worker,daemon=True).start()

    def enqueue(self, data):
        if any(j.r == data for j in list(self.jobs.values())):
            raise ValueError('Operação já na fila')
        job = Job(str(time.monotonic_ns()),data,self.event)
        self.jobs[job.id] = job
        job.report('queued')
        self.tasks.put(job)

    def worker(self):
        while True:
            job = self.tasks.get()
            state, error = 'done', ''
            try:
                job.run(self.history, self.mounts)
            except Cancelled:
                state = 'cancelled'
            except Exception as e:
                state, error = 'error', str(e)
            if job.undo and job.r['kind'] != 'undo':
                self.history.append(job.undo)
                del self.history[:-20]
            self.jobs.pop(job.id,None)
            job.report(state, error=error, undo=len(self.history))
            self.tasks.task_done()
