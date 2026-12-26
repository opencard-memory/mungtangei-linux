#!/usr/bin/env python3
"""Check build and runtime APT source layout without modifying host APT config."""
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
build = (root / "build.sh").read_text()
setup = (root / "chroot-setup.sh").read_text()
assert re.search(r"^debootstrap --arch=amd64 --variant=minbase trixie .*http://deb\.debian\.org/debian/$", build, re.M)
assert "ca-certificates \\\n" in setup
assert setup.index("apt-get clean") < setup.index("APT_RUNTIME_EOF")
sources = re.search(r"cat << 'APT_RUNTIME_EOF' > /etc/apt/sources\.list\n(.*?)\nAPT_RUNTIME_EOF", setup, re.S).group(1)
rows = sources.splitlines()
key = "[signed-by=/usr/share/keyrings/debian-archive-keyring.gpg]"
components = "main contrib non-free non-free-firmware"
assert rows == [
    f"deb {key} https://apt.opencard.uk/debian trixie {components}",
    f"deb {key} https://apt.opencard.uk/debian-security trixie-security {components}",
    f"deb {key} https://apt.opencard.uk/debian trixie-updates {components}",
]
custom = (root / "assets/apt/mungtaengi.sources").read_text()
assert "URIs: https://apt.opencard.uk\n" in custom
assert "Suites: stable\n" in custom
assert "Signed-By: /usr/share/keyrings/mungtaengi-archive-keyring.gpg\n" in custom
for script in ("build.sh", "chroot-setup.sh"):
    subprocess.run(["bash", "-n", str(root / script)], check=True)
with tempfile.TemporaryDirectory() as tmp:
    testdir = Path(tmp)
    lists = testdir / "lists"
    lists.mkdir()
    source = testdir / "sources.list"
    source.write_text(sources + "\n")
    parts = testdir / "sources.list.d"
    parts.mkdir()
    (parts / "mungtaengi.sources").write_text(custom)
    cmd = [
        "apt-get", "-o", f"Dir::Etc::sourcelist={source}",
        "-o", f"Dir::Etc::sourceparts={parts}",
        "-o", f"Dir::State::lists={lists}",
        "-o", "Acquire::Languages=none",
        "-o", "APT::Get::List-Cleanup=0",
        "--print-uris", "update",
    ]
    output = subprocess.check_output(cmd, text=True)
    assert "https://apt.opencard.uk/debian/dists/trixie/InRelease" in output, output
    assert "https://apt.opencard.uk/debian-security/dists/trixie-security/InRelease" in output, output
    assert "https://apt.opencard.uk/debian/dists/trixie-updates/InRelease" in output, output
    assert "https://apt.opencard.uk/dists/stable/InRelease" in output, output
    assert "https://apt.opencard.uk/debian/dists/trixie-security" not in output
    assert "http://deb.debian.org/" not in output and "http://security.debian.org/" not in output
print("PASS: all runtime repositories routed through OpenCard, separate Debian/Mungtaengi signatures, direct build bootstrap and APT URI parsing")
