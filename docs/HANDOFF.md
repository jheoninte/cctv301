# 인수인계: 다른 컴퓨터에서 이어서 개발하기

2026-12-09 기준 현재 상태와, 새 컴퓨터에서 바로 이어서 작업하는 방법. 사람(jun)과 코딩 에이전트(Claude, Codex) 모두 이 문서부터 읽는다.

## 1. 현재 상태 한눈에

| 항목 | 상태 |
|---|---|
| 엔진 | Godot **4.7.2** (4.4는 Theora 시크 불가라 쓰지 않음) |
| Case 1 「301号室の宅配便」 | 완료, 무료. 영상 18개 |
| Case 2 「消えた自転車」 | 완료. 영상 12개 (Veo 5 + 정지 7) |
| Case 3 「ゴミ置き場の煙」 | 완료. 영상 12개 (Veo 4 + 정지 8) |
| Case 4 「301号室、再び」 | 완료. 영상 12개 (Veo 5 + 정지 7) |
| 케이스 선택 화면, 팩 잠금, 구매/복원 | 완료 (`Store` 오토로드). iOS 실기기 결제는 아직 미검증 |
| 앱 아이콘, 스플래시, 튜토리얼, 효과음 | 완료 |
| Android 테스트 빌드 | 완료 ([ANDROID.md](ANDROID.md)) |
| 리워드 광고 힌트 | 완료 (AdMob 5.1.0, ATT). 실기기 확인은 TestFlight에서 |
| iOS 빌드, TestFlight, 심사 제출 | 내보내기·Archive 완료 ([IOS.md](IOS.md)). 업로드·심사 제출 남음 |

테스트: 단위 104개 통과, 스모크 `SMOKE OK`.

## 2. 새 컴퓨터 준비

1. 저장소 받기
   ```
   git clone https://github.com/jheoninte/cctv301.git
   cd cctv301
   ```
   `main`에 아직 합쳐지지 않은 작업이 있으면 해당 브랜치로 바꾼다 (4절 참고).
2. Godot 4.7.2 standard 버전 설치 (https://godotengine.org/download/archive/4.7.2-stable/). .NET 버전은 필요 없다.
3. 영상 작업을 할 때만: ffmpeg(libtheora, libvorbis 포함)와 Python 3.
   - Windows: `winget install Gyan.FFmpeg`
   - macOS: `brew install ffmpeg python`
4. Godot에서 `project.godot`를 열고 한 번 임포트되면 F5로 실행.

## 3. 테스트

```
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd     # "104 checks, 0 failed"
godot --headless --path . -- --smoke                            # "SMOKE OK"
```

창을 띄워 `-- --smoke --shots=<폴더>`로 실행하면 화면별 스크린샷이 저장된다.

## 4. 브랜치와 PR

- `main`: Case 1 + Godot 4.7.2 + Android 빌드 + 시크 스크럽까지.
- `claude/release-polish` (PR #6): 단서 상세, 시크 마커, 효과음, 튜토리얼, 아이콘.
- `claude/case-pack` (PR #7): PR #6 전체 + 케이스 선택/결제 + Case 2~4 + 이 문서. **이 브랜치가 최신 전체 상태.**
- PR #7을 병합하면 PR #6 내용도 함께 들어간다. 병합 후에는 `main`만 받으면 된다.

## 5. 게임 구조 요약

- 케이스 내용은 전부 `data/cases/<case>/case.json`. 형식은 [CASE_FORMAT.md](CASE_FORMAT.md).
- 케이스 목록과 상품: `data/cases/index.json` (`product`가 빈 케이스는 무료).
- 결제: `scripts/autoload/store.gd`. iOS StoreKit 플러그인 싱글턴 `InAppStore`(godot-ios-plugins master를 4.7.2로 빌드, `ios/plugins/inappstore`)를 쓴다. 플러그인이 없는 환경(에디터, Android)에서는 디버그 빌드에 한해 "구매" 버튼이 바로 잠금 해제한다.
- 진행 저장: `scripts/autoload/settings.gd` (`user://`), 해결한 케이스는 `progress/solved`.
- 화면: title → cases → briefing → investigation ⇄ report → verdict → cases.

## 6. 영상 제작 방법 (새 케이스나 재촬영 시)

1. **키프레임**: ChatGPT로 카메라별 고정 CCTV 화면 1장을 만든다. `assets/keyframes/<case>/<카메라>.jpg`, 4:2:0 JPEG로 저장 (4:4:4는 Godot이 못 읽음). 다른 케이스의 카메라를 다시 쓰면 그 케이스 폴더에도 복사한다.
2. **움직이는 클립 (Veo)**: Gemini Enterprise → 도구 → 동영상 만들기. 8초, 1280×720.
   - 프롬프트마다 키프레임을 **매번 다시 첨부**한다.
   - 프롬프트는 "Animate the attached image exactly as it is: …"로 시작하고, 끝에 `Fixed security camera, the camera does not move. Keep the exact framing of the attached image. Do not add any text, timestamp or captions on screen.`를 붙인다.
   - 시각(예: 11:40 PM)을 프롬프트에 쓰지 않는다. 화면에 글자가 생긴다.
   - 한 채팅에 이미지를 11장쯤 붙이면 "size limit" 오류가 난다. 새 채팅을 연다.
   - 케이스별 프롬프트: [prompts/](prompts/) (Case 1은 기획 문서 링크 참고).
3. **변환**: `bash tools/process_clip.sh <받은 mp4> <case> <clip id>` → `assets/video/<case>/clip_<id>.ogv`. 프레임 띠로 장면을 확인한다.
   - 잘라 써야 하면 `python tools/cctv_filter.py <mp4> <ogv> --duration 3.9`처럼 길이를 준다 (Case 2 clip 03이 3.9초).
4. **정지 클립**: case.json에서 `"source": "keyframe"`, `"effect"`(steady, dark, dim_flicker, lights_sweep, day)를 준 뒤 `python tools/make_static_clips.py <case>`.
5. case.json의 `anomalies` 구간을 실제 장면에 맞추고 테스트를 돌린다.

원본 mp4(`assets/raw/`)는 용량 때문에 git에 넣지 않는다. 게임은 .ogv만 쓴다.

## 7. 스토어 설정 (공개 가능한 식별자만)

- 번들 ID `jp.interest.cctv301`, 앱 이름 「CCTV 301号室 防犯カメラ推理」, 기본 언어 일본어.
- 케이스 팩 비소모성 IAP `jp.interest.cctv301.casepack1`, ¥500, 「事件ファイル 第1弾」. 심사용 스크린샷이 아직 없고, 첫 앱 버전과 함께 제출해야 한다.
- AdMob 앱 ID `ca-app-pub-6762072012517736~2622888667`, 리워드 광고 단위 `ca-app-pub-6762072012517736/6178990299`. 출시 후 AdMob에서 스토어와 연결.
- 개발자 사이트는 기본 팀이 다르게 열릴 수 있으니 INTEREST LLC. 팀으로 바꾼 뒤 작업한다.

## 8. 남은 일 (우선순위 순)

1. PR #6, #7 검토 후 병합.
2. iOS 빌드 (맥북, Xcode 로그인은 jun): Godot iOS 내보내기 + StoreKit 플러그인 → 샌드박스 결제와 복원 확인 → TestFlight.
3. 리워드 광고 힌트: AdMob iOS 플러그인, ATT 동의, 개인정보 라벨.
4. App Store 메타데이터, 6.9" 스크린샷, 개인정보처리방침, 연령 등급, IAP 심사 스크린샷.
5. Case 2~4 일본어 문구 검수 (T09), 플레이 테스트 (T11).
