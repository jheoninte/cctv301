# 인수인계: 다른 컴퓨터에서 이어서 개발하기

> 2026-12-15 영상 인계와 최신 작업 브랜치는 [최종 영상 인계](VIDEO_HANDOFF.md)를 따른다.


2026-12-12 기준. 사람(jun)과 코딩 에이전트(Claude, Codex) 모두 이 문서부터 읽는다.

## 1. 현재 상태 한눈에

| 항목 | 상태 |
|---|---|
| 엔진 | Godot **4.7.2** (4.4는 Theora 시크 불가라 쓰지 않음) |
| 시즌 1 (10사건, 3막) | `codex/season1-v7`에서 사건 01~10 구현. 일반 빌드는 01~05, 개발 빌드에서는 `-- --wip`로 06~10을 순서대로 확인할 수 있다. 설정은 [SEASON1_v7.md](SEASON1_v7.md), 정식 리소스 제작은 [release_prompts/](release_prompts/README.md) |
| BM | 전 사건 무료, 순서대로 해금. 무료 유저는 리워드 광고 완료 후 영상 힌트를 본다. IAP `jp.interest.cctv301.noads`는 자동 광고를 제거하고 영상 힌트를 광고 없이 제공한다. |
| UI | 콘솔 스타일, 보고서(질문 3~4개 × 증거 2장), 판정 안내와 보고서·영상 복귀, 사건 재구성, 공유 카드, 리뷰 요청(1·2사건 후 + 설정의 応援する) |
| 언어 | 게임 내 19개 언어 및 OS 자동 선택. [폴리싱 완료 번역 시트](../localization/CCTV301_Translation_Polished.xlsx)의 1,009개 키를 게임 CSV에 적용했다. 맥북에서 Godot `--import`로 번역과 폰트를 가져온 뒤 빌드한다. [LOCALIZATION.md](LOCALIZATION.md) |
| iOS | TestFlight 1.0 (5)까지 업로드. **다음 빌드 번호 6**. 절차는 [IOS.md](IOS.md) |
| Android | 디버그 APK 빌드 확인 ([ANDROID.md](ANDROID.md)). 출시는 iOS 다음 |

