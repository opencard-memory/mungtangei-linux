#!/usr/bin/env python3
"""OOBE(초기 설정 마법사) 무의존 단위 테스트.

tkinter 가 없는 환경에서도 라디오 버튼의 표시 이름/값 매핑, 언어 전환(refresh_ui),
적용(apply_settings → 헬퍼 호출·완료 마커), 전체 화면 설정, 튜토리얼 단계 전환을
가짜 tkinter 로 검증한다.
실행: python3 tests/test-oobe.py
"""
import importlib.util
import os
import sys
import tempfile
import types
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OOBE_PATH = ROOT / "assets" / "mungtaengi-oobe.py"
SETUP_PATH = ROOT / "chroot-setup.sh"


def install_fake_tkinter():
    """가짜 tkinter 모듈을 sys.modules 에 꽂고 messagebox 호출 기록을 돌려준다."""
    calls = []

    class FakeVar:
        def __init__(self, value=None):
            self._value = value

        def get(self):
            return self._value

        def set(self, value):
            self._value = value

    class FakeWidget:
        def __init__(self, master=None, **kw):
            self.master = master
            self.kw = dict(kw)
            self.attrs = {}
            self.geometry_calls = []
            self.packed = False
            self.gridded = False

        def pack(self, **kw):
            self.packed = True
            return None

        def pack_forget(self):
            self.packed = False
            return None

        def pack_configure(self, **kw):
            return None

        def grid(self, **kw):
            self.gridded = True
            return None

        def config(self, **kw):
            self.kw.update(kw)

        configure = config

        def bind(self, *args, **kwargs):
            return None

        def destroy(self):
            return None

        def title(self, value=None):
            self.kw["title"] = value

        def attributes(self, name, value=None):
            self.attrs[name] = value

        def lift(self):
            return None

        def winfo_screenwidth(self):
            return 1280

        def winfo_screenheight(self):
            return 800

        def winfo_exists(self):
            return True

    class FakeRoot(FakeWidget):
        def __init__(self):
            FakeWidget.__init__(self)
            self.destroyed = False
            self.focus_set = lambda: None

        def geometry(self, *args):
            self.geometry_calls.append(args)

        def resizable(self, *args):
            return None

        def protocol(self, *args):
            return None

        def focus_force(self):
            return None

        def update(self):
            return None

        def after(self, *args):
            return None

        def destroy(self):
            self.destroyed = True

        def wait_window(self, *args):
            return None

        def winfo_width(self):
            return 560

        def winfo_height(self):
            return 520

        def winfo_rootx(self):
            return 0

        def winfo_rooty(self):
            return 0

    def record(kind):
        def fn(*args, **kwargs):
            calls.append((kind, args, kwargs))
        return fn

    fake_mb = types.ModuleType("tkinter.messagebox")
    fake_mb.showinfo = record("info")
    fake_mb.showerror = record("error")
    fake_mb.showwarning = record("warning")
    fake_mb.askyesno = record("yesno")

    fake_font = types.ModuleType("tkinter.font")

    class _FakeFontModule:
        @staticmethod
        def families(_root):
            return ("Noto Sans CJK KR", "DejaVu Sans")

    fake_font.families = _FakeFontModule.families

    fake_tk = types.ModuleType("tkinter")
    fake_tk.Tk = FakeRoot
    fake_tk.Toplevel = FakeWidget
    fake_tk.Frame = FakeWidget
    fake_tk.Label = FakeWidget
    fake_tk.Button = FakeWidget
    fake_tk.Radiobutton = FakeWidget
    fake_tk.Entry = FakeWidget
    fake_tk.StringVar = FakeVar
    fake_tk.messagebox = fake_mb
    fake_tk.font = fake_font

    sys.modules["tkinter"] = fake_tk
    sys.modules["tkinter.messagebox"] = fake_mb
    sys.modules["tkinter.font"] = fake_font
    return fake_tk, calls


def load_oobe():
    spec = importlib.util.spec_from_file_location("mungtaengi_oobe", str(OOBE_PATH))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


class OobeTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls._saved_tk = {k: sys.modules.get(k) for k in ("tkinter", "tkinter.messagebox", "tkinter.font")}
        cls.fake_tk, cls.mb_calls = install_fake_tkinter()
        cls.mod = load_oobe()

    @classmethod
    def tearDownClass(cls):
        for k, v in cls._saved_tk.items():
            if v is None:
                sys.modules.pop(k, None)
            else:
                sys.modules[k] = v

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.mod.LANG_FILE = os.path.join(self.tmp.name, "mungtaengi-lang")
        self.mod.REGION_FILE = os.path.join(self.tmp.name, "mungtaengi-region")
        self.mb_calls.clear()
        self.root = self.fake_tk.Tk()
        self.app = self.mod.OobeApp(self.root)

    def tearDown(self):
        self.tmp.cleanup()

    # ---- 전체 화면 + 최상위 + 화면 크기 geometry -----------------------------
    def test_fullscreen_topmost_geometry_cover_the_screen(self):
        self.assertIs(self.root.attrs.get("-fullscreen"), True)
        self.assertIs(self.root.attrs.get("-topmost"), True)
        self.assertIn(("1280x800+0+0",), self.root.geometry_calls)

    # ---- 라디오 버튼 표시 이름/값 -------------------------------------------
    def test_language_radio_labels_use_human_names_and_values_are_codes(self):
        expected_codes = [code for code, _label, _locale in self.mod.LANGUAGES]
        expected_labels = [label for _code, label, _locale in self.mod.LANGUAGES]
        values = [b.kw["value"] for b in self.app.lang_buttons]
        labels = [b.kw["text"] for b in self.app.lang_buttons]
        # 값은 반드시 코드 (ko/koeo/en/ja)
        self.assertEqual(values, expected_codes)
        self.assertEqual(values, ["ko", "koeo", "en", "ja"])
        # 표시 이름은 코드가 아니라 사람이 읽는 이름 (한국어/코언어/English/日本語)
        self.assertEqual(labels, expected_labels)
        self.assertIn("한국어", labels[0])
        self.assertIn("English", labels[2])
        self.assertIn("日本語", labels[3])
        for label, code in zip(labels, values):
            self.assertNotEqual(label, code)
            self.assertIn(code, label)
        # 기본 선택: 코드 "ko" 가 초기 변수 값이고 라디오 값에도 존재
        self.assertEqual(self.app.lang_var.get(), "ko")
        self.assertIn(self.app.lang_var.get(), values)

    def test_region_radios_cover_helper_values(self):
        labels = [b.kw["text"] for b in self.app.region_buttons]
        values = [b.kw["value"] for b in self.app.region_buttons]
        self.assertEqual(labels, self.mod.REGIONS)
        self.assertEqual(values, self.mod.REGIONS)
        self.assertEqual(self.app.region_var.get(), self.mod.DEFAULT_REGION)

    # ---- 언어 선택 시 UI 전환 (설정 + 튜토리얼) --------------------------------
    def test_selecting_language_updates_ui_without_error(self):
        for code in ("koeo", "en", "ja", "ko"):
            self.app.lang_var.set(code)
            self.app.refresh_ui()
            t = self.mod.TEXTS[code]
            self.assertEqual(self.root.kw["title"], t["title"])
            self.assertEqual(self.app.lbl_header.kw["text"], t["header"])
            self.assertEqual(self.app.btn_apply.kw["text"], t["btn_apply"])
            self.assertEqual(self.app.btn_mute.kw["text"], t["btn_mute"])
            self.assertEqual(self.app.lbl_lang.kw["text"], t["lang_lbl"])
            # 튜토리얼 단계 문구도 선택 언어를 따라간다
            self.assertEqual(self.app.tut_header.kw["text"], t["tut_header"])
            self.assertEqual(self.app.btn_finish.kw["text"], t["btn_finish"])
            for (key_lbl, desc_lbl), (keys, desc) in zip(
                self.app.tut_shortcut_labels, t["tut_shortcuts"]
            ):
                self.assertEqual(key_lbl.kw["text"], keys)
                self.assertEqual(desc_lbl.kw["text"], desc)

    def test_unknown_language_value_falls_back_to_korean_without_crash(self):
        # 예전 버그(라벨이 변수 값으로 들어간 경우)처럼 알 수 없는 값이 와도 죽지 않는다
        self.app.lang_var.set("한국어 (Korean)")
        self.app.refresh_ui()
        self.assertEqual(self.app.lang_var.get(), "ko")
        self.assertEqual(self.app.lbl_header.kw["text"], self.mod.TEXTS["ko"]["header"])

    # ---- 튜토리얼 내용 ---------------------------------------------------------
    def test_tutorial_has_shortcuts_apps_and_wine_explanation_in_all_languages(self):
        for code in ("ko", "koeo", "en", "ja"):
            t = self.mod.TEXTS[code]
            keys = [k for k, _d in t["tut_shortcuts"]]
            for needed in ("Win", "Win + E", "Win + D", "Win + Shift + S", "Ctrl + Shift + Esc", "Alt + F4"):
                self.assertIn(needed, keys, (code, needed))
            self.assertTrue(any("↑" in k and "↓" in k and "←" in k and "→" in k for k in keys), code)
            self.assertEqual(len(t["tut_shortcuts"]), len(self.mod.TEXTS["ko"]["tut_shortcuts"]))
            self.assertEqual(len(t["tut_apps"]), 3, code)
            apps = dict(t["tut_apps"])
            for name in ("Wine", "OBS Studio"):
                self.assertIn(name, apps, code)
            # Wine 이 무엇인지 쉬운 설명이 언어마다 들어 있다
            wine_desc = apps["Wine"]
            self.assertTrue(len(wine_desc) >= 20, (code, wine_desc))
            self.assertTrue((".exe" in wine_desc) or ("exe" in wine_desc.lower()), (code, wine_desc))
            # 업데이터 설명: 로그인 자동 실행 + 1시간마다 확인
            updater_name = [n for n in apps if n not in ("Wine", "OBS Studio")][0]
            updater_desc = apps[updater_name]
            self.assertTrue(
                any(kw in updater_desc for kw in ("1시간", "hour", "1時間", "1 hour")),
                (code, updater_desc),
            )
            self.assertTrue(len(t["tut_note"]) > 0 and len(t["btn_finish"]) > 0)

    # ---- 설정 적용 -------------------------------------------------------------
    def test_apply_settings_calls_helpers_writes_markers_and_shows_tutorial(self):
        helper_calls = []

        def fake_helper(helper, args, timeout=60):
            helper_calls.append((helper, list(args)))
            return True, "ok"

        self.app.run_helper = fake_helper
        self.app.lang_var.set("en")
        self.app.region_var.set("대한민국 (Korea)")
        self.app.apply_settings()

        self.assertEqual(helper_calls, [
            (self.mod.REGION_HELPER, ["대한민국 (Korea)"]),
            (self.mod.LOCALE_HELPER, ["en_US.UTF-8"]),
        ])
        with open(self.mod.LANG_FILE, encoding="utf-8") as f:
            self.assertEqual(f.read(), "en")
        with open(self.mod.REGION_FILE, encoding="utf-8") as f:
            self.assertEqual(f.read(), "대한민국 (Korea)")
        # 설정 후에는 튜토리얼 단계로 넘어가고 아직 종료하지 않는다
        self.assertEqual(self.app.step, "tutorial")
        self.assertFalse(self.root.destroyed)
        self.assertFalse(self.app.setup_frame.packed)
        self.assertTrue(self.app.tutorial_frame.packed)
        # 안내 팝업 대신 튜토리얼 화면에서 선택 언어 문구를 보여 준다
        self.assertEqual(self.app.tut_header.kw["text"], self.mod.TEXTS["en"]["tut_header"])
        # 마지막 [시작하기] 를 눌러야 정상 종료
        self.app.finish()
        self.assertTrue(self.root.destroyed)

    def test_close_button_is_blocked_until_finish(self):
        self.app.on_close()
        self.assertFalse(self.root.destroyed)
        self.app.finish()
        self.assertTrue(self.root.destroyed)

    def test_apply_settings_koeo_uses_korean_locale(self):
        helper_calls = []
        self.app.run_helper = lambda helper, args, timeout=60: (helper_calls.append((helper, list(args))) or (True, "ok"))
        self.app.lang_var.set("koeo")
        self.app.apply_settings()
        self.assertEqual(helper_calls[1], (self.mod.LOCALE_HELPER, ["ko_KR.UTF-8"]))
        with open(self.mod.LANG_FILE, encoding="utf-8") as f:
            self.assertEqual(f.read(), "koeo")
        self.assertEqual(self.app.step, "tutorial")

    def test_apply_settings_stops_when_region_helper_fails(self):
        calls = []

        def fail_first(helper, args, timeout=60):
            calls.append(helper)
            return False, "timezone boom"

        self.app.run_helper = fail_first
        self.app.apply_settings()
        self.assertEqual(calls, [self.mod.REGION_HELPER])
        self.assertFalse(os.path.exists(self.mod.LANG_FILE))
        self.assertFalse(self.root.destroyed)
        self.assertEqual(self.app.step, "setup")
        errors = [c for c in self.mb_calls if c[0] == "error"]
        self.assertEqual(len(errors), 1)
        self.assertIn("timezone boom", errors[0][1][1])

    def test_apply_settings_stops_when_locale_helper_fails(self):
        def fail_second(helper, args, timeout=60):
            if helper == self.mod.LOCALE_HELPER:
                return False, "locale boom"
            return True, "ok"

        self.app.run_helper = fail_second
        self.app.apply_settings()
        self.assertFalse(os.path.exists(self.mod.LANG_FILE))
        self.assertFalse(os.path.exists(self.mod.REGION_FILE))
        self.assertFalse(self.root.destroyed)
        self.assertEqual(self.app.step, "setup")
        errors = [c for c in self.mb_calls if c[0] == "error"]
        self.assertEqual(len(errors), 1)
        self.assertIn("locale boom", errors[0][1][1])


