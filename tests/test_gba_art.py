import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "scripts"))
import gba_art  # noqa: E402


class GbaArt(unittest.TestCase):
    def test_a_files_regions_come_first(self):
        self.assertEqual(gba_art.file_regions("Golden Sun (USA, Europe).zip")[:2], ["North America", "United States"])
        self.assertIn("Europe", gba_art.file_regions("Golden Sun (USA, Europe).zip"))
        self.assertEqual(gba_art.file_regions("Mother 3 (Japan) [T-En].zip"), ["Japan"])
        imgs = [{"Type": "Box - Front", "Region": "Japan", "FileName": "j"}, {"Type": "Box - Front", "Region": "Europe", "FileName": "e"},
                {"Type": "Box - Front - Reconstructed", "Region": "North America", "FileName": "r"}]
        self.assertEqual(gba_art.pick(imgs, gba_art.TYPES["front"], ["Europe"])["FileName"], "e")
        self.assertEqual(gba_art.pick(imgs, gba_art.TYPES["front"], [])["FileName"], "e")   # a real box before a reconstruction
        self.assertIsNone(gba_art.pick(imgs, gba_art.TYPES["spine"], []))

    def test_names_match_launchbox_titles(self):
        games = {"1": {"Name": "The Legend of Zelda: The Minish Cap"}, "2": {"Name": "Rhythm Tengoku"}}
        find = gba_art.matcher(games, {"2": ["Rhythm Heaven Advance"]})
        self.assertEqual(find("Legend of Zelda, The - The Minish Cap (Europe) (En,Fr,De,Es,It).zip"), "1")
        self.assertEqual(find("Rhythm Heaven Advance - Ex-Director's Cut (Japan) [T-En].zip"), "2")
        self.assertIsNone(find("uCity Advance (World) (Unl).zip"))

    def test_details(self):
        self.assertEqual(gba_art.released("2001-06-11T00:00:00-07:00"), "11/06/2001")
        self.assertEqual(gba_art.youtube_id("https://www.youtube.com/watch?v=dQw4w9WgXcQ"), "dQw4w9WgXcQ")
        self.assertEqual(gba_art.title_id(bytes(0xAC) + b"AMTE" + bytes(0xC) + b"\x01" + bytes(3)), "0BA0414D544501" + "00")

    @unittest.skipUnless(__import__("importlib").util.find_spec("PIL"), "needs Pillow")
    def test_a_european_legal_side_is_no_spine(self):
        from PIL import Image
        legal = Image.new("RGB", (60, 330), (40, 40, 160))
        legal.paste((250, 250, 250), (5, 20, 55, 130))
        self.assertTrue(gba_art.legal_flap(legal))
        self.assertFalse(gba_art.legal_flap(Image.new("RGB", (60, 330), (40, 40, 160))))


if __name__ == "__main__":
    unittest.main()
