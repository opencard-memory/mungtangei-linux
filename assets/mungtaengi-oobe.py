#!/usr/bin/env python3
import os
import subprocess
import tkinter as tk
from tkinter import messagebox

BGM_PATH = "/etc/mungtaengi/setup-bgm.oga"
LANG_FILE = os.path.expanduser("~/.config/mungtaengi-lang")      # 완료 마커를 겸한다
REGION_FILE = os.path.expanduser("~/.config/mungtaengi-region")
ERROR_LOG = os.path.expanduser("~/.config/mungtaengi-oobe-error.log")
REGION_HELPER = "/usr/local/bin/mungtaengi-set-region"
LOCALE_HELPER = "/usr/local/bin/mungtaengi-set-locale"

BG = "#1A1426"
FG = "#EAE4F2"
LILAC = "#C8B6E2"
CYAN = "#00D2CD"
YELLOW = "#FFD166"
GREEN = "#7BD88F"

# (코드, 사람이 읽는 표시 이름, 실제 시스템 로케일)
LANGUAGES = [
    ("ko", "한국어 (Korean, ko)", "ko_KR.UTF-8"),
    ("koeo", "코언어 (정체불명의 한국어, koeo)", "ko_KR.UTF-8"),
    ("en", "English (영어, en)", "en_US.UTF-8"),
    ("ja", "日本語 (Japanese, ja)", "ja_JP.UTF-8"),
]

# 지역 선택 라디오 값 (mungtaengi-set-region 헬퍼가 인식하는 문자열)
REGIONS = [
    "대한민국 (Korea)",
    "일본 (모국 / 日本)",
    "은평구 (Eunpyeong)",
]

