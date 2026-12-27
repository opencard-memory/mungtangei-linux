#!/usr/bin/env python3
"""XFCE 윈도우 스타일 단축키 XML · 바탕화면 휴지통 · 사운드 테마 정적 검증 테스트.

실행: python3 tests/test-xfce-theme.py
"""
import subprocess
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KEYBOARD_XML = ROOT / "assets" / "xfce" / "xfce4-keyboard-shortcuts.xml"
DESKTOP_XML = ROOT / "assets" / "xfce" / "xfce4-desktop.xml"
SCREENSAVER_XML = ROOT / "assets" / "xfce" / "xfce4-screensaver.xml"
SOUND_DIR = ROOT / "assets" / "sound-theme" / "stereo"
SOUND_INDEX = ROOT / "assets" / "sound-theme" / "index.theme"
SETUP = ROOT / "chroot-setup.sh"

# libxfce4ui 4.20.1 기본값 중 이번에 바꾸지 않은 키들 (빠짐없이 유지되는지)
ORIGINAL_XFWM4_KEYS = {
    "<Alt>Insert", "Escape", "Left", "Right", "Up", "Down",
    "<Alt>Tab", "<Alt><Shift>Tab", "<Alt>Delete",
    "<Primary><Alt>Down", "<Primary><Alt>Left",
    "<Shift><Alt>Page_Down", "<Alt>F4", "<Alt>F6", "<Alt>F7", "<Alt>F8",
    "<Alt>F9", "<Alt>F10", "<Alt>F11", "<Alt>F12",
    "<Primary><Shift><Alt>Left", "<Primary><Alt>End", "<Primary><Alt>Home",
    "<Primary><Shift><Alt>Right", "<Primary><Shift><Alt>Up",
    "<Primary><Alt>KP_1", "<Primary><Alt>KP_2", "<Primary><Alt>KP_3",
    "<Primary><Alt>KP_4", "<Primary><Alt>KP_5", "<Primary><Alt>KP_6",
    "<Primary><Alt>KP_7", "<Primary><Alt>KP_8", "<Primary><Alt>KP_9",
    "<Alt>space", "<Shift><Alt>Page_Up", "<Primary><Alt>Right",
    "<Primary><Alt>d", "<Primary><Alt>Up", "<Super>Tab",
    "<Primary>F1", "<Primary>F2", "<Primary>F3", "<Primary>F4",
    "<Primary>F5", "<Primary>F6", "<Primary>F7", "<Primary>F8",
    "<Primary>F9", "<Primary>F10", "<Primary>F11", "<Primary>F12",
    "<Super>KP_Left", "<Super>KP_Right", "<Super>KP_Down", "<Super>KP_Up",
    "<Super>KP_Page_Up", "<Super>KP_Home", "<Super>KP_End", "<Super>KP_Next",
}

ORIGINAL_COMMAND_KEYS = {
    "<Alt>F1", "<Alt>F2", "<Alt>F3", "<Primary><Alt>Delete",
    "<Primary><Alt>l", "<Primary><Alt>t", "XF86Display", "<Super>p",
    "<Primary>Escape", "XF86WWW", "HomePage", "XF86Mail",
    "Print", "<Alt>Print", "<Shift>Print", "<Super>e", "<Primary><Alt>f",
    "<Primary><Alt>Escape", "<Primary><Shift>Escape", "<Super>r",
    "<Alt><Super>s",
}

REQUIRED_COMMANDS = {
    "<Super>e": "thunar",
    "<Super>r": "xfce4-appfinder --collapsed",
    "<Super>l": "xflock4",
    "<Super><Shift>s": "xfce4-screenshooter -r",
    "Print": "xfce4-screenshooter -r",
    "<Shift>Print": "xfce4-screenshooter -r",
    "<Primary><Shift>Escape": "xfce4-taskmanager",
    "<Primary><Alt>t": "xfce4-terminal",
    "<Primary>Escape": "mungtaengi-start-menu",
}

REQUIRED_XFWM4 = {
    "<Super>Left": "tile_left_key",
    "<Super>Right": "tile_right_key",
    "<Super>Up": "maximize_window_key",
    "<Super>Down": "hide_window_key",
    "<Super>d": "show_desktop_key",
    "<Alt>F4": "close_window_key",
    "<Alt>Tab": "cycle_windows_key",
    "<Super>Tab": "switch_window_key",
}

REQUIRED_SOUND_EVENTS = [
    # 벨
    "bell", "bell-terminal", "bell-window-system",
    # 질문/완료
    "dialog-question", "complete",
    # 스크린샷
    "screen-capture", "camera-shutter",
    # 창 관리
    "window-new", "window-close", "window-minimized", "window-unminimized",
    "window-maximized", "window-unmaximized", "window-attention",
    # UI 피드백
    "button-pressed", "button-toggle-on", "button-toggle-off", "menu-popup", "menu-click",
    # 전원/배터리
    "power-plug", "power-unplug", "battery-low", "battery-caution",
    # 기타 표준 알림
    "service-login", "service-logout", "network-connectivity-established",
    "network-connectivity-lost",
    # 기존 테마 파일
    "audio-volume-change", "desktop-login", "desktop-logout", "device-added",
    "device-removed", "dialog-error", "dialog-information", "dialog-warning",
    "message-new-instant", "trash-empty",
]


def provider_map(root, provider):
    node = root.find("./property[@name='%s']/property[@name='default']" % provider)
    return {e.get("name"): e.get("value") for e in node.findall("property")}


class ShortcutXmlTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.root = ET.parse(KEYBOARD_XML).getroot()
        cls.commands = provider_map(cls.root, "commands")
        cls.xfwm4 = provider_map(cls.root, "xfwm4")

    def test_xml_is_valid_and_has_both_providers(self):
        self.assertEqual(self.root.tag, "channel")
        self.assertEqual(self.root.get("name"), "xfce4-keyboard-shortcuts")

    def test_no_duplicate_or_cross_conflicting_key_bindings(self):
        for provider in ("commands", "xfwm4"):
            node = self.root.find("./property[@name='%s']/property[@name='default']" % provider)
            names = [e.get("name") for e in node.findall("property")]
            self.assertEqual(len(names), len(set(names)), provider)
        self.assertEqual(set(self.commands) & set(self.xfwm4), set())

    def test_windows_style_shortcuts_present(self):
        for key, value in REQUIRED_COMMANDS.items():
            self.assertEqual(self.commands.get(key), value, key)
        for key, value in REQUIRED_XFWM4.items():
            self.assertEqual(self.xfwm4.get(key), value, key)

    def test_super_single_key_is_not_grabbed_by_commands(self):
        # XFCE 4.20 에서 Super_L 단독 grab 은 Super+화살표(xfwm4)를 막는다 → xcape 방식
        self.assertNotIn("Super_L", self.commands)
        self.assertNotIn("Super_L", self.xfwm4)

    def test_original_defaults_are_preserved(self):
        self.assertTrue(ORIGINAL_XFWM4_KEYS.issubset(self.xfwm4), ORIGINAL_XFWM4_KEYS - set(self.xfwm4))
        self.assertTrue(ORIGINAL_COMMAND_KEYS.issubset(self.commands), ORIGINAL_COMMAND_KEYS - set(self.commands))

    def test_desktop_trash_icon_enabled(self):
        root = ET.parse(DESKTOP_XML).getroot()
        props = {p.get("name"): p.get("value") for p in root.iter("property")}
        self.assertEqual(root.get("name"), "xfce4-desktop")
        self.assertEqual(props.get("show-trash"), "true")

    def _path_value(self, root, path):
        node = root
        for name in path:
            node = node.find("./property[@name='%s']" % name)
            self.assertIsNotNone(node, path)
        return node.get("value")

    def test_screensaver_manual_lock_only(self):
        root = ET.parse(SCREENSAVER_XML).getroot()
        self.assertEqual(root.get("name"), "xfce4-screensaver")
        self.assertEqual(self._path_value(root, ["saver", "enabled"]), "false")
        self.assertEqual(self._path_value(root, ["saver", "idle-activation", "enabled"]), "false")
        self.assertEqual(self._path_value(root, ["lock", "enabled"]), "true")

    def test_desktop_trash_path(self):
        root = ET.parse(DESKTOP_XML).getroot()
        self.assertEqual(
            self._path_value(root, ["desktop-icons", "file-icons", "show-trash"]), "true"
        )


class SoundThemeTest(unittest.TestCase):
    def test_index_theme_lists_stereo_directory(self):
        text = SOUND_INDEX.read_text(encoding="utf-8")
        self.assertIn("Directories=stereo", text)

    def test_all_required_events_exist_as_valid_ogg_vorbis(self):
        for event in REQUIRED_SOUND_EVENTS:
            path = SOUND_DIR / (event + ".oga")
            self.assertTrue(path.is_file(), event)
            data = path.read_bytes()
            self.assertGreater(len(data), 1000, event)
            self.assertEqual(data[:4], b"OggS", event)
            self.assertIn(b"\x01vorbis", data[:128], event)

    def test_no_empty_or_broken_files(self):
        files = sorted(SOUND_DIR.glob("*.oga"))
        self.assertGreaterEqual(len(files), len(REQUIRED_SOUND_EVENTS))
        for f in files:
            self.assertGreater(f.stat().st_size, 1000, f.name)


class SetupIntegrationTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.setup = SETUP.read_text(encoding="utf-8")

    def test_shell_scripts_syntax(self):
        targets = [
            ROOT / "chroot-setup.sh",
            ROOT / "assets" / "xfce" / "mungtaengi-start-menu",
            ROOT / "assets" / "xfce" / "mungtaengi-xcape",
            ROOT / "assets" / "apt" / "check-updates.sh",
            ROOT / "assets" / "apt" / "apply-updates.sh",
        ]
        for t in targets:
            subprocess.run(["bash", "-n", str(t)], check=True)

    def test_python_scripts_compile(self):
        for t in (
            ROOT / "assets" / "mungtaengi-oobe.py",
            ROOT / "assets" / "apt" / "mungtaengi-updater",
        ):
            subprocess.run(["python3", "-m", "py_compile", str(t)], check=True)

    def test_chroot_setup_enables_sound_theme_in_xsettings(self):
        self.assertIn("SoundThemeName", self.setup)
        self.assertIn('value="mungtaengi"', self.setup)
        self.assertIn("EnableEventSounds", self.setup)
        self.assertIn("EnableInputFeedbackSounds", self.setup)
        self.assertIn("/tmp/assets/sound-theme", self.setup)
        self.assertIn("/usr/share/sounds/mungtaengi", self.setup)

    def test_chroot_setup_installs_shortcut_overlays(self):
        for needle in (
            "xfce4-keyboard-shortcuts.xml",
            "mungtaengi-start-menu",
            "mungtaengi-xcape",
            "mungtaengi-xcape.desktop",
            "show-trash",
            "xcape",
            "gvfs",
            "wine",
            "obs-studio",
        ):
            self.assertIn(needle, self.setup, needle)


if __name__ == "__main__":
    unittest.main(verbosity=2)
