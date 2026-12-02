import importlib.util
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "update-headphone-catalog.py"
spec = importlib.util.spec_from_file_location("headphone_catalog", SCRIPT)
catalog = importlib.util.module_from_spec(spec)
spec.loader.exec_module(catalog)


class HeadphoneCatalogTests(unittest.TestCase):
    def test_parser_rejects_reordered_bands_or_unexpected_width(self):
        with tempfile.TemporaryDirectory() as tmp:
            profile = Path(tmp) / "Example FixedBandEQ.txt"
            lines = ["Preamp: -6.0 dB"] + [
                f"Filter {i}: ON PK Fc {hz} Hz Gain 2.5 dB Q 1.41"
                for i, hz in enumerate(catalog.CENTERS, 1)
            ]
            profile.write_text("\n".join(lines))
            self.assertEqual(catalog.read_gains(profile), [-6.0] + [2.5] * 10)
            for incorrect in ["Q 0.71", "Q 1.414"]:
                profile.write_text("\n".join(lines).replace("Q 1.41", incorrect, 1))
                with self.assertRaises(ValueError):
                    catalog.read_gains(profile)
            lines[1], lines[2] = lines[2], lines[1]
            profile.write_text("\n".join(lines))
            with self.assertRaises(ValueError):
                catalog.read_gains(profile)

    def test_indexes_preserve_distinct_variants_and_reject_duplicate_paths(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            index = root / "INDEX.md"
            rows = ["- [Model (ANC On)](./Lab/Model%20%28ANC%20On%29) by Lab",
                    "- [Model (ANC Off)](./Lab/Model%20%28ANC%20Off%29) by Lab"]
            index.write_text("\n".join(rows))
            self.assertEqual(catalog.index(root, index.name),
                             {"Lab/Model (ANC On)": "Model (ANC On)", "Lab/Model (ANC Off)": "Model (ANC Off)"})
            index.write_text("\n".join(rows + rows))
            with self.assertRaises(ValueError):
                catalog.index(root, index.name)
