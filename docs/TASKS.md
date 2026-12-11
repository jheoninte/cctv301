# 작업 목록

상태: `할 일` / `진행 중 (이름)` / `완료`. 하나를 맡으면 상태를 바꾸고, 끝나면 테스트 통과 후 `완료`로 바꾼다. 규칙은 [AGENTS.md](../AGENTS.md).

## 0일차 (뼈대) — 완료

- [x] T00 Godot 4.4 프로젝트, 세로 720×1280, 화면 5개, case.json 로더·검증, 판정, ClipPlayer(.ogv/플레이스홀더), 증거 보드, 힌트 ★, ffmpeg 스크립트, 단위·스모크 테스트 — Claude

## 1일차

- [x] T01 일본어 폰트 번들 — 완료 (Claude). Noto Sans JP 서브셋(`tools/subset_font.py`) + 타임스탬프용 JetBrains Mono
  Noto Sans JP(OFL)를 `assets/fonts/`에 넣고 `UiKit.make_theme()`에서 기본 폰트로 지정. 지금은 OS 폰트 폴백에 의존해 기기마다 글꼴이 다르다. 숫자/영문 고정폭 폰트(예: JetBrains Mono, OFL)를 타임스탬프 오버레이에 쓰면 CCTV 느낌이 산다. 라이선스 파일도 같이 넣는다.
- [x] T02 Android 내보내기 — 완료. 절차는 [ANDROID.md](ANDROID.md). 2026-12-09 jun 실기기에서 설치·영상 재생·일본어 표시 확인
  `export_presets.cfg`는 기기별 경로가 들어가서 git 제외 중. 대신 설정 절차를 `docs/ANDROID.md`에 정리하고, 실기기에서 .ogv 재생과 시크(seek)가 되는지 확인.
- [x] T03 마크 피드백 — 완료 (Claude). 플래시 테두리 + 토스트 색. 효과음은 T08
  "異常をマーク"를 누르면 영상 위에 짧은 플래시/테두리 + 효과음. 발견 시와 실패 시 다르게. `investigation_screen.gd`의 `_on_mark()`.
- [x] T04 Case 1 실영상 18컷 연결 완료 (Claude). 키프레임 3장(ChatGPT), Veo 11컷(Gemini 앱 02·05, Gemini Enterprise 나머지 9컷, 8초), 키프레임 효과 7컷
  jun이 Veo 05번을 만들면 `tools/cctv_filter.py`로 변환, 재생 확인, `anomalies` 구간 조정.

## 2일차

- [x] T05 이상 구간 조정 — 완료 (Claude). 실영상에 맞춰 구간 조정
  실영상 18개가 들어오면 각 클립 `anomalies[].start/end`를 실제 장면에 맞게 좁힌다 (지금은 전 구간 0~8초).
- [x] T06 증거 카드 상세 — 완료 (Claude). 카드를 누르면 상세 패널, "この映像を見る"로 발견 시점으로 이동
  증거 보드 카드를 누르면 지금은 해당 클립으로 이동만 한다. 길게 누르기 또는 상세 패널로 단서 텍스트 + "この映像へ" 버튼.
- [x] T07 타임라인 마커 — 완료 (Claude). 시크바 위 ◆ = 이 클립에서 단서를 찾은 시점
  시크바 위에 이 클립에서 이미 발견한 단서 위치(◆) 표시.
- [x] T08 효과음·앰비언스 — 완료 (Claude). 효과음 7종(`tools/make_sfx.py`로 합성), 타이틀에 사운드 온/오프. 영상 앰비언스는 Veo 오디오 그대로
  UI 클릭, 마크, 판정 효과음. 영상의 Vorbis 오디오는 VideoStreamPlayer가 같이 재생한다.

## 3일차

- [ ] T09 일본어 문구 검수 — 할 일 (jun)
  `case.json`, `ui_text.gd` 일본어를 원어민 감각으로 다듬기.
- [x] T10 영상 자막 끄기 — 완료 (Claude). 플레이스홀더 클립만 자막 표시
  실영상이 다 들어오면 `GameState.debug_captions = false`.
- [ ] T11 테스트 빌드 배포와 플레이 테스트 — 할 일 (jun)

## 출시 준비 (iOS 먼저)

- [x] R01 첫 실행 튜토리얼 3장 (설정에 저장) — Claude
- [x] R02 앱 아이콘 1024(알파 없음)·부트 스플래시 (`tools/make_icon.py`) — Claude
- [ ] R03 iOS 빌드 (jun 맥북, Xcode 로그인은 jun) → TestFlight — 진행 중 (Claude). 내보내기·Archive 완료, 절차는 [IOS.md](IOS.md)
- [ ] R04 App Store 일본어 메타데이터·스크린샷(6.9")·개인정보처리방침·연령 등급
- [x] R05 회사 계정(Gemini Enterprise)으로 만든 영상의 상업적 이용 가능 여부 확인 — jun 확인 완료 (2026-12-09)
- [x] R06 케이스 선택 화면, 케이스 팩 잠금, `Store` 오토로드(StoreKit `InAppStore`) — Claude
- [x] R07 Case 2~4 영상 36개와 case.json — Claude (프롬프트는 [prompts/](prompts/))
- [x] R08 리워드 광고 힌트 (AdMob iOS 플러그인, ATT) — Claude (`scripts/core/hint.gd`, `scripts/autoload/ads.gd`)
- [ ] R09 iOS 실기기에서 케이스 팩 구매·복원 확인 (StoreKit 샌드박스) — R03과 함께
- [x] R11 첫 실행 프롤로그(스킵 가능, Case 1 브리핑으로 연결), 타이틀 CCTV 모니터 루프, 효과음 4종 추가, `Bgm` 오토로드 — Claude
- [ ] R12 BGM 5곡 (Suno Pro, jun 생성 → `assets/audio/bgm/<name>.ogg`) — 프롬프트: [prompts/bgm.md](prompts/bgm.md)
- [x] R13 체험형 튜토리얼 (첫 단서에서 멈춤 → 마크 → 카메라 → 시간 → 보고서) — Claude
- [x] R14 영어 첫 플레이 개선 (문구·증거 사진·영상 탐색) — 완료 (Codex)
- [x] R15 번체 플레이 개선 (증거 피드백·사진 확인·시청 표시) — 완료 (Codex)
- [x] R16 보고서 복귀 위치와 3번 사건 관찰 안내 — 완료 (Codex)
- [x] R17 결과 화면 버튼 잘림과 증거 상세 닫기 위치 수정 — 완료 (Codex)
- [x] R18 동영상 광고 시청 후 힌트 공개 — 완료 (Codex)
- [x] R19 유료 상품의 자동 광고 제거 및 광고 없는 힌트 복원 — 완료 (Codex)
- [x] R20 옵션 정리, 초기화 확인창, 타이틀 프롤로그 복귀 — 완료 (Codex)
- [x] R21 보고서 판정 공개 시점에 효과음 동기화 — 완료 (Codex)
- [x] R22 스포일러 없는 판정 피드백과 보고서·영상 복귀 — 완료 (Codex)
- [ ] R10 IAP 심사용 스크린샷, Case 2~4 일본어 문구 검수 — 할 일

## 아이디어 (MVP 이후)

- 저장/이어하기 (케이스 도중 상태)
- Theora 시크가 거칠면 클립을 짧게 자르거나 프레임 썸네일 스크러빙