TEXTS = {
    "ko": {
        "title": "뭉탱이 리눅스 초기 설정",
        "header": "웰컴 투 더 뭉탱이 리눅스!",
        "sub": "지역과 언어를 선택해 주세요. (다음 단계에서 튜토리얼이 이어집니다)",
        "region_lbl": "지역 (Region)",
        "lang_lbl": "언어 (Language)",
        "btn_apply": "설정 적용하고 다음 →",
        "btn_mute": "🔇 BGM 끄기",
        "working": "설정을 적용하는 중…",
        "err_title": "으악 코괴물!",
        "err_msg": "알 수 없는 오류가 발생했습니다.\n초기 설정을 저장하지 못했습니다.\n{e}",
        "tz_err_title": "시간대 설정 실패",
        "tz_err_msg": "시간대를 적용하지 못했습니다.\n{d}\n완료 표시를 저장하지 않았으니 다음 로그인 때 다시 시도합니다.",
        "locale_err_title": "언어 설정 실패",
        "locale_err_msg": "언어(로케일)를 적용하지 못했습니다.\n{d}\n완료 표시를 저장하지 않았으니 다음 로그인 때 다시 시도합니다.",
        "tut_header": "뭉탱이 리눅스 사용 설명서",
        "tut_sub": "윈도우처럼 바로 쓸 수 있게 미리 세팅해 뒀다 이말이야~",
        "tut_keys_title": "⌨️ 윈도우 스타일 단축키",
        "tut_shortcuts": [
            ("Win", "시작 메뉴 열기"),
            ("Win + E", "파일 관리자(탐색기) 열기"),
            ("Win + D", "바탕화면 보기 (한 번 더 누르면 원래대로)"),
            ("Win + ← → ↑ ↓", "창 좌우 분할 · 최대화 / 최소화"),
            ("Win + Shift + S", "화면 영역 캡처 (Print 키도 같은 기능)"),
            ("Ctrl + Shift + Esc", "작업 관리자 열기"),
            ("Alt + F4", "현재 창 닫기"),
        ],
        "tut_apps_title": "🧰 기본 탑재 프로그램 · 업데이트",
        "tut_apps": [
            ("Wine", "Windows용 .exe 프로그램과 게임을 리눅스에서 바로 실행할 수 있게 해 주는 호환 실행 도구"),
            ("OBS Studio", "화면 녹화와 인터넷 방송(스트리밍)을 하는 프로그램"),
            ("뭉탱이 업데이터", "로그인하면 자동으로 한 번 실행되고, 1시간마다 백그라운드로 업데이트를 확인해 알려줍니다"),
        ],
        "tut_note": "언어·지역 설정은 다음 로그인부터 적용됩니다. 이 화면은 지금 한 번만 보여줍니다!",
        "btn_finish": "시작하기",
    },
    "koeo": {
        "title": "뭉탱이 리뉵스 초기 셰팅 아니그냥~",
        "header": "웰!컴투더 뭉!탱이 월드~",
        "sub": "쥐역이랑 언어를 골라주십쇼 아이고난! (다음엔 튜토리얼이 이어집니다~)",
        "region_lbl": "쥐역 (모국 확인)",
        "lang_lbl": "언어 (코언어 장착)",
        "btn_apply": "오옹 나이스! 싀작하기 →",
        "btn_mute": "🔇 자~ 다들 조용~",
        "working": "초기 셰팅 적용 중이랍니다~",
        "err_title": "으악 코괴물!",
        "err_msg": "알 수 없는 오류가 발생했습니다.\n초기 셰팅을 저장하지 못했그냥~\n{e}",
        "tz_err_title": "쥐역(시간대) 파악 실패!",
        "tz_err_msg": "시간대 적용이 안 됐그냥~\n{d}\n초기 셰팅 완료 표시는 안 해뒀으니 다음 로그인 때 다시 해보십쇼!",
        "locale_err_title": "코언어 장착 실패!",
        "locale_err_msg": "언어(로케일) 적용을 못 했그냥~\n{d}\n초기 셰팅 완료 표시는 안 해뒀으니 다음 로그인 때 다시 해보십쇼!",
        "tut_header": "뭉탱이 리뉵스 쓰는 법 (튜토리얼) 이말이야~",
        "tut_sub": "윈도우처럼 쓰면 되게끔 다 세팅해놨다~",
        "tut_keys_title": "⌨️ 윈도우 스타일 단축키",
        "tut_shortcuts": [
            ("Win", "시작 메뉴 열어부려~"),
            ("Win + E", "파일 관리자(탐색기) 열기 이말이야~"),
            ("Win + D", "바탕화면 보기 (한 번 더 누르면 돌아온다~)"),
            ("Win + ← → ↑ ↓", "창 좌우로 쪼개기 · 최대화 / 최소화"),
            ("Win + Shift + S", "화면 영역 캡처 (Print 눌러도 똑같다~)"),
            ("Ctrl + Shift + Esc", "작업 관리자 열기"),
            ("Alt + F4", "지금 창 닫아부려~"),
        ],
        "tut_apps_title": "🧰 기본으로 깔아둔 프로그램 · 업데이트",
        "tut_apps": [
            ("Wine", "Windows용 .exe 프로그램이랑 게임을 리눅스에서 바로 돌려주는 호환 실행 도구다 이말이야~"),
            ("OBS Studio", "화면 녹화랑 인터넷 방송(스트리밍) 하는 프로그램이야~"),
            ("뭉탱이 업데이터", "로그인하면 자동으로 한 번 뜨고, 1시간마다 뒤에서 업데이트 확인해서 알려준다~"),
        ],
        "tut_note": "언어·쥐역은 다음 로그인부터 적용된다 이말이야~ 이 화면은 지금 한 번만 보여준다~",
        "btn_finish": "오옹 나이스! 뭉탱이 시작하기",
    },
    "en": {
        "title": "Mungtaengi Linux Initial Setup",
        "header": "Welcome to Mungtaengi Linux!",
        "sub": "Please choose your region and language. (A short tutorial comes next.)",
        "region_lbl": "Region",
        "lang_lbl": "Language",
        "btn_apply": "Apply & Next →",
        "btn_mute": "🔇 Mute BGM",
        "working": "Applying settings…",
        "err_title": "Oops!",
        "err_msg": "An unknown error occurred.\nCould not save the initial setup.\n{e}",
        "tz_err_title": "Timezone setup failed",
        "tz_err_msg": "Could not apply the timezone.\n{d}\nSetup was not marked complete - it will be retried on next login.",
        "locale_err_title": "Language setup failed",
        "locale_err_msg": "Could not apply the language (locale).\n{d}\nSetup was not marked complete - it will be retried on next login.",
        "tut_header": "Mungtaengi Linux Tutorial",
        "tut_sub": "Everything is pre-configured so it works just like Windows.",
        "tut_keys_title": "⌨️ Windows-style shortcuts",
        "tut_shortcuts": [
            ("Win", "Open the start menu"),
            ("Win + E", "Open the file manager (Explorer)"),
            ("Win + D", "Show desktop (press again to restore)"),
            ("Win + ← → ↑ ↓", "Snap windows left/right · maximize / minimize"),
            ("Win + Shift + S", "Capture a screen region (Print does the same)"),
            ("Ctrl + Shift + Esc", "Open task manager"),
            ("Alt + F4", "Close the current window"),
        ],
        "tut_apps_title": "🧰 Built-in apps & updates",
        "tut_apps": [
            ("Wine", "A compatibility layer that lets you run Windows .exe programs and games directly on Linux"),
            ("OBS Studio", "Record your screen and stream live video"),
            ("Mungtaengi Updater", "Opens once at login and checks for updates in the background every hour"),
        ],
        "tut_note": "Language/region apply from your next login. This tutorial is shown only once!",
        "btn_finish": "Start Mungtaengi Linux",
    },
    "ja": {
        "title": "ムンタンイ Linux 初期設定",
        "header": "ムンタンイ Linux へようこそ！",
        "sub": "地域と言語を選択してください。（次にチュートリアルがあります）",
        "region_lbl": "地域 (Region)",
        "lang_lbl": "言語 (Language)",
        "btn_apply": "適用して次へ →",
        "btn_mute": "🔇 BGM を消す",
        "working": "設定を適用中…",
        "err_title": "エラー",
        "err_msg": "不明なエラーが発生しました。\n初期設定を保存できませんでした。\n{e}",
        "tz_err_title": "タイムゾーンの設定に失敗しました",
        "tz_err_msg": "タイムゾーンを適用できませんでした。\n{d}\n初期設定は完了として記録されませんでした。次回ログイン時に再試行します。",
        "locale_err_title": "ロケールの設定に失敗しました",
        "locale_err_msg": "言語 (ロケール) を適用できませんでした。\n{d}\n初期設定は完了として記録されませんでした。次回ログイン時に再試行します。",
        "tut_header": "ムンタンイ Linux チュートリアル",
        "tut_sub": "Windows と同じ感覚で使えるように設定済みです。",
        "tut_keys_title": "⌨️ Windows 風ショートカット",
        "tut_shortcuts": [
            ("Win", "スタートメニューを開く"),
            ("Win + E", "ファイルマネージャー（エクスプローラー）を開く"),
            ("Win + D", "デスクトップを表示（もう一度押すと元に戻る）"),
            ("Win + ← → ↑ ↓", "ウィンドウを左右に分割 · 最大化／最小化"),
            ("Win + Shift + S", "画面の範囲をキャプチャ（Print キーも同じ）"),
            ("Ctrl + Shift + Esc", "タスクマネージャーを開く"),
            ("Alt + F4", "現在のウィンドウを閉じる"),
        ],
        "tut_apps_title": "🧰 標準搭載アプリ · アップデート",
        "tut_apps": [
            ("Wine", "Windows 用の .exe プログラムやゲームを Linux 上でそのまま実行できるようにする互換実行ツール"),
            ("OBS Studio", "画面録画やライブ配信（ストリーミング）を行うプログラム"),
            ("ムンタンイ アップデーター", "ログイン時に一度自動で開き、1時間ごとにバックグラウンドで更新を確認してお知らせします"),
        ],
        "tut_note": "言語・地域は次回ログインから適用されます。この画面は今だけの表示です！",
        "btn_finish": "ムンタンイ Linux をはじめる",
    },
}

