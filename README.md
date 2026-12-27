# 뭉탱이 리눅스 (Mungtaengi Linux)

Debian Stable + XFCE4 기반 커스텀 라이브 ISO 빌드 스크립트 모음입니다. (v0.2 Beta)
부팅(GRUB)부터 Plymouth 스플래시, LightDM 로그인 화면, XFCE 데스크톱, 터미널·알림·사운드까지
"뭉탱이로 있다가 유링게슝 아니그냥~" 감성의 밈 OS로 꾸며집니다.

## 구성
- `build.sh`: `debootstrap` + `chroot` + SquashFS/GRUB(BIOS·UEFI) ISO 빌드
  - 그래픽 GRUB 메뉴(gfxterm) + 부팅 스플래시 이미지 + 한글 메뉴 폰트(Noto Sans CJK KR에서 메뉴 글자만 추출)
  - 뭉탱이 팔레트(다크 퍼플 배경 + 연보라 선택 하이라이트)
- `chroot-setup.sh`: XFCE4, 테마/별칭, 웹앱, 안내 문구, Plymouth 부트 테마, 사운드 테마,
  한글 입력기(fcitx5), 자동 로그인, 알림 훅, OOBE 연동, 로케일·시간대 적용 헬퍼(`mungtaengi-set-locale`, `mungtaengi-set-region`)
- `assets/logo.txt`: `fastfetch`용 ASCII 로고
- `assets/mungtaengi-oobe.py`: 초기 설정 마법사(BGM/지역/언어 → 시간대·로케일 반영)
- `assets/apt/`: 뭉탱이 APT 저장소 오버레이 — GPG 공개키(`mungtaengi-archive-keyring.gpg`), DEB822 소스(`mungtaengi.sources`), **뭉탱이 업데이터** GUI(`mungtaengi-updater`, Tkinter), **뭉탱이 Defender** 보안 센터(`mungtaengi-defender`) + **mungtaengi-uac** (사용자 계정 컨트롤) + 클로버 방패 아이콘(`mungtaengi-defender.svg`)
- `packaging/`: APT 저장소용 `.deb` 빌드(`build-debs.sh`), 인덱스·서명 퍼블리시(`publish.sh`), 한 줄 설치 스크립트(`install.sh`), 랜딩 페이지(`../web/`), 서버 설정(`server/`)
- `assets/` 미디어 에셋(저장소에 포함 — 바로 빌드 가능):
  - `boot-splash.png`(GRUB 배경), `wallpaper.png`·`lightdm-greeting.png`·`face.png`(데스크톱·로그인 화면)
  - `plymouth/`(부팅 애니메이션 16프레임 + `mach9.png`), `sound-theme/`(이벤트 사운드 10종)
  - `login.wav`, `setup-bgm.oga`(OOBE BGM), `media/`(배경화면·GIF 클립), `raw_kane/`(방음부스 클립)
- `.github/workflows/build-iso.yml`: GitHub Actions ISO 자동 빌드 워크플로우

## 빌드
```bash
sudo ./build.sh
# 결과물: ./mungtaengi-linux-amd64.iso
```
호스트에 `debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin grub-common mtools dosfstools python3`가 필요합니다(스크립트가 apt로 설치).
배경화면·Plymouth 프레임·사운드 테마·BGM·클립까지 `assets/`에 모두 저장소와 함께 들어 있어 별도 에셋 준비 없이 바로 빌드할 수 있습니다.

### GitHub Actions 자동 빌드
`.github/workflows/build-iso.yml`이 준비되어 있습니다(`ubuntu-24.04` 러너).
- **수동 실행**: Actions 탭의 `Build Mungtaengi Linux ISO` → `Run workflow`(`workflow_dispatch`)
- **태그 빌드**: `git tag v0.2.1 && git push origin v0.2.1`처럼 `v*` 태그를 푸시하면 ISO를 빌드해 GitHub Release에 `mungtaengi-linux-amd64.iso`와 SHA-256 체크섬 파일을 자동 업로드합니다.
- 빌드를 마치면 실행 방법과 관계없이 ISO·체크섬이 Actions artifact(`mungtaengi-linux-amd64-iso`)로도 업로드됩니다.

## Debian 기본 패키지 및 업데이트 경로

새 ISO는 Debian 13(trixie)에 고정되며 기본 제공 APT 저장소 모두
`apt.opencard.uk`를 통해 연결됩니다.

