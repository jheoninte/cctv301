# CCTV 301호 (CCTV 301)

고정 CCTV 영상을 돌려 보며 이상 징후를 찾고, 증거를 붙여 보고서를 제출하는 세로형 모바일 수사 게임. 첫 시장은 일본이라 게임 UI와 케이스 텍스트는 일본어다. 개발 문서는 한국어로 쓴다.

- 엔진: Godot 4.7 이상 (4.7.2에서 테스트). 4.4는 Theora 영상 시크가 안 돼서 쓰지 않는다
- 화면: 720×1280 세로, `canvas_items` 스트레치
- 영상: Google Veo로 생성 → `tools/cctv_filter.py`로 CCTV 필터 + Ogg Theora(.ogv) 변환
- 기획서: [CCTV 301호 게임 기획서 v0.1](https://claude.ai/artifact/LakmQahur8iQVhgVzYtH47), [Case 1 샷 리스트와 프롬프트](https://claude.ai/artifact/EJEM6kakCYNWxZrYyWheAZ)

## 바로 실행

1. Godot 4.7+로 이 폴더의 `project.godot`를 연다.
2. F5. 영상이 없으면 각 클립 자리에 "仮映像" 플레이스홀더(장면 설명 + 8초 타이머)가 나온다.

실제 영상 재생 경로를 미리 보려면 (ffmpeg 필요):

```
python tools/make_placeholder_clips.py      # assets/video/_placeholder/case01/*.ogv (git 제외)
```

생성 후 에디터를 한 번 열어 임포트하면 플레이스홀더 대신 이 .ogv가 재생된다.

## Android 유료 APK

Android 유료 브랜치는 앱 구매에 시즌 1의 사건 10개를 모두 포함한다. 사건은 기존 순서대로 열리며, 조사·판정 힌트는 횟수 제한 없이 볼 수 있다.

Android APK를 다시 빌드하려면 Godot 4.7.2 Android 내보내기 템플릿과 SDK/JDK를 설정한 뒤 `tools/export_presets.android-paid.cfg`를 프로젝트 루트의 `export_presets.cfg`로 복사한다. `builds` 폴더를 만들고 아래 명령을 실행한다.

```powershell
godot --headless --path . --export-debug "Android Paid" builds/CCTV301-Android-Paid.apk
```

스토어용으로 내보낼 때는 배포 키를 Android 프리셋에 설정하고 `--export-release`를 사용한다.

## 원스토어 및 Xiaomi 무료판

원스토어와 Xiaomi는 무료 게임과 리워드 광고, 사건 해결 후 전면 광고를 사용한다. 광고 제거 인앱 상품은 원스토어판에서 제공한다. 두 Gradle 프리셋은 패키지 ID `jp.interest.cctv301`를 공유한다. 기존 유료판 소스와 APK는 `codex/android-paid` 브랜치를 참조한다.

출시 빌드에는 배포 서명과 Android AdMob 앱 ID 및 리워드·전면 광고 단위 ID가 필요하다. Android 디버그 빌드는 Google 테스트 광고 단위를 사용한다. 배포 환경을 갖춘 뒤 `tools/export_presets.android-stores.cfg`를 로컬 `export_presets.cfg`로 사용한다.

원스토어 프리셋은 `tools/android_store/build-billing.ps1`로 빌드한 플러그인을 사용한다. `-Market one-store`, Android SDK의 `platforms/android-36/android.jar`를 가리키는 `-AndroidJar`, Gradle 내보내기 템플릿의 Godot AAR을 가리키는 `-GodotAar`를 지정한다. 원스토어 콘솔의 해당 앱에 표시되는 IAP 공개 키는 내보낼 때 `CCTV301_ONESTORE_PUBLIC_KEY` 환경 변수로 설정한다.

```powershell
godot --headless --path . --export-release "ONE Store" builds/CCTV301-ONEStore.apk
godot --headless --path . --export-release "Xiaomi GetApps" builds/CCTV301-Xiaomi.apk
```

## 테스트

```
godot --headless --path . --import                              # 처음 한 번 (또는 에디터로 열기)
godot --headless --path . --script res://tests/run_tests.gd     # 단위 테스트
godot --headless --path . -- --smoke                            # 타이틀~판정 전체 흐름, "SMOKE OK" 출력
```

창을 띄워 실행하면 `-- --smoke --shots=<폴더>`로 화면별 스크린샷을 저장한다.

일반 실행에서는 사건 01~10이 해결 순서대로 해금된다. 개발 빌드에서는 `godot --path . -- --preview-case=case09 --lang=ja`로 해당 사건의 브리핑을 바로 열 수 있다.

시즌 전체 진행은 `godot --headless --path . -- --smoke --season`으로 확인한다. 사건 01~10의 증거 수집, 보고서 제출, 순차 해금, 사건 09 이어하기, 엔딩을 검사한다.

## 구조

```
project.godot
scenes/main.tscn                 루트 씬 (main.gd만 붙어 있음)
scripts/
  main.gd                        화면 전환: title → briefing → investigation ⇄ report → verdict
  autoload/game_state.gd         GameState 오토로드: 발견한 단서, 본 클립, 힌트, 제출 횟수
  core/case_data.gd              case.json 로더와 검증 (CaseData)
  core/verdict.gd                보고서 판정, 씬 의존 없음 (Verdict)
  ui/ui_kit.gd, ui_text.gd       공통 스타일, UI 문자열(일본어)
  ui/clip_player.gd              영상 패널 (ClipPlayer): .ogv 또는 플레이스홀더 + 카메라명/타임스탬프/REC 오버레이
  ui/*_screen.gd                 화면 5개, UI는 코드로 생성
data/cases/index.json            케이스 목록과 유료 상품
data/cases/caseNN/case.json      케이스별 전체 내용 (카메라, 시간대, 클립, 단서, 보고서 질문, 정답, 판정 문구, 힌트)
assets/video/<case>/clip_XX.ogv  최종 영상 (Veo → 필터 → 여기)
assets/keyframes/<case>/C1.png   카메라별 기준 키프레임 (영상 없을 때 플레이스홀더 배경)
assets/fonts/                    일본어 폰트 (TASKS 참고)
tools/                           ffmpeg 스크립트
tests/                           단위 테스트, 스모크 테스트
docs/                            MVP 계획, 작업 목록, 케이스 포맷
```

## 핵심 규칙

- 케이스 내용은 전부 `case.json`에 둔다. 새 케이스는 코드 수정 없이 JSON과 영상만 추가한다. 형식은 [docs/CASE_FORMAT.md](docs/CASE_FORMAT.md).
- 타임스탬프와 카메라 이름은 영상에 굽지 않고 게임이 그린다. AI 영상 속 숫자는 프레임마다 흔들리기 때문이다.
- 영상 파일명은 `clip_<id>.ogv` (`id`는 case.json의 클립 id, 예: `clip_05.ogv`).

새 컴퓨터에서 이어서 작업하려면 [docs/HANDOFF.md](docs/HANDOFF.md)부터 읽는다. 작업 목록은 [docs/TASKS.md](docs/TASKS.md), 3일 계획은 [docs/MVP_PLAN.md](docs/MVP_PLAN.md). Codex 등 코딩 에이전트는 [AGENTS.md](AGENTS.md)를 먼저 읽는다.
