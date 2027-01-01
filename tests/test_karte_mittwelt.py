import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest


class KarteMittweltTest(unittest.TestCase):
    def test_output_is_in_mudlet_src_regardless_of_working_directory(self):
        source = pathlib.Path(__file__).resolve().parents[1] / "tools" / "karte_mittwelt.py"
        with tempfile.TemporaryDirectory() as tmp:
            root = pathlib.Path(tmp)
            script = root / "repo" / "tools" / source.name
            script.parent.mkdir(parents=True)
            shutil.copyfile(source, script)
            output_dir = root / "repo" / "mudlet" / "src"
            output_dir.mkdir(parents=True)
            mittwelt = root / "mittwelt"
            for area in ("waeldchen", "entenweiler"):
                for directory, filename in (("sys", "vc.h"), ("room", "dmaker.c")):
                    path = mittwelt / area / directory / filename
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_text("", encoding="utf-8")

            subprocess.run(
                [sys.executable, str(script), str(mittwelt)],
                cwd=root,
                check=True,
                capture_output=True,
                text=True,
            )

            output = (output_dir / "04_karte.lua").read_text(encoding="utf-8")
            self.assertIn("EL.karte = {", output)
            self.assertIn("gilden/abenteurer/gilde:entenweiler", output)
            self.assertFalse((root / "repo" / "src" / "04_karte.lua").exists())


if __name__ == "__main__":
    unittest.main()