class IsoSetupTest(unittest.TestCase):
    """새 ISO 빌드 스크립트가 정상 아이콘 테마·polkit 에이전트·기본 앱·단축키를 담는지 정적 검사."""

    @classmethod
    def setUpClass(cls):
        cls.setup = SETUP_PATH.read_text(encoding="utf-8")

    def _install_block(self):
        return self.setup.split('echo "[*] XFCE4 데스크톱', 1)[1].split('echo "[*] 로케일', 1)[0]

    def test_polkit_agent_packages_installed(self):
        install_block = self._install_block()
        for pkg in ("pkexec", "polkitd", "mate-polkit"):
            self.assertIn(pkg, install_block)
        self.assertIn("mungtaengi-polkit-agent", self.setup)

    def test_icon_theme_and_svg_loader_installed_and_selected(self):
        install_block = self._install_block()
        self.assertIn("elementary-xfce-icon-theme", install_block)
        self.assertIn("librsvg2-common", install_block)
        self.assertTrue(any('IconThemeName' in ln and 'elementary-xfce' in ln for ln in self.setup.splitlines()))
        self.assertIn("/Net/IconThemeName elementary-xfce", self.setup)
        self.assertNotIn('"news-feed"', self.setup)

    def test_wine_obs_screensaver_and_shortcut_packages_installed(self):
        install_block = self._install_block()
        for pkg in ("wine", "wine64", "obs-studio", "obs-plugins", "xcape", "gvfs", "xfce4-screensaver"):
            self.assertIn("\n    " + pkg + (" \\" if pkg != "xfce4-screensaver" else "\n"), install_block, pkg)

    def test_shortcut_trash_and_updater_overlays_installed(self):
        for needle in (
            "/tmp/assets/xfce/xfce4-keyboard-shortcuts.xml",
            "/tmp/assets/xfce/xfce4-desktop.xml",
            "/usr/local/bin/mungtaengi-start-menu",
            "/usr/local/bin/mungtaengi-xcape",
            "/etc/xdg/autostart/mungtaengi-xcape.desktop",
            "/etc/xdg/autostart/mungtaengi-updater-autostart.desktop",
            "/usr/lib/mungtaengi-updater/check-updates.sh",
            "/usr/lib/mungtaengi-updater/apply-updates.sh",
            "/desktop-icons/file-icons/show-trash true bool",
            "mungtaengi-updater-check.sudoers",
            "--autostart",
            "--with-new-pkgs",
        ):
            self.assertIn(needle, self.setup, needle)
        # 업데이터 자동 시작은 패키지와 같은 파일명 하나만 사용한다 (중복 창 방지)
        for dup in (
            "mungtaengi-update-autostart.desktop",
            "mungtaengi-update-daemon.desktop",
            "mungtaengi-update-autostart",
            "mungtaengi-update-daemon",
            "mungtaengi-update-notify",
            "mungtaengi-apt-check",
        ):
            self.assertNotIn(dup, self.setup, dup)

    def test_updater_overlay_synced_with_1_0_3_and_policy(self):
        updater = (ROOT / "assets/apt/mungtaengi-updater").read_text(encoding="utf-8")
        self.assertIn('__version__ = "1.0.3"', updater)
        self.assertIn("--autostart", updater)
        self.assertTrue((ROOT / "assets/apt/check-updates.sh").is_file())
        self.assertTrue((ROOT / "assets/apt/mungtaengi-updater-autostart.desktop").is_file())
        self.assertTrue((ROOT / "assets/apt/uk.opencard.mungtaengi.updater.check.policy").is_file())
        self.assertTrue((ROOT / "assets/apt/mungtaengi-updater-check.sudoers").is_file())
        policy = (ROOT / "assets/apt/uk.opencard.mungtaengi.updater.policy").read_text(encoding="utf-8")
        self.assertIn("uk.opencard.mungtaengi.updater.apply", policy)
        self.assertIn("/usr/lib/mungtaengi-updater/apply-updates.sh", policy)

    def test_apply_updates_supports_with_new_pkgs(self):
        helper = (ROOT / "assets/apt/apply-updates.sh").read_text(encoding="utf-8")
        self.assertIn("--with-new-pkgs", helper)
        self.assertIn("apt-get -y", helper)


if __name__ == "__main__":
    unittest.main(verbosity=2)
