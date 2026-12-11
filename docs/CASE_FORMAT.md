# 케이스 데이터 형식 (case.json)

케이스 하나 = `data/cases/<case_id>/case.json` 하나 + `assets/video/<case_id>/clip_<id>.ogv` 여러 개.
로드할 때 `CaseData.validate()`가 형식을 검사하고, 단위 테스트가 case01을 검사한다. 예시는 `data/cases/case01/case.json`.

| 키 | 내용 |
|---|---|
| `id` | 케이스 id. 영상·키프레임 폴더 이름과 같아야 한다 (`case01`) |
| `title`, `subtitle` | 화면에 나오는 제목 |
| `date` | 사건 당일 날짜 `YYYY/MM/DD`. 12시 이전 시간대는 다음 날로 표시된다. `"翌HH:MM"` 시간대는 언제나 다음 날 |
| `briefing` | 브리핑 문장 배열 |
| `cameras[]` | `id`(C1…), `label`(화면 왼쪽 위 `CAM-01`), `name`(`1F エントランス`) |
| `slots[]` | 시간대 문자열 `"HH:MM"`. 순서가 버튼 순서 |
| `clips[]` | 카메라 × 시간대마다 하나. `id`, `camera`, `slot`(slots 인덱스), `duration`(초), `desc`(장면 설명, 플레이스홀더와 개발용 자막), `anomalies[]` |
| `clips[].anomalies[]` | `clue`(단서 id), `start`/`end`(초). 이 구간에서 "異常をマーク"를 누르면 단서 발견. 실제 영상이 들어오면 구간을 영상에 맞게 좁힌다 |
| `clues[]` | `id`, `title`, `text`(증거 보드 카드), `clip`(카드를 누르면 갈 클립), `red_herring`(선택, 함정 단서) |
| `report.questions[]` | 보고서 질문. `id`, `prompt`, `options[]`(`id`, `label`) |
| `solution.answers` | 질문 id → 정답 옵션 id |
| `solution.evidence` | 질문 id → 근거로 인정되는 단서 id 목록 |
| `solution.wrong_if` | 질문 id → 이 답이면 바로 오답 |
| `verdicts` | `correct`, `partial`, `partial_evidence`, `wrong` 각각 `title`, `text` |
| `hints` | 판정 결과 → 힌트로 ★ 표시할 클립 id 목록 |
| `daytime` | (선택) `true`면 낮 사건. 12시 이전 시간대도 사건 당일로 표시 |
| `cameras[].clock_offset` | (선택) 그 카메라의 화면 시계가 실제보다 몇 초 어긋났는지. `-420` = 7분 늦음 (사건 5) |
| `clips[].start` | (선택) 클립 첫 프레임의 실제 시각 `"HH:MM:SS"`. 없으면 시간대 시각 |
| `clips[].time_jump` | (선택) `{"at": 초, "to": "HH:MM:SS"}`. 그 순간 화면 시계가 건너뛰고 0.35초 검은 화면이 들어간다 (카메라가 꺼졌다 켜진 것) |

## 판정 순서 (`scripts/core/verdict.gd`)

1. `wrong_if`에 걸리거나 모든 결론이 틀리면 `wrong`
2. 맞는 결론과 틀린 결론이 섞여 있으면 `partial`
3. 결론이 모두 맞고 필요한 근거가 부족하거나 선택한 사진이 `solution.evidence`에 없으면 `partial_evidence`
4. 나머지는 `correct`

결과 화면은 실제로 맞춘 결론의 유무와 증거 부족 여부에 따라 다시 살펴볼 방향을 안내한다. 영상 힌트를 요청하면 관련 카메라와 시간대가 표시된다.

## 개발 중인 사건

`index.json`에서 `"wip": true`인 사건은 case.json이 있어도 출시 빌드에서 「準備中」으로 잠긴다. 영상이 다 들어오면 `wip`과 `teaser`를 지운다. 개발 중에는 `-- --wip`로 실행하면 플레이할 수 있다.

## 파일 이름

- 영상: `assets/video/<case_id>/clip_<clip id>.ogv` (없으면 `_placeholder/` → 그것도 없으면 코드 플레이스홀더)
- 키프레임: `assets/keyframes/<case_id>/<camera id>.png|jpg|webp` (영상이 없을 때 배경으로 표시)
