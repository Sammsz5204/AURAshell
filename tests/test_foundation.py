"""Disposable migration, lifecycle, palette, and music fixtures."""
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT/'scripts'), str(ROOT/'quickshell/apps/music/backend'),str(ROOT/'quickshell')]
import assets
import install
import metrics
import palette
import service


class Migration(unittest.TestCase):
    def setUp(self):
        sandbox = tempfile.TemporaryDirectory()
        self.addCleanup(sandbox.cleanup)
        self.temp = Path(sandbox.name)
        self.config = self.temp/'config'
        self.config.mkdir()
        self.new = self.temp/'new'
        self.old = self.temp/'old'
        self.backups = self.temp/'recovery'
        for root in (self.new,self.old):
            for name in install.NAMES:
                (root/name).mkdir(parents=True)
            for name in (*install.MARKERS,'quickshell/utilities/keys.lua','hypr/colors.conf',
                         'hypr/colors.lua','kitty/colors.conf','quickshell/gtk-palette.css'):
                file = root/name
                file.parent.mkdir(parents=True,exist_ok=True)
                file.write_text('fixture')
        (self.old/'quickshell/Colors.qml').write_text('readonly property color bg: "#baC012"')
        for name in install.NAMES:
            (self.config/name).symlink_to(Path('../old')/name)

    def apply(self,allow=False):
        return install.install(self.new,self.config,self.backups,allow)

    def test_idempotent_round_trip(self):
        journal = self.apply()
        self.assertEqual(json.loads((self.new/'quickshell/palette.generated.json').read_text()),{'bg':'#baC012'})
        self.assertIsNone(self.apply())
        self.assertEqual(install.restore(journal,self.config),8)
        self.assertEqual(install.restore(journal,self.config),0)
        for name in install.NAMES:
            self.assertEqual(os.readlink(self.config/name),'../old/'+name)

    def test_unrelated_directory_and_restore(self):
        d = self.config/'kitty'
        d.unlink()
        d.mkdir()
        (d/'sentinel').write_text('untouched')
        with self.assertRaises(ValueError):
            self.apply()
        journal = self.apply(True)
        install.restore(journal,self.config)
        self.assertEqual((d/'sentinel').read_text(),'untouched')

    def test_later_edit_blocks_restore(self):
        journal = self.apply()
        install.replace_link(self.config/'scripts','../different')
        with self.assertRaises(ValueError):
            install.restore(journal,self.config)
        self.assertEqual(os.readlink(self.config/'scripts'),'../different')
        self.assertEqual((self.config/'hypr').resolve(),self.new/'hypr')

    def test_interrupted_install_reverts_previous_links(self):
        real = install.replace_link
        def interrupt(dest,source):
            if dest.name=='scripts':
                raise OSError('injected interruption')
            real(dest,source)
        with patch.object(install,'replace_link',interrupt), self.assertRaises(OSError):
            self.apply()
        self.assertTrue(all((self.config/n).resolve()==self.old/n for n in install.NAMES))

    def test_existing_checkout_never_cloned(self):
        with patch.object(Path,'home',return_value=self.temp), patch.object(install.sp,'run') as git:
            self.new.rename(self.temp/'AURAshell')
            self.assertEqual(install.checkout(clone=True),self.temp/'AURAshell')
            git.assert_not_called()

    def test_palette_changes_only_once(self):
        image = ROOT/'tests/harness/fixture.jpg'
        self.assertEqual(palette.wallpaper(f'path = {image}'),image)
        self.assertEqual(palette.generate(self.new,image),(True,True))
        outputs = {p:p.stat().st_mtime_ns for p in self.new.rglob('*.generated.*')}
        self.assertEqual(len(outputs),4)
        self.assertEqual(palette.generate(self.new,image),(False,False))
        self.assertTrue(all(p.stat().st_mtime_ns==stamp for p,stamp in outputs.items()))

    def test_unreadable_sensor(self):
        with patch.object(metrics,'HWMON',self.temp):
            (self.temp/'hwmon0').mkdir()
            self.assertIsNone(metrics.temperature_sensor())


class Music(unittest.TestCase):
    def test_timed_lyrics(self):
        rows = assets.parse_lyrics('[offset:50]\n[00:02.10][00:01.05]first')
        self.assertEqual(len(rows),2)
        self.assertAlmostEqual(rows[0]['at'],1.0)
        self.assertAlmostEqual(rows[1]['at'],2.05)

    def test_song_id_gates_metadata_reuse(self):
        song = dict(uri='a.flac',qid='5',playing=True)
        player = Mock(now=song,history=False,open=False)
        status = dict(songid='5',state='pause',volume='20',random='0',repeat='0',playlistlength='1')
        with patch.object(service,'Client') as factory, patch.object(service,'send'):
            client = factory.return_value.__enter__.return_value
            client.call.side_effect = lambda key: status if key=='status' else dict(file='b.flac',id='6')
            service.Service.snapshot(player,['mixer'])
            client.call.assert_called_once_with('status')
            self.assertFalse(player.now['playing'])
            self.assertEqual(player.now['volume'],20)
            status['songid']='6'
            service.Service.snapshot(player,['options'])
            self.assertEqual(player.now['uri'],'b.flac')
            player.cover.assert_called_once()


if __name__=='__main__':
    unittest.main()