LANGUAGE_LABELS = {code: label for code, label, _locale in LANGUAGES}
LANGUAGE_LOCALES = {code: locale for code, _label, locale in LANGUAGES}
DEFAULT_LANG = "ko"
DEFAULT_REGION = REGIONS[1]


def pick_font_family(root, tkfont):
    """한국어·일본어·영어를 두루 예쁘게 그릴 수 있는 글꼴을 고른다."""
    try:
        fams = set(tkfont.families(root))
    except Exception:  # pragma: no cover - 글꼴 목록을 못 읽는 환경
        return "Sans"
    for cand in ("Noto Sans CJK KR", "Noto Sans KR", "NanumGothic", "DejaVu Sans"):
        if cand in fams:
            return cand
    return "Sans"


class OobeApp:
    def __init__(self, root):
        self.root = root
        self.bgm_proc = None
        self.region_var = tk.StringVar(value=DEFAULT_REGION)
        self.lang_var = tk.StringVar(value=DEFAULT_LANG)
        self.step = "setup"
        self.finished = False
        self.screen_w = 0
        self.screen_h = 0

        try:
            from tkinter import font as tkfont
            self.family = pick_font_family(root, tkfont)
        except Exception:  # pragma: no cover
            self.family = "Sans"

        # 전체 화면 + 최상위 + 화면 크기 geometry: XFCE 패널·바탕화면·다른 UI 를 가린다
        self.apply_fullscreen()

        # ── 1단계: 지역·언어 설정 ─────────────────────────────────────────────
        self.setup_frame = tk.Frame(root, bg=BG)
        self.setup_frame.pack(expand=True)

        self.lbl_header = tk.Label(
            self.setup_frame, font=(self.family, 20, "bold"), bg=BG, fg=LILAC
        )
        self.lbl_header.pack(pady=(22, 6))

        self.lbl_sub = tk.Label(self.setup_frame, font=(self.family, 11), bg=BG, fg=FG)
        self.lbl_sub.pack(pady=(0, 14))

        # 지역 선택
        self.lbl_region = tk.Label(
            self.setup_frame, font=(self.family, 12, "bold"), bg=BG, fg=CYAN
        )
        self.lbl_region.pack(anchor="w", padx=45)
        self.region_buttons = []
        for region_label in REGIONS:
            rb = tk.Radiobutton(
                self.setup_frame,
                text=region_label,
                variable=self.region_var,
                value=region_label,
                bg=BG,
                fg=FG,
                selectcolor="#2D2244",
                activebackground=BG,
                activeforeground=CYAN,
                font=(self.family, 11),
            )
            rb.pack(anchor="w", padx=60, pady=2)
            self.region_buttons.append(rb)

        # 언어 선택 (한국어 바로 밑에 코언어!)
        # 주의: LANGUAGES 는 (코드, 표시 이름, 로케일) 순서다.
        #       표시 이름(text)은 사람이 읽는 이름, 변수 값(value)은 코드여야 한다.
        self.lbl_lang = tk.Label(
            self.setup_frame, font=(self.family, 12, "bold"), bg=BG, fg=CYAN
        )
        self.lbl_lang.pack(anchor="w", padx=45, pady=(14, 0))
        self.lang_buttons = []
        for code, label, _locale in LANGUAGES:
            rb = tk.Radiobutton(
                self.setup_frame,
                text=label,
                variable=self.lang_var,
                value=code,
                command=self.refresh_ui,
                bg=BG,
                fg=FG,
                selectcolor="#2D2244",
                activebackground=BG,
                activeforeground=CYAN,
                font=(self.family, 11),
            )
            rb.pack(anchor="w", padx=60, pady=2)
            self.lang_buttons.append(rb)

        btn_frame = tk.Frame(self.setup_frame, bg=BG)
        btn_frame.pack(pady=22)

        self.btn_mute = tk.Button(
            btn_frame,
            command=self.stop_bgm,
            bg="#4A3F6B",
            fg="#FFFFFF",
            font=(self.family, 11),
            padx=12,
            pady=6,
        )
        self.btn_mute.pack(side="left", padx=6)

        self.btn_apply = tk.Button(
            btn_frame,
            command=self.apply_settings,
            bg=CYAN,
            fg="#14101D",
            font=(self.family, 11, "bold"),
            padx=16,
            pady=6,
        )
        self.btn_apply.pack(side="left", padx=6)

        # ── 2단계: 뭉탱이 리눅스 튜토리얼 ─────────────────────────────────────
        self.tutorial_frame = tk.Frame(root, bg=BG)

        self.tut_header = tk.Label(
            self.tutorial_frame, font=(self.family, 17, "bold"), bg=BG, fg=LILAC
        )
        self.tut_header.pack(pady=(12, 2))

        self.tut_sub = tk.Label(
            self.tutorial_frame, font=(self.family, 10), bg=BG, fg=FG
        )
        self.tut_sub.pack(pady=(0, 8))

        self.tut_keys_title = tk.Label(
            self.tutorial_frame, font=(self.family, 11, "bold"), bg=BG, fg=CYAN
        )
        self.tut_keys_title.pack(anchor="w", padx=48)

        self.tut_keys_frame = tk.Frame(self.tutorial_frame, bg=BG)
        self.tut_keys_frame.pack(anchor="w", padx=64, pady=(2, 6))
        self.tut_shortcut_labels = []
        for _row in range(len(TEXTS[DEFAULT_LANG]["tut_shortcuts"])):
            key_lbl = tk.Label(
                self.tut_keys_frame, font=(self.family, 10, "bold"), bg=BG, fg=YELLOW,
                anchor="w", width=18,
            )
            desc_lbl = tk.Label(
                self.tut_keys_frame, font=(self.family, 10), bg=BG, fg=FG, anchor="w"
            )
            key_lbl.grid(row=_row, column=0, sticky="w", padx=(0, 10), pady=1)
            desc_lbl.grid(row=_row, column=1, sticky="w", pady=1)
            self.tut_shortcut_labels.append((key_lbl, desc_lbl))

        self.tut_apps_title = tk.Label(
            self.tutorial_frame, font=(self.family, 11, "bold"), bg=BG, fg=CYAN
        )
        self.tut_apps_title.pack(anchor="w", padx=48)

        self.tut_apps_frame = tk.Frame(self.tutorial_frame, bg=BG)
        self.tut_apps_frame.pack(anchor="w", padx=64, pady=(2, 6))
        # 화면 폭(800x600 라이브 부팅까지)에 맞춰 설명 줄바꿈 폭을 조절한다
        wrap = max(320, min(640, (self.screen_w or 1280) - 330))
        self.tut_app_labels = []
        for _row in range(len(TEXTS[DEFAULT_LANG]["tut_apps"])):
            app_lbl = tk.Label(
                self.tut_apps_frame, font=(self.family, 10, "bold"), bg=BG, fg=YELLOW,
                anchor="nw", width=18, justify="left",
            )
            desc_lbl = tk.Label(
                self.tut_apps_frame, font=(self.family, 10), bg=BG, fg=FG,
                anchor="w", justify="left", wraplength=wrap,
            )
            app_lbl.grid(row=_row, column=0, sticky="nw", padx=(0, 10), pady=2)
            desc_lbl.grid(row=_row, column=1, sticky="w", pady=2)
            self.tut_app_labels.append((app_lbl, desc_lbl))

        self.tut_note = tk.Label(
            self.tutorial_frame, font=(self.family, 9), bg=BG, fg=GREEN
        )
        self.tut_note.pack(pady=(2, 4))

        self.btn_finish = tk.Button(
            self.tutorial_frame,
            command=self.finish,
            bg=CYAN,
            fg="#14101D",
            font=(self.family, 12, "bold"),
            padx=22,
            pady=6,
        )
        self.btn_finish.pack(pady=(2, 12))

        self.refresh_ui()
        self.start_bgm()
        self.root.protocol("WM_DELETE_WINDOW", self.on_close)

    # ── 전체 화면 ────────────────────────────────────────────────────────────
    def apply_fullscreen(self):
        """전체 화면 + 최상위 + 화면 크기로 띄워 패널·바탕화면 등 다른 UI 를 가린다."""
        root = self.root
        for attr, value in (("-fullscreen", True), ("-topmost", True)):
            try:
                root.attributes(attr, value)
            except Exception:
                pass
        try:
            root.resizable(False, False)
        except Exception:
            pass
        sw = sh = 0
        try:
            sw = int(root.winfo_screenwidth())
            sh = int(root.winfo_screenheight())
        except Exception:
            sw = sh = 0
        self.screen_w, self.screen_h = sw, sh
        if sw > 0 and sh > 0:
            try:
                root.geometry("{0}x{1}+0+0".format(sw, sh))
            except Exception:
                pass
        try:
            root.focus_force()
        except Exception:
            pass

    def current_lang(self):
        code = self.lang_var.get()
        if code not in TEXTS:
            code = DEFAULT_LANG
            self.lang_var.set(code)
        return code

    def current_region(self):
        region = self.region_var.get()
        if region not in REGIONS:
            region = DEFAULT_REGION
            self.region_var.set(region)
        return region

    def refresh_ui(self):
        code = self.current_lang()
        t = TEXTS[code]
        self.root.title(t["title"])
        # 1단계(설정)
        self.lbl_header.config(text=t["header"])
        self.lbl_sub.config(text=t["sub"])
        self.lbl_region.config(text=t["region_lbl"])
        self.lbl_lang.config(text=t["lang_lbl"])
        self.btn_apply.config(text=t["btn_apply"])
        self.btn_mute.config(text=t["btn_mute"])
        # 2단계(튜토리얼)
        self.tut_header.config(text=t["tut_header"])
        self.tut_sub.config(text=t["tut_sub"])
        self.tut_keys_title.config(text=t["tut_keys_title"])
        for (key_lbl, desc_lbl), (keys, desc) in zip(self.tut_shortcut_labels, t["tut_shortcuts"]):
            key_lbl.config(text=keys)
            desc_lbl.config(text=desc)
        self.tut_apps_title.config(text=t["tut_apps_title"])
        for (app_lbl, desc_lbl), (app, desc) in zip(self.tut_app_labels, t["tut_apps"]):
            app_lbl.config(text=app)
            desc_lbl.config(text=desc)
        self.tut_note.config(text=t["tut_note"])
        self.btn_finish.config(text=t["btn_finish"])

    def finish(self):
        """튜토리얼 마지막 단계의 [시작하기] — 여기서만 정상 종료한다."""
        self.finished = True
        self.stop_bgm()
        self.root.destroy()

    def start_bgm(self):
        if not os.path.exists(BGM_PATH):
            return
        try:
            self.bgm_proc = subprocess.Popen(
                ["mpv", "--no-video", "--loop=inf", "--volume=55", "--really-quiet", BGM_PATH],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            )
        except OSError:
            # mpv 가 없거나 실행에 실패해도 마법사 UI 는 계속 떠야 한다
            self.bgm_proc = None

    def stop_bgm(self):
        proc, self.bgm_proc = self.bgm_proc, None
        if proc is not None and proc.poll() is None:
            try:
                proc.terminate()
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                proc.kill()
            except OSError:
                pass

    def run_helper(self, helper, args, timeout=60):
        """sudo NOPASSWD 헬퍼를 실행하고 (성공 여부, 오류 상세) 를 돌려준다."""
        if not os.path.exists(helper):
            return False, "helper not found: {}".format(helper)
        try:
            proc = subprocess.run(
                ["sudo", "-n", helper] + list(args),
                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                text=True, timeout=timeout, check=False,
            )
        except (OSError, subprocess.SubprocessError) as e:
            return False, str(e)
        detail = (proc.stderr or proc.stdout or "").strip()
        if proc.returncode != 0:
            if not detail:
                detail = "{} failed (exit {})".format(helper, proc.returncode)
            return False, detail
        return True, detail

    def show_tutorial(self):
        """설정 적용이 끝나면 같은 창에서 튜토리얼 단계로 넘어간다."""
        self.step = "tutorial"
        try:
            self.setup_frame.pack_forget()
            self.tutorial_frame.pack(expand=True)
        except Exception:
            pass
        self.refresh_ui()
        try:
            self.root.lift()
        except Exception:
            pass

    def apply_settings(self):
        code = self.current_lang()
        region = self.current_region()
        t = TEXTS[code]

        # 1) 시간대 적용 — 헬퍼의 반환 코드를 확인한다. 실패하면 완료 마커를 남기지 않고 오류 안내
        try:
            self.root.config(cursor="watch")
            self.root.update()
        except Exception:  # pragma: no cover
            pass
        try:
            ok, detail = self.run_helper(REGION_HELPER, [region])
            if not ok:
                messagebox.showerror(
                    t["tz_err_title"], t["tz_err_msg"].format(d=detail), parent=self.root
                )
                return

            # 2) 로케일 적용 — 파일 기록만 하지 않고 시스템/세션 로케일을 실제로 바꾼다
            locale_name = LANGUAGE_LOCALES.get(code, "ko_KR.UTF-8")
            ok, detail = self.run_helper(LOCALE_HELPER, [locale_name])
            if not ok:
                messagebox.showerror(
                    t["locale_err_title"], t["locale_err_msg"].format(d=detail), parent=self.root
                )
                return

            # 3) 두 헬퍼가 모두 성공한 뒤에만 선택값과 완료 마커(LANG_FILE)를 저장한다
            try:
                os.makedirs(os.path.dirname(LANG_FILE), exist_ok=True)
                with open(LANG_FILE, "w", encoding="utf-8") as f:
                    f.write(code)
                with open(REGION_FILE, "w", encoding="utf-8") as f:
                    f.write(region)
            except OSError as e:
                messagebox.showerror(t["err_title"], t["err_msg"].format(e=e), parent=self.root)
                return

            # 4) 완료 안내 대신 튜토리얼 단계로 (마지막 [시작하기] 버튼에서 정상 종료)
            self.show_tutorial()
        finally:
            try:
                self.root.config(cursor="")
            except Exception:  # pragma: no cover - 이미 destroy 된 경우
                pass

    def on_close(self):
        # 전체 화면 마법사는 닫기 버튼·Alt+F4 로 우회할 수 없게 막는다.
        # 정상 종료는 튜토리얼 마지막 단계의 [시작하기](finish)로만 한다.
        if self.finished:
            self.stop_bgm()
            self.root.destroy()


def _log_callback_exception():
    import traceback

    def _report(exc, val, tb):
        try:
            os.makedirs(os.path.dirname(ERROR_LOG), exist_ok=True)
            with open(ERROR_LOG, "a", encoding="utf-8") as fh:
                fh.write("".join(traceback.format_exception(exc, val, tb)) + "\n")
        except OSError:
            pass

    return _report


if __name__ == "__main__":
    root = tk.Tk()
    root.report_callback_exception = _log_callback_exception()
    app = OobeApp(root)
    root.mainloop()