| 저장소 | URI | 서명 키 |
|---|---|---|
| Debian 일반 패키지 (`trixie`) | `https://apt.opencard.uk/debian` | Debian 공식 아카이브 |
| Debian 포인트 업데이트 (`trixie-updates`) | `https://apt.opencard.uk/debian` | Debian 공식 아카이브 |
| Debian 보안 업데이트 (`trixie-security`) | `https://apt.opencard.uk/debian-security` | Debian 공식 아카이브 |
| 뭉탱이 전용 OS 업데이트 (`stable`) | `https://apt.opencard.uk` | 뭉탱이 공식 아카이브 |

중계된 Debian 패키지는 공식 Debian 서명으로 검증하며 뭉탱이 전용
저장소는 별도 설정(`mungtaengi.sources`)과 서명 키를 그대로
사용합니다. ISO 빌드 자체는 대용량 다운로드를 고려해 공식 Debian
서버에서 직접 받습니다.

기존 설치에서는 APT 소스 설정을 백업한 후 Debian 13의 세 기본
저장소를 위 중계 경로로 바꿀 수 있습니다. 사용자 지정 저장소 및
뭉탱이 전용 저장소의 설정은 유지하세요. 중계 장애 시 Debian 일반/
포인트 업데이트 URI는 `https://deb.debian.org/debian/`, 보안 업데이트
URI는 `https://security.debian.org/debian-security`로 되돌릴 수 있습니다.
이 경우에도 trixie 계열의 배포판 이름과 Debian 서명 키를 유지하세요.

## APT 저장소 (apt.opencard.uk)

