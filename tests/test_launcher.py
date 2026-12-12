"""Disposable search roots and pure, cancellable MPD snapshots."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import threading
import unittest
from unittest.mock import patch

Q = Path(__file__).resolve().parents[1]/"quickshell"
sys.path[:0] = [str(Q/'utilities'),str(Q/'apps/music/backend')]
from files import results
from library import search_snapshot
from processes import processes


class Launcher(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)/'private'/'home'
        self.docs = self.home/'Documents'
        self.docs.mkdir(parents=True)
        env = patch.dict(os.environ, HOME=str(self.home), XDG_DATA_HOME=str(self.home/'.local/share'))
        env.start()
        self.addCleanup(env.stop)
        self.stop = threading.Event()

    def test_scopes(self):
        for d in ('.ssh','.hidden','blocked','private','ok'):
            sub = self.docs/d
            sub.mkdir()
            (sub/'Árvore "1"\n.md').touch()
        (self.docs/'arvore.key').touch()
        (self.docs/'arvore shortcut').symlink_to(self.docs/'ok')
        req = dict(query="arvore",roots=str(self.docs),exclude="blocked",limit=8)
        rows = results(req,self.stop)
        self.assertEqual([r['name'] for r in rows],['Árvore "1"\n.md'])
        self.assertEqual(len(results(dict(req,hidden=True),self.stop)),2)
        self.stop.set()
        self.assertFalse(results(req,self.stop))

    def test_music(self):
        row = dict(uri="one", title="25:00", artist="AURA", genre="Ambient", album="Céu Azul")
        def matches(text):
            return search_snapshot([row],[dict(title="Céu Azul",kind="album")],
                                   {"one"},{"one":95},text,5,self.stop)
        self.assertEqual(matches("ceu")[0]["kind"],"album")
        for query in ("recent","favoritas","25:00","aura azul","ambient"):
            self.assertEqual(matches(query)[0]['uri'],"one")
        self.stop.set()
        self.assertFalse(matches("aura"))

    def test_process(self):
        rows = processes(str(os.getpid()),2,self.stop)
        self.assertEqual(rows[0]['pid'],os.getpid())
        self.assertNotIn("cmdline",rows[0])
        self.stop.set()
        self.assertFalse(processes("",1,self.stop))

    @unittest.skipIf(os.geteuid()==0,"Files requires a desktop user")
    def test_application_output_is_not_a_file_event(self):
        root = str(self.home)
        env = dict(HOME=root, PATH=os.environ['PATH'], XDG_CONFIG_HOME=root,
                   XDG_DATA_HOME=root, XDG_CACHE_HOME=root, XDG_RUNTIME_DIR=root,
                   GIO_USE_VFS="local", GIO_USE_VOLUME_MONITOR="unix",
                   DBUS_SESSION_BUS_ADDRESS="unix:path="+root+"/none")
        apps = self.home/'applications'
        apps.mkdir()
        (apps/'fixture.desktop').write_text(
            '[Desktop Entry]\nType=Application\nName=Test\nExec=/usr/bin/echo from-child\n')
        path = self.docs/'file.txt'
        path.touch()
        command = [sys.executable,'-B',Q/'apps/files/backend/service.py',root]
        with subprocess.Popen(command,env=env,stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                              text=True) as worker:
            try:
                self.assertEqual(json.loads(worker.stdout.readline())["event"],"ready")
                print(json.dumps(dict(op="open",path=str(path),app="fixture.desktop")),
                      file=worker.stdin,flush=True)
                self.assertEqual(json.loads(worker.stdout.readline())["event"],"launched")
                rest,_ = worker.communicate(timeout=5)
                self.assertNotIn("from-child",rest)
            finally:
                if worker.poll() is None:
                    worker.terminate()

    def test_emoji_worker(self):
        with subprocess.Popen([sys.executable,"-B",Q/'shell/launcher/worker.py'],
                              stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True) as worker:
            def search(q):
                print(json.dumps(dict(op="emoji",token=3,query=q,limit=16,recent=["🥀"])),
                      file=worker.stdin,flush=True)
                reply=json.loads(worker.stdout.readline())
                self.assertEqual(reply['token'],3)
                self.assertNotIn('error',reply)
                return [r['e'] for r in reply['rows']]
            try:
                self.assertIn("🥀",search("flor murcha"))
                self.assertIn("🥀",search(""))
                self.assertLessEqual(len(search("a")),65)
                for value in ["🇧🇷","❤️","👩🏽‍💻"]:
                    self.assertIn(value,search(value))
            finally:
                worker.stdin.close()
                worker.wait(timeout=4)

    def test_worker(self):
        (self.docs/'fixture name').touch()
        requests = [dict(op="files",query="stale",roots=str(self.docs),limit=8,token=1),dict(op="cancel"),
                    dict(op="files",query="fixture",roots=str(self.docs),token=2)]
        with subprocess.Popen([sys.executable,"-B",Q/'shell/launcher/worker.py'],
                              stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True) as worker:
            try:
                for r in requests:
                    print(json.dumps(r),file=worker.stdin,flush=True)
                line = worker.stdout.readline()
                self.assertTrue(line)
                response = json.loads(line)
                self.assertEqual(response['token'],2)
                self.assertEqual(response['rows'][0]['name'],"fixture name")
            finally:
                worker.stdin.close()
                worker.wait(timeout=4)


if __name__ == '__main__':
    unittest.main()
