#!/usr/bin/env python3
import os
import subprocess
import tkinter as tk
from tkinter import messagebox

BGM_PATH = "/etc/mungtaengi/setup-bgm.oga"
LANG_FILE = os.path.expanduser("~/.config/mungtaengi-lang")      # 완료 마커를 겸한다
REGION_FILE = os.path.expanduser("~/.config/mungtaengi-region")
REGION_HELPER = "/usr/local/bin/mungtaengi-set-region"
LOCALE_HELPER = "/usr/local/bin/mungtaengi-set-locale"

# (코드, 표시 이름, 실제 시스템 로케일)
LANGUAGES = [
    ("ko", "한국어 (Korean)", "ko_KR.UTF-8"),
    ("koeo", "코언어 (정체불명의 한국어)", "ko_KR.UTF-8"),
    ("en", "English", "en_US.UTF-8"),
    ("ja", "日本語 (Japanese)", "ja_JP.UTF-8"),
]

TEXTS = {
    "ko": {
        "title": "뭉탱이 리눅스 초기 설정",
        "header": "웰컴 투 더 뭉탱이 리눅스!",
        "sub": "지역과 언어를 선택해 주세요.",
        "region_lbl": "지역 (Region)",
        "lang_lbl": "언어 (Language)",
        "btn_apply": "설정 완료 및 시작",
        "btn_mute": "🔇 BGM 끄기",
        "done_title": "설정 완료",
        "done_msg": "초기 설정이 완료되었습니다!\n선택 지역: {r}\n선택 언어: {l}",
        "err_title": "으악 코괴물!",
        "err_msg": "알 수 없는 오류가 발생했습니다.\n초기 설정을 저장하지 못했습니다.\n{e}",
        "tz_err_title": "시간대 설정 실패",
        "tz_err_msg": "시간대를 적용하지 못했습니다.\n{d}\n완료 표시를 저장하지 않았으니 다음 로그인 때 다시 시도합니다.",
        "locale_err_title": "언어 설정 실패",
        "locale_err_msg": "언어(로케일)를 적용하지 못했습니다.\n{d}\n완료 표시를 저장하지 않았으니 다음 로그인 때 다시 시도합니다.",
    },
    "koeo": {
        "title": "뭉탱이 리뉵스 초기 셰팅 아니그냥~",
        "header": "웰!컴투더 뭉!탱이 월드~",
        "sub": "쥐역이랑 언어를 골라주십쇼 아이고난!",
        "region_lbl": "쥐역 (모국 확인)",
        "lang_lbl": "언어 (코언어 장착)",
        "btn_apply": "오옹 나이스! 싀작하기",
        "btn_mute": "🔇 자~ 다들 조용~",
        "done_title": "파악 다 했다!",
        "done_msg": "초기 셰팅 끗나부렀다 이말이야~\n선택 쥐역: {r}\n선택 언어: {l}\n유리게슝 아니그냥 즐거운 시간 되십쇼!",
        "err_title": "으악 코괴물!",
        "err_msg": "알 수 없는 오류가 발생했습니다.\n초기 셰팅을 저장하지 못했그냥~\n{e}",
        "tz_err_title": "쥐역(시간대) 파악 실패!",
        "tz_err_msg": "시간대 적용이 안 됐그냥~\n{d}\n초기 셰팅 완료 표시는 안 해뒀으니 다음 로그인 때 다시 해보십쇼!",
        "locale_err_title": "코언어 장착 실패!",
        "locale_err_msg": "언어(로케일) 적용을 못 했그냥~\n{d}\n초기 셰팅 완료 표시는 안 해뒀으니 다음 로그인 때 다시 해보십쇼!",
    },
    "en": {
        "title": "Mungtaengi Linux Initial Setup",
        "header": "Welcome to Mungtaengi Linux!",
        "sub": "Please choose your region and language.",
        "region_lbl": "Region",
        "lang_lbl": "Language",
        "btn_apply": "Apply & Start",
        "btn_mute": "🔇 Mute BGM",
        "done_title": "Setup complete",
        "done_msg": "Initial setup is complete!\nRegion: {r}\nLanguage: {l}",
        "err_title": "Oops!",
        "err_msg": "An unknown error occurred.\nCould not save the initial setup.\n{e}",
        "tz_err_title": "Timezone setup failed",
        "tz_err_msg": "Could not apply the timezone.\n{d}\nSetup was not marked complete - it will be retried on next login.",
        "locale_err_title": "Language setup failed",
        "locale_err_msg": "Could not apply the language (locale).\n{d}\nSetup was not marked complete - it will be retried on next login.",
    },
    "ja": {
        "title": "ムンタンイ Linux 初期設定",
        "header": "ムンタンイ Linux へようこそ！",
        "sub": "地域と言語を選択してください。",
        "region_lbl": "地域 (Region)",
        "lang_lbl": "言語 (Language)",
        "btn_apply": "設定完了して開始",
        "btn_mute": "🔇 BGM を消す",
        "done_title": "設定完了",
        "done_msg": "初期設定が完了しました！\n選択した地域: {r}\n選択した言語: {l}",
        "err_title": "エラー",
        "err_msg": "不明なエラーが発生しました。\n初期設定を保存できませんでした。\n{e}",
        "tz_err_title": "タイムゾーンの設定に失敗しました",
        "tz_err_msg": "タイムゾーンを適用できませんでした。\n{d}\n初期設定は完了として記録されませんでした。次回ログイン時に再試行します。",
        "locale_err_title": "ロケールの設定に失敗しました",
        "locale_err_msg": "言語 (ロケール) を適用できませんでした。\n{d}\n初期設定は完了として記録されませんでした。次回ログイン時に再試行します。",
    },
}