> 📦 **APT 저장소 관리(랜딩 페이지·패키지 빌드·`publish.sh`·GitHub Actions 자동 배포)는 [opencard-memory/mungtaengi-apt](https://github.com/opencard-memory/mungtaengi-apt) 에서 합니다.** 이 저장소의 `packaging/`·`web/`·`assets/apt/` 는 ISO 빌드 오버레이용 사본입니다.

뭉탱이 리눅스 공식 Debian APT 저장소: **https://apt.opencard.uk** (Oracle `dc01` 의 `/srv/mungtaengi-apt/`, Cloudflare Tunnel 뒤 nginx)

```bash
# 한 줄 설치: 키링 + DEB822 소스 등록 + apt update + 뭉탱이 업데이터 설치
sudo sh -c "$(curl -fsSL https://apt.opencard.uk/install.sh)"

# 수동 연결
sudo curl -fsSL https://apt.opencard.uk/mungtaengi-archive-keyring.gpg -o /usr/share/keyrings/mungtaengi-archive-keyring.gpg
sudo curl -fsSL https://apt.opencard.uk/mungtaengi.sources -o /etc/apt/sources.list.d/mungtaengi.sources
sudo apt update && sudo apt install mungtaengi-updater mungtaengi-defender
```

| 패키지 | 버전 | 설명 |
|---|---|---|
| `mungtaengi-archive-keyring` | 2026.12.27 | 저장소 GPG 공개키(`/usr/share/keyrings/mungtaengi-archive-keyring.gpg`)와 DEB822 소스(`/etc/apt/sources.list.d/mungtaengi.sources`, `Signed-By` 지정) |
| `mungtaengi-release` | 1.3 | 뭉탱이 리눅스 1.0 (Yuringesung) 버전 메타 패키지 (`/etc/mungtaengi-release`) — 키링·업데이터·Defender·Wine·OBS Studio 의존 |
| `mungtaengi-updater` | 1.0.3 | 케인 밈 컨셉 업데이트 GUI — `apt.opencard.uk` 변경사항 확인, 자동 시작·1시간 주기 백그라운드 확인, `pkexec` 실행·진행 로그, 앱 메뉴 **시스템 > 뭉탱이 업데이터** (`mungtaengi-updater --check` 로 터미널 확인) |
| `mungtaengi-defender` | 1.0.0 | Windows 보안 스타일 **뭉탱이 Defender 보안 센터**(빠른/전체/폴더/파일/시스템 검사 · 정의 업데이트 `defender.opencard.uk` · 클라우드 해시 평판 조회 · EICAR 테스트 · 실시간 감시 · 격리소 · 제외 · 경고 배너/팝업 · 클로버+방패 아이콘) + **mungtaengi-uac** (Windows 사용자 계정 컨트롤 스타일 동의 창 · `--cmd/--confirm/--askpass` · `/etc/profile.d/mungtaengi-uac.sh` 로 데스크톱 터미널 일반 `sudo <명령>` 에 UAC 창) |

- 서명 키: `Mungtaengi Linux Archive Signing Key <apt@opencard.uk>` (RSA 4096, 지문 `18F1 D785 9B5F 2D32 7604 5394 AC11 CBFA 4850 40E0`)
- 구조: `pool/main/m/<패키지>/<패키지>_<버전>_all.deb` · `dists/stable/{InRelease,Release,Release.gpg}` · `dists/stable/main/binary-{amd64,all}/{Packages,Packages.gz,Release}`
- 새 `.deb` 퍼블리시(`dc01`): `/opt/mungtaengi-apt/publish.sh` (pool 스캔 → `apt-ftparchive` 인덱스 → `gpg` 로 `InRelease`·`Release.gpg` 서명 → `gpgv` 자체 검증)
- ISO 빌드(`chroot-setup.sh`)는 `assets/apt/` 오버레이로 키링·소스·업데이터를 넣고, 빌드 중 `apt.opencard.uk` 에서 패키지 설치를 시도합니다(저장소에 못 닿으면 로컬 오버레이로 폴백해 워크플로가 깨지지 않습니다).

## 밈 OS 구성

### 부팅 화면
- **GRUB 메뉴 4종**
  1. `Mungtaengi Linux Live (뭉탱이로 있다가 유링게슝 아니그냥~)` — 기본 부팅
  2. `Omega Kane Mode (오메가 케인 각성 모드 - 성능 우선)`
  3. `Safe Mode (할아방탱이 보호 모드 - nomodeset)`
  4. `Diagnostic Mode (잠시 소란이 있었어요 - 점검 모드)`
- **Plymouth**: `assets/plymouth/frame_*.png` 16프레임 애니메이션 + "마하 9 속도로 부팅 중..." 텍스트
- **LightDM**: 자동 로그인(`kane`, XFCE 세션), 배경 인사말 "케인인님 한판 해요!", 아바타(`face.png`)

### 데스크톱 (XFCE4)
- 팔레트: 다크 퍼플 `#1A1426`/`#14101D`, 전경 `#EAE4F2`, 연보라 `#C8B6E2`, 장풍 시안 `#00D2CD`,
  녹즙 `#1E6F00`, 뭉탱이 블루 `#768CE1`, 경고 `#FF4D6D`
- GTK 테마 `Adwaita-dark`, 상단 패널 반투명 다크 퍼플, 바탕화면 자동 적용(모니터 이름별)
- 로그인 인사 알림(notify-send) + 디스크 용량 경고
- 한글 입력기: fcitx5 + hangul 자동 시작, 기본 입력 방식 hangul (`Ctrl+Space` 전환)

### 터미널
- 오타 리액션(`command_not_found_handle`) 5종 랜덤
- alias: `겨울배`, `가을게`, `뭉탱이`(fastfetch), `묶음`(tar -czvf), `오메가케인`(sudo -i),
  `정품맞아`(apt-cache policy), `파악다했다`(종료), `비밀경제`(btop), `조용`(음소거 토글),
  `광고뿅`(clear), `안죄송해`, `한판해요`, `조이고`
- `jok-check`: 노랑맨 / 빨개맨 랜덤 컨디션 알림
- `apt` 래퍼: 케인인님 말투 멘트, `badpass_message`: "죄송합니다! 다시 한 번만 봐주십쇼!"

### 앱 리네이밍
| 패키지 | 표시 이름 |
|---|---|
| vlc | 영도 감상실 |
| mousepad | 법회 판결문 작성기 |
| btop | 비밀경제 상황판 |
| retroarch | 정인오락실 아카이브 |
| klavaro / tuxtype / typespeed | 노량진 타자 훈련소 |
| firefox-esr | 코무위키 & 치지직 (기본 북마크 포함) |
| Fightcade 런처 | KOF 노인전 경기장 |
| 기본 웹앱 | 조이고뉴스, 조이고뉴스 2, JEGA TV |

### 사운드·알림
- 사운드 테마 `/usr/share/sounds/mungtaengi/` (Ogg Vorbis `.oga` 44.1 kHz, `Inherits=freedesktop`)
  - `desktop-login` ← 웰!컴투더뭉!탱이월드 / `desktop-logout` ← 빠이빠이야 / `dialog-error` ← ㅇㅇㄱㄴ
  - `dialog-warning` ← 어어 어! / `message-new-instant` ← 띠용 / `device-added` ← 춘잣
  - `device-removed` ← 뿌웅 / `trash-empty` ← 자서뭉탁씹니닥 / `dialog-information` ← 오옹나이스
  - `audio-volume-change` ← 언!
- `libcanberra` + `xfconf-query`(`/Net/SoundThemeName=mungtaengi`, 이벤트음 켬), GSettings 기본값 오버라이드
- 로그인 사운드(`login.wav`, 44.1 kHz) 1회 재생, NetworkManager 연결/해제 알림("동인천역 도착" / "도망가지마! 맞서 싸워!"), apt 완료 알림("오옹 나이스!")
- 초기 설정 마법사: `setup-bgm.oga` BGM + 지역 "일본 (모국 / 日本)" + 언어 "한국어 / 코언어", 선택 지역을 시간대에 반영

## v0.2 Beta 수정 내역
- GRUB 메뉴가 텍스트 모드로 뜨고 한글이 `????`로 깨지던 문제 → gfxterm + 배경 이미지 + 한글 폰트 + 팔레트 색상
- Plymouth 미설치로 부팅 중 검은 화면만 나오던 문제 → Plymouth 설치, 무빙맨 테마·"마하 9 속도로 부팅 중..." 적용 및 initramfs 갱신
- lightdm 자동 로그인이 없어 매번 kane/kane을 입력해야 하던 문제 → 자동 로그인 + 인사말 배경 + 아바타
- fcitx5가 자동 시작되지 않고 입력기 환경변수가 셸(bash)에만 있던 문제 → autostart 등록 + `/etc/environment` + 기본 프로필(hangul)
- OOBE 자동 실행 .desktop의 `sh -c '...'` 따옴표 문제 → 래퍼 스크립트(`mungtaengi-oobe-session`)로 교체
- 앱 이름 변경 시 `firefox-esr`의 `&`가 sed 치환 문자열로 먹혀 이름이 깨지던 문제 → awk로 교체
- OOBE: BGM(mpv) 실행 실패 시 앱이 죽던 문제, 저장 실패 예외 처리, 지역 선택을 시간대에 반영(sudo 헬퍼)
- 사운드 테마·BGM·로그인 사운드가 192 kHz로 인코딩돼 있던 문제 → 44.1 kHz로 재인코딩, 앞뒤 무음 제거·피크 정규화
- 사운드 테마·배경화면·아바타·미디어/클립이 설치되지 않던 문제 → 설치 및 XFCE 세션에서 사운드 테마/배경/패널 자동 적용
- 로그인 사운드가 `play`(sox)에만 의존해 PipeWire 초기화 전 실패하던 문제 → `paplay` 대기 후 재생, 폴백 sox
- 누락된 밈 OS 요소 보강: alias 4종, 오타 리액션 1종, 환영 문구 1종, KOF 노인전 경기장·추가 앱 리네이밍,
  파이어폭스 기본 북마크, 네트워크/업데이트/디스크 알림 문구
- 시스템 트레이 네트워크 설정 앱(`network-manager-gnome`)과 다크 GTK 테마(`gnome-themes-extra`) 누락 → 추가
- build.sh: INT/TERM 트랩이 종료하지 않던 문제, 커널/initrd 다중 매치 복사 문제, mksquashfs `-noappend -no-xattrs`·`-Xbcj x86` 정리
- OOBE 언어 선택이 안내 문구만 바꾸고 시스템 로케일은 그대로이던 문제 → `mungtaengi-set-locale` 헬퍼로 `/etc/default/locale`·`~/.xprofile`·`~/.config/environment.d`에 실제 적용, `locale.gen`에 `ko_KR.UTF-8`·`en_US.UTF-8`·`ja_JP.UTF-8` 생성
- OOBE 시간대·로케일 적용이 실패해도 완료 마커를 먼저 저장하던 문제 → 두 헬퍼의 반환 코드를 확인하고, 실패하면 완료 마커를 남기지 않고 오류 안내(다음 로그인 때 재시도)
- 미디어 에셋을 저장소에 모두 포함(에셋 포함 바로 빌드 가능) + GitHub Actions ISO 빌드 워크플로우 추가

## v0.2.2-beta 변경 사항 (이번 ISO)
- 🛡 **뭉탱이 Defender 1.0.0 기본 탑재**: Windows 보안(Windows Defender) 스타일 보안 센터 GUI + CLI(`mungtaengi-defender`)
  - 홈: **조치가 필요하지 않습니다** / **조치 필요** 상태 카드 · 마지막 검사 · 검사 파일 수 · 정의 버전
  - 검사: 빠른 검사(`~/Downloads`·`~/Desktop`·`/tmp`·`~/.local/bin`) · 전체 검사 · 폴더/파일 지정 · 시스템 영역 검사(관리자, UAC)
  - 정의 업데이트: `https://defender.opencard.uk/api/v1/signatures` (EICAR 표준 테스트 · 오픈소스 악성 해시 피드 — 매일 04:00 KST 자동 동기화)
  - 보호 기능: 실시간 감시 · 클라우드 기반 보호(해시 평판 조회) · 자동 샘플 제출(해시·위협명만) · 제외(폴더/확장자)
  - 위협 발견 시 빨간 배너 + 경고 팝업: **격리** · **제거** · **디바이스에서 허용** · 격리소(zlib 압축 격리 · 복원 · 영구 삭제)
  - 앱 아이콘: 케인 밈 **클로버 + 보안 방패** SVG(`Icon=mungtaengi-defender`) · 바탕화면 바로가기·앱 메뉴 **시스템 > 뭉탱이 Defender**
- 🔐 **mungtaengi-uac (Windows 사용자 계정 컨트롤 스타일)**: 파란 방패 배너 "사용자 계정 컨트롤 — 이 앱이 디바이스를 변경할 수 있도록 허용하시겠어요?" + 앱 이름·게시자·명령줄 + [예]/[아니요] · `--askpass` 비밀번호 입력란
  - 데스크톱 터미널의 일반 `sudo <명령>` 마다 UAC 창(`/etc/profile.d/mungtaengi-uac.sh` · `/etc/bash.bashrc` 연결)
  - `sudo -n`·`-S`·`-l`·`-v`·`-k`·`-K`·`-h`·`-V`·`--help`·`--version` 등 비대화형·조회 호출과 SSH·비GUI TTY 는 그대로 통과
  - 뭉탱이 Defender 의 시스템 영역 검사·관리자 격리도 이 창을 거칩니다
- ⌨ **XFCE 윈도우 스타일 단축키·시작 메뉴·휴지통 아이콘·사운드 테마·OOBE 튜토리얼** 반영
- 🍷 **Wine · OBS Studio 기본 탑재**(`mungtaengi-release 1.3`) · **뭉탱이 업데이터 1.0.3**(로그인 자동 시작 · 1시간 주기 백그라운드 확인 · `--with-new-pkgs`)
- APT 저장소: `mungtaengi-defender 1.0.0` · `mungtaengi-release 1.3` · `mungtaengi-updater 1.0.3` 게시(`https://apt.opencard.uk`)

## v0.2.2 수정 내역
- OOBE 언어 라디오 버튼에 코드(`ko`, `en` 등)만 보이고 선택해도 반응이 없던 문제
  → `LANGUAGES` 언패킹 순서(`code, label, locale`)를 고쳐 사람이 읽는 이름을 표시하고
  값에는 코드가 들어가도록 수정, `refresh_ui`·`apply_settings` 도 알 수 없는 값에
  안전하게 폴백 + 오류는 `~/.config/mungtaengi-oobe-error.log` 에 기록
- XFCE 세션에 polkit GUI 인증 에이전트가 없어 뭉탱이 업데이터 `pkexec` 가
  `exit 127`(/dev/tty 폴백 실패)로 죽던 문제 → Debian trixie 표준 해법인
  `mate-polkit` 설치(XFCE에서 자동 시작) + `mungtaengi-polkit-agent` 보강 래퍼와
  autostart 등록 + `pkexec·polkitd` 명시 설치
- 아이콘 누락: `xsettings.xml` 의 `IconThemeName=Tango`(미설치 테마)와
  `librsvg2-common`(SVG 로더) 누락 → `elementary-xfce-icon-theme` + `librsvg2-common`
  설치, `IconThemeName=elementary-xfce` 로 고정, 웹앱 아이콘을 실제 존재하는
  이름(`internet-web-browser`, `internet-news-reader`, `video-display`)으로 교체,
  Firefox 트레이 아이콘 별칭(`firefox.png`), 바탕화면 런처 실행 비트·trusted
  메타데이터(`gio set metadata::xfce-exe-checksum`) 유지
- 뭉탱이 업데이터 1.0.2 오버레이 반영: polkit policy
  (`uk.opencard.mungtaengi.updater.policy`), polkit 에이전트 자동 감지·스폰,
  실패 시 Tkinter 비밀번호 창 → `sudo -S` 폴백

## 주의사항
- 미디어 에셋은 저장소에 포함되어 있어 clone 후 바로 빌드할 수 있습니다.
- 빌드 산출물(`*.iso`, `mungtaengi-build/`, `*.part*`)과 백업/압축 파일(`*-backup*`, `*.tar.gz`)은 `.gitignore`로 저장소에 올리지 않습니다.
- `assets/raw/`는 가공 전 원본 소스 전용 자리로 비워 두었습니다(`.gitignore` 대상).

커뮤니티에서 금지된 밈과 저작권 차단 소재는 스크립트·문구·에셋 어디에도 넣지 않습니다.

빌드된 ISO는 GitHub Releases에서 내려받을 수 있습니다.