기본 테스트는 [README](../README.md#테스트)를 참고한다. 시즌 전체는 `godot --headless --path . -- --smoke --wip --season`으로 확인한다.

## 2. 새 컴퓨터 준비

1. 시즌 1 작업 브랜치를 받는다. 새로 받는 경우:
   ```
   git clone -b codex/season1-v7 https://github.com/jheoninte/cctv301.git
   cd cctv301
   ```
   이미 복제한 저장소에서는 `git fetch origin` 후 `git switch codex/season1-v7`로 전환한다. 로컬 브랜치가 이미 있으면 `git pull --ff-only`로 최신 변경을 받는다.
2. Godot 4.7.2 standard 버전 설치 (https://godotengine.org/download/archive/4.7.2-stable/). .NET 버전은 필요 없다.
3. Godot에서 `project.godot`를 열고 첫 임포트가 끝나면 F5로 실행. 첫 임포트는 영상·이미지가 많아 몇 분 걸린다.
4. 영상·폰트 작업을 할 때만: ffmpeg(libtheora, libvorbis 포함)와 Python 3 (`pip install fonttools`).
   - Windows: `winget install Gyan.FFmpeg`
   - macOS: `brew install ffmpeg python`

### git에 없는 파일 (공개 저장소라 일부러 뺀 것)

| 파일 | 언제 필요 | 만드는 법 |
|---|---|---|
| `export_presets.cfg` | iOS/Android 내보내기 | iOS: `tools/export_presets.ios.cfg`를 복사하고 `app_store_team_id`에 팀 ID를 넣는다. Android: [ANDROID.md](ANDROID.md) |
| `ios/plugins/firebase/GoogleService-Info.plist` | iOS 내보내기 (없으면 실패) | Firebase 콘솔 → 프로젝트 `cctv301-game` → 프로젝트 설정 → iOS 앱에서 다운로드 |
| `addons/admob/ios/bin/`, `addons/admob/android/bin/` | 광고가 들어간 빌드 | AdMob 플러그인이 받아 온다 ([IOS.md](IOS.md)) |
| 원본 mp4 (`assets/raw/`) | 영상 재가공 | 용량 때문에 git 밖에 둔다. 게임은 `.ogv`만 쓴다 |
| `.godot/` | 자동 생성 | 에디터가 임포트 때 만든다 |

iOS 빌드는 맥에서만 된다 (Xcode 서명은 jun이 로그인). 컴파일된 iOS 플러그인(`ios/plugins/*`)은 git에 들어 있다. 플러그인 소스를 고쳤을 때만 맥에서 `tools/build_ios_plugins.sh`를 다시 돌린다.

## 3. 테스트

```
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd     # "449 checks, 0 failed"
godot --headless --path . -- --smoke                            # "SMOKE OK"
godot --headless --path . -- --smoke --lang=ko                  # 언어별 확인
```

- 창을 띄워 `-- --smoke --shots=<폴더>`로 실행하면 화면별 스크린샷이 저장된다.
- 작업 중(`wip`) 사건까지 보려면 `-- --wip`, 프롤로그만 보려면 `-- --prologue`.
- 아이폰 화면 흉내: `--resolution 603x1311 -- --safe-top=108 --safe-bottom=62`.
- 스모크는 함수를 직접 부르므로 실제 탭에서만 나는 버그는 못 잡는다. 큰 변경 뒤에는 직접 눌러 본다.

## 4. 브랜치

- `main`: 최신 전체 상태. 새 작업은 `main`에서 브랜치를 따서 PR로 합친다.
- `claude/console-ui`: 지금까지의 작업 브랜치. 2026-12-10에 `main`과 같은 상태로 맞췄다.
- 그 밖의 `claude/*` 브랜치는 이미 합쳐진 옛 작업이다. `claude/app-preview`는 앱 미리보기 영상만 있는 별도 브랜치.

## 5. 게임 구조 요약

- 사건 내용은 전부 `data/cases/<case>/case.json`. 형식은 [CASE_FORMAT.md](CASE_FORMAT.md). 단서 카드는 관찰만 쓰고, 해석은 `reconstruction`에 쓴다.
- 사건 목록, 막(act), 상품: `data/cases/index.json`.
- 문자열: `localization/strings.csv`. 문구를 바꾸면 폰트 서브셋을 다시 만든다 ([LOCALIZATION.md](LOCALIZATION.md)).
- 오토로드: `GameState`, `Settings`, `Store`(StoreKit), `Ads`(AdMob), `Hint`, `Bgm`, `Haptics`, `L10n`.
- 화면: title → cases → briefing → investigation ⇄ report → verdict → (재구성) → cases. 막 사이에 幕間, 마지막에 エンディング.

## 6. 영상 제작 방법 (새 사건이나 재촬영)

1. **키프레임**: ChatGPT로 카메라별 고정 CCTV 화면 1장. `assets/keyframes/<case>/<카메라>.jpg`, 4:2:0 JPEG (4:4:4는 Godot이 못 읽음).
2. **움직이는 클립 (Veo)**: Gemini Enterprise → 도구 → 동영상 만들기. 8초, 1280×720.
   - 프롬프트마다 키프레임을 **매번 다시 첨부**한다.
   - 시각(예: 11:40 PM)을 프롬프트에 쓰지 않는다. 화면에 글자가 생긴다. 끝에 "no text on screen"을 붙인다.
   - 한 채팅에 이미지를 11장쯤 붙이면 "size limit" 오류가 난다. 새 채팅을 연다.
   - 사건별 프롬프트: [prompts/](prompts/).
3. **변환**: `bash tools/process_clip.sh <받은 mp4> <case> <clip id>` → `assets/video/<case>/clip_<id>.ogv`. 카메라가 흔들리면 `tools/lockcam.py`.
4. **정지 클립**: case.json에 `"source": "keyframe"`와 `"effect"`를 주고 `python tools/make_static_clips.py <case>`.
5. case.json의 `anomalies` 구간을 실제 장면에 맞추고 테스트를 돌린다.

## 7. 남은 일

1. 시즌 1 Case 06~10 (데이터 + 영상), 幕間·엔딩 연출 다듬기.
2. 플레이 테스트에서 나온 개선 (보고서는 프로젝트 문서 참고).
3. 출시 준비: 스토어 스크린샷·앱 미리보기(앱 완성 후), `noads` IAP 심사 스크린샷, 1.0 버전과 IAP 함께 제출.
4. 출시 후: 공유 링크(`ShareCard.STORE_URL`)를 앱 페이지로 바꾸고, AdMob 앱을 스토어와 연결.
