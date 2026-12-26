"""Exercise Xcode's catalog pipeline on a clean Mac runner with tiny synthetic fixtures."""
import base64
import hashlib
import pathlib
import tempfile
import unittest

from verify_assets import DEFAULT_MANIFEST, parse_manifest, verify_assets


class CatalogTests(unittest.TestCase):
    def test_invalid_sources(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            manifest = root / "fixture.sha256"
            manifest.write_text(hashlib.sha256(b"fixture").hexdigest() + "  demo.png\n")
            self.assertEqual(verify_assets(root, manifest), ([], ["demo.png"], []))
            (root / "demo.png").write_bytes(b"wrong")
            self.assertEqual(verify_assets(root, manifest), ([], [], ["demo.png"]))

    def test_synthetic_catalog(self):
        output = pathlib.Path("build/Brand/Kojaya.xcassets")
        if output.exists():
            self.skipTest("Preserve existing local build assets")
        png = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")
        webp = base64.b64decode("UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==")
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            manifest = root / "synthetic.sha256"
            rows = []
            for _, relative in parse_manifest(DEFAULT_MANIFEST):
                path = root / pathlib.Path(relative).name
                payload = webp if path.suffix == ".webp" else png
                path.write_bytes(payload)
                rows.append(f"{hashlib.sha256(payload).hexdigest()}  {path.name}")
            manifest.write_text("\n".join(rows))
            matched, missing, mismatched = verify_assets(root, manifest, xcassets_dir=output)
            self.assertEqual((len(matched), missing, mismatched), (11, [], []))
            self.assertEqual(len(list(output.glob("*.imageset/*.png"))), 10)
            self.assertTrue((output / "AppIcon.appiconset/logo_k.png").is_file())


if __name__ == "__main__":
    unittest.main()
