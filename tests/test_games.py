"""Local Steam metadata, no real launcher or user library involved."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"quickshell/apps/games/backend"))
import catalog


class Library(unittest.TestCase):
    def setUp(self):
        temp=tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home=Path(temp.name)
        self.steam=self.home/"Steam"
        self.lib=self.home/"Mídia local"
        (self.steam/"steamapps").mkdir(parents=True)
        (self.steam/"steamapps/libraryfolders.vdf").write_text(f'"libraryfolders" {{ "1" {{ "path" "{self.lib}" }} }}')
        (self.lib/"steamapps/common/Fixture").mkdir(parents=True)

    def put(self,appid="43",name="Lua",folder="Fixture",flags=4):
        (self.lib/"steamapps/appmanifest_43.acf").write_text(f'"AppState" {{ "name" "{name}" "appid" "{appid}" "StateFlags" "{flags}" "installdir" "{folder}" }}')
        return list(catalog.library(self.steam))

    def test_metadata(self):
        art=self.steam/"appcache/librarycache/43/library_600x900.jpg"
        art.parent.mkdir(parents=True)
        art.touch()
        game,=self.put(name='Céu \\"violeta\\"')
        self.assertEqual(game["title"],'Céu "violeta"')
        self.assertEqual(game["art"],art.as_uri())
        self.assertEqual(game["folder"],str(self.lib/"steamapps/common/Fixture"))

    def test_missing_or_uninstalled(self):
        self.assertFalse(self.put(folder="Absent"))
        self.assertFalse(self.put(flags=1))
        self.assertFalse(self.put(name="Steam Linux Runtime 3.0"))

    def test_invalid(self):
        for arg in [dict(appid="44"),dict(appid="-option"),dict(folder=".."),dict(folder="/"),dict(flags="oops")]:
            self.assertFalse(self.put(**arg))
        self.assertEqual(catalog.fields(self.home/"missing"),[])


if __name__=="__main__":
    unittest.main()
