#!/usr/bin/env python3
"""Test dei soli parser/funzioni pure degli strumenti Android (nessun SDK richiesto).

Uso: python3 tools/test_android_tools.py
NON prova l'export né la verifica su un APK reale: quello avviene solo nel workflow.
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "android"))
import setup_android  # noqa: E402
import verify_apk  # noqa: E402

BADGING = """package: name='com.belowzero.game.debug' versionCode='1' versionName='0.2.8' platformBuildVersionCode='36'
sdkVersion:'24'
targetSdkVersion:'36'
uses-gl-es:'0x30000'
native-code: 'arm64-v8a'
"""


class AndroidToolsTest(unittest.TestCase):
    def test_badging(self):
        i = verify_apk.parse_badging(BADGING)
        self.assertEqual(i["package"], "com.belowzero.game.debug")
        self.assertEqual((i["min_sdk"], i["target_sdk"], i["gl_es"]), (24, 36, 0x30000))
        self.assertEqual(i["native_code"], ["arm64-v8a"])

    def test_orientation(self):
        tree = "      A: http://schemas.android.com/apk/res/android:screenOrientation(0x0101001e)=(type 0x10)0x1"
        self.assertTrue(verify_apk.is_portrait(verify_apk.parse_orientation(tree)))
        land = "A: android:screenOrientation(0x0101001e)=(type 0x10)0x0"
        self.assertFalse(verify_apk.is_portrait(verify_apk.parse_orientation(land)))
        self.assertFalse(verify_apk.is_portrait(verify_apk.parse_orientation("nulla")))
        self.assertTrue(verify_apk.is_portrait(verify_apk.parse_orientation('A: android:screenOrientation(0x0101001e)="portrait"')))
        self.assertTrue(verify_apk.is_portrait(verify_apk.parse_orientation("A: android:screenOrientation(0x0101001e)=1")))

    def test_xml_ints(self):
        tree = (
            "A: http://schemas.android.com/apk/res/android:minSdkVersion(0x0101020c)=24\n"
            "A: http://schemas.android.com/apk/res/android:glEsVersion(0x01010281)=(type 0x11)0x30000\n"
        )
        self.assertEqual(verify_apk.parse_xml_int(tree, "minSdkVersion"), 24)
        self.assertEqual(verify_apk.parse_xml_int(tree, "glEsVersion"), 0x30000)
        self.assertIsNone(verify_apk.parse_xml_int(tree, "nulla"))

    def test_merge_settings_keeps_other_keys(self):
        old = '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nfoo/bar = 1\nexport/android/android_sdk_path = "x"\n'
        new = setup_android.merge_settings(old, setup_android.settings_text("/j", "/s", "/k"))
        self.assertIn("foo/bar = 1", new)
        self.assertIn('export/android/android_sdk_path = "/s"', new)
        self.assertEqual(new.count("export/android/android_sdk_path"), 1)
        self.assertIn('export/android/debug_keystore = "/k"', new)
        self.assertIn("[resource]", setup_android.merge_settings("", {"a/b": "c"}))


if __name__ == "__main__":
    unittest.main()
