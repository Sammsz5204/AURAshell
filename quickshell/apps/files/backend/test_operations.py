"""Run with python3 -B quickshell/apps/files/backend/test_operations.py. All writes use fixtures."""
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import operations as fs


class Safety(unittest.TestCase):
    def setUp(self):
        sandbox = tempfile.TemporaryDirectory()
        self.addCleanup(sandbox.cleanup)
        self.root = Path(sandbox.name)
        trash = patch.object(fs, 'TRASH', self.root/'store/Trash')
        trash.start()
        self.addCleanup(trash.stop)
        self.dest = self.root/'destination'
        self.dest.mkdir()
        self.src = self.root/'a "quote" ; 🌿\n.txt'
        self.src.write_bytes(b'original')
        self.history = []

    def job(self, kind, *paths, decide='keep', **kwargs):
        def receive(event, **values):
            if values['state'] == 'conflict':
                job.control(decide, True)
        job = fs.Job('test', dict(kind=kind, paths=list(map(str, paths)),
                                  dest=str(self.dest), **kwargs), receive)
        job.run(self.history, [])
        if job.undo and kind != 'undo':
            self.history.append(job.undo)

    def test_conflicts(self):
        dest = self.dest/self.src.name
        dest.write_bytes(b'old')
        self.job('copy', self.src, decide='skip')
        self.assertEqual(dest.read_bytes(), b'old')
        self.job('copy', self.src)
        self.assertEqual(len(list(self.dest.iterdir())), 2)
        self.job('copy', self.src, decide='replace')
        self.assertEqual(dest.read_bytes(), b'original')
        self.assertEqual(next(fs.trashed([]))[0].read_bytes(), b'old')

    def test_restore_and_undo(self):
        self.job('trash', self.src)
        item, original, date, _ = next(fs.trashed([]))
        self.assertTrue(date)
        self.assertEqual(original, self.src)
        self.job('restore', item)
        self.assertFalse(self.history)
        self.job('rename', self.src, name='new')
        self.job('undo')
        self.job('move', self.src)
        self.job('undo')
        self.assertEqual(self.src.read_bytes(), b'original')

    def test_stale_delete_and_changed_copy(self):
        self.job('copy', self.src)
        dest = self.dest/self.src.name
        before = fs.revision(dest.lstat())
        dest.write_bytes(b'changes')
        with self.assertRaises(ValueError):
            self.job('undo')
        with self.assertRaises(ValueError):
            self.job('delete', dest)
        with self.assertRaises(ValueError):
            self.job('delete', dest, confirmed=True, revisions={str(dest): before})
        self.assertEqual(dest.read_bytes(), b'changes')

    def test_links_and_self_move(self):
        folder = self.root/'nested'
        folder.mkdir()
        (folder/'loop').symlink_to(folder)
        (folder/'broken').symlink_to('missing')
        self.job('copy', folder)
        for name in ('loop', 'broken'):
            self.assertEqual(os.readlink(folder/name), os.readlink(self.dest/folder.name/name))
        self.dest = folder
        with self.assertRaises(ValueError):
            self.job('move', folder)

    def test_interrupted_publish(self):
        self.src.write_bytes(bytes(3 * 1024 * 1024))
        job = fs.Job('test', dict(kind='copy', paths=[str(self.src)], dest=str(self.dest)), lambda *a, **kw: None)
        original = job.check
        def interrupt():
            if job.bytes:
                job.control('cancel')
            original()
        job.check = interrupt
        with self.assertRaises(fs.Cancelled):
            job.run([], [])
        self.assertEqual(list(self.dest.iterdir()), [])
        self.assertEqual(self.src.stat().st_size, 3 * 1024 * 1024)


if __name__ == '__main__':
    unittest.main()