LANGUAGE_LABELS = {code: label for code, label, _locale in LANGUAGES}
LANGUAGE_LOCALES = {code: locale for code, _label, locale in LANGUAGES}


class OobeApp:
    def __init__(self, root):
        self.root = root
        self.bgm_proc = None
        self.region_var = tk.StringVar(value="일본 (모국 / 日本)")
        self.lang_var = tk.StringVar(value="ko")

        self.root.geometry("540x480")
        self.root.configure(bg="#1A1426")
        self.root.resizable(False, False)

        self.lbl_header = tk.Label(root, font=("Sans", 16, "bold"), bg="#1A1426", fg="#C8B6E2")
        self.lbl_header.pack(pady=(22, 6))

        self.lbl_sub = tk.Label(root, font=("Sans", 10), bg="#1A1426", fg="#EAE4F2")
        self.lbl_sub.pack(pady=(0, 14))

        # 지역 선택
        self.lbl_region = tk.Label(root, font=("Sans", 11, "bold"), bg="#1A1426", fg="#00D2CD")
        self.lbl_region.pack(anchor="w", padx=45)
        for text in ["대한민국 (Korea)", "일본 (모국 / 日本)", "은평구 (Eunpyeong)"]:
            tk.Radiobutton(
                root, text=text, variable=self.region_var, value=text,
                bg="#1A1426", fg="#EAE4F2", selectcolor="#2D2244",
                activebackground="#1A1426", activeforeground="#00D2CD",
                font=("Sans", 10)
            ).pack(anchor="w", padx=60, pady=2)

        # 언어 선택 (한국어 바로 밑에 코언어!)
        self.lbl_lang = tk.Label(root, font=("Sans", 11, "bold"), bg="#1A1426", fg="#00D2CD")
        self.lbl_lang.pack(anchor="w", padx=45, pady=(14, 0))
        for text, code, _locale in LANGUAGES:
            tk.Radiobutton(
                root, text=text, variable=self.lang_var, value=code,
                command=self.refresh_ui,
                bg="#1A1426", fg="#EAE4F2", selectcolor="#2D2244",
                activebackground="#1A1426", activeforeground="#00D2CD",
                font=("Sans", 10)
            ).pack(anchor="w", padx=60, pady=2)

        btn_frame = tk.Frame(root, bg="#1A1426")
        btn_frame.pack(pady=18)

        self.btn_mute = tk.Button(
            btn_frame, command=self.stop_bgm,
            bg="#4A3F6B", fg="#FFFFFF", font=("Sans", 10), padx=12, pady=6
        )
        self.btn_mute.pack(side="left", padx=6)

        self.btn_apply = tk.Button(
            btn_frame, command=self.apply_settings,
            bg="#00D2CD", fg="#14101D", font=("Sans", 10, "bold"), padx=16, pady=6
        )
        self.btn_apply.pack(side="left", padx=6)

        self.refresh_ui()
        self.start_bgm()
        self.root.protocol("WM_DELETE_WINDOW", self.on_close)

    def refresh_ui(self):
        t = TEXTS[self.lang_var.get()]
        self.root.title(t["title"])
        self.lbl_header.config(text=t["header"])
        self.lbl_sub.config(text=t["sub"])
        self.lbl_region.config(text=t["region_lbl"])
        self.lbl_lang.config(text=t["lang_lbl"])
        self.btn_apply.config(text=t["btn_apply"])
        self.btn_mute.config(text=t["btn_mute"])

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

    def apply_settings(self):
        code = self.lang_var.get()
        region = self.region_var.get()
        t = TEXTS[code]

        # 1) 시간대 적용 — 헬퍼의 반환 코드를 확인한다. 실패하면 완료 마커를 남기지 않고 오류 안내
        ok, detail = self.run_helper(REGION_HELPER, [region])
        if not ok:
            messagebox.showerror(t["tz_err_title"], t["tz_err_msg"].format(d=detail))
            return

        # 2) 로케일 적용 — 파일 기록만 하지 않고 시스템/세션 로케일을 실제로 바꾼다
        locale_name = LANGUAGE_LOCALES.get(code, "ko_KR.UTF-8")
        ok, detail = self.run_helper(LOCALE_HELPER, [locale_name])
        if not ok:
            messagebox.showerror(t["locale_err_title"], t["locale_err_msg"].format(d=detail))
            return

        # 3) 두 헬퍼가 모두 성공한 뒤에만 선택값과 완료 마커(LANG_FILE)를 저장한다
        try:
            os.makedirs(os.path.dirname(LANG_FILE), exist_ok=True)
            with open(LANG_FILE, "w", encoding="utf-8") as f:
                f.write(code)
            with open(REGION_FILE, "w", encoding="utf-8") as f:
                f.write(region)
        except OSError as e:
            messagebox.showerror(t["err_title"], t["err_msg"].format(e=e))
            return

        messagebox.showinfo(t["done_title"], t["done_msg"].format(
            r=region, l=LANGUAGE_LABELS.get(code, code)))
        self.stop_bgm()
        self.root.destroy()

    def on_close(self):
        self.stop_bgm()
        self.root.destroy()


if __name__ == "__main__":
    root = tk.Tk()
    app = OobeApp(root)
    root.mainloop()
