#!/usr/bin/env python3
import os
import subprocess
import tkinter as tk
from tkinter import messagebox

BGM_PATH = "/etc/mungtaengi/setup-bgm.oga"
LANG_FILE = os.path.expanduser("~/.config/mungtaengi-lang")
REGION_FILE = os.path.expanduser("~/.config/mungtaengi-region")
REGION_HELPER = "/usr/local/bin/mungtaengi-set-region"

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
    },
}

class OobeApp:
    def __init__(self, root):
        self.root = root
        self.bgm_proc = None
        self.region_var = tk.StringVar(value="일본 (모국 / 日本)")
        self.lang_var = tk.StringVar(value="ko")

        self.root.geometry("500x390")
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
        for text, code in [("한국어 (Korean)", "ko"), ("코언어 (정체불명의 한국어)", "koeo")]:
            tk.Radiobutton(
                root, text=text, variable=self.lang_var, value=code,
                command=self.refresh_ui,
                bg="#1A1426", fg="#EAE4F2", selectcolor="#2D2244",
                activebackground="#1A1426", activeforeground="#00D2CD",
                font=("Sans", 10)
            ).pack(anchor="w", padx=60, pady=2)

        btn_frame = tk.Frame(root, bg="#1A1426")
        btn_frame.pack(pady=22)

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

    def apply_region(self, region):
        # 선택한 지역을 시스템 시간대에 반영 (sudo NOPASSWD 헬퍼 호출, 실패해도 계속 진행)
        if not os.path.exists(REGION_HELPER):
            return
        try:
            subprocess.run(
                ["sudo", "-n", REGION_HELPER, region],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                timeout=5, check=False,
            )
        except (OSError, subprocess.SubprocessError):
            pass

    def apply_settings(self):
        code = self.lang_var.get()
        region = self.region_var.get()
        t = TEXTS[code]

        try:
            os.makedirs(os.path.dirname(LANG_FILE), exist_ok=True)
            with open(LANG_FILE, "w", encoding="utf-8") as f:
                f.write(code)
            with open(REGION_FILE, "w", encoding="utf-8") as f:
                f.write(region)
        except OSError as e:
            messagebox.showerror(t["err_title"], t["err_msg"].format(e=e))
            return

        self.apply_region(region)

        messagebox.showinfo(t["done_title"], t["done_msg"].format(
            r=region, l="코언어" if code == "koeo" else "한국어"))
        self.stop_bgm()
        self.root.destroy()

    def on_close(self):
        self.stop_bgm()
        self.root.destroy()

if __name__ == "__main__":
    root = tk.Tk()
    app = OobeApp(root)
    root.mainloop()
