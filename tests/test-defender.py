#!/usr/bin/env python3
"""v0.2.2-beta: 뭉탱이 Defender · mungtaengi-uac 자산과 chroot 반영 검증 (네트워크 불필요)."""
import ast
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "apt"
SETUP = (ROOT / "chroot-setup.sh").read_text(encoding="utf-8")

for name in ("mungtaengi-defender", "mungtaengi-uac", "mungtaengi-uac-sudo-askpass",
             "mungtaengi-uac.sh", "mungtaengi-defender.desktop", "mungtaengi-defender.svg"):
    p = ASSETS / name
    assert p.is_file() and p.stat().st_size > 0, f"missing asset {p}"

# 파이썬 앱 문법 검사
for pyf in ("mungtaengi-defender", "mungtaengi-uac"):
    src = (ASSETS / pyf).read_text(encoding="utf-8")
    ast.parse(src)
    assert src.startswith("#!/usr/bin/python3"), pyf

# mungtaengi-defender: 핵심 기능 키워드
d = (ASSETS / "mungtaengi-defender").read_text(encoding="utf-8")
for k in ("조치가 필요하지 않습니다", "조치 필요", "실시간 감시", "클라우드 기반 보호", "자동 샘플 제출",
          "제외 (Exclusions)", "위협이 발견되었습니다", "격리", "제거", "디바이스에서 허용",
          "mungtaengi-uac", "defender.opencard.uk"):
    assert k in d, f"mungtaengi-defender missing {k!r}"

# mungtaengi-uac: 모드/문구
u = (ASSETS / "mungtaengi-uac").read_text(encoding="utf-8")
for k in ("--askpass", "--confirm", "--cmd", "사용자 계정 컨트롤", "이 앱이 디바이스를 변경할 수 있도록 허용하시겠어요?",
          "이 명령이 디바이스를 변경할 수 있도록 허용하시겠어요?", "게시자"):
    assert k in u, f"mungtaengi-uac missing {k!r}"

# sudo 래퍼: 안전 조건
sh = (ASSETS / "mungtaengi-uac.sh").read_text(encoding="utf-8")
for k in ("sudo()", "mungtaengi-uac --confirm", "SUDO_ASKPASS=/usr/lib/mungtaengi-uac/sudo-askpass",
          "-n|-S|-l|-v|-k|-K|-h|-V|--help|--version", "DISPLAY", "WAYLAND_DISPLAY", "[ -t 0 ]"):
    assert k in sh, f"mungtaengi-uac.sh missing {k!r}"

# 아이콘: 클로버 + 방패
svg = (ASSETS / "mungtaengi-defender.svg").read_text(encoding="utf-8")
assert "<svg" in svg and "cloverLeaf" in svg and "rotate(90 32 32)" in svg and "defShield" in svg
desktop = (ASSETS / "mungtaengi-defender.desktop").read_text(encoding="utf-8")
assert "Icon=mungtaengi-defender" in desktop and "Exec=/usr/bin/mungtaengi-defender" in desktop

# chroot-setup.sh 반영
for k in ("mungtaengi-defender", "install_mungtaengi_defender_overlay", "mungtaengi-uac-sudo-askpass",
          "/etc/profile.d/mungtaengi-uac.sh", "/etc/bash.bashrc", "mungtaengi-defender.desktop"):
    assert k in SETUP, f"chroot-setup.sh missing {k!r}"

# bash 문법
p = subprocess.run(["bash", "-n", str(ROOT / "chroot-setup.sh")], capture_output=True, text=True)
assert p.returncode == 0, p.stderr
print("OK test-defender.py — assets & chroot-setup 반영 확인")
sys.exit(0)
