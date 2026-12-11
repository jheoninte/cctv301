
## 7. BGM (Suno)

### 7.1 판단

기존 8곡(title, prologue, investigation, report, solved, interlude, investigation_night, briefing)은 v7에서 바뀐 것이 날짜와 문구뿐이라 **그대로 써도 된다. 수정 필요 없음.** 대신 v7에서 새로 생긴 장면 중 지금 곡으로는 감정이 맞지 않는 곳이 네 군데 있어 추가를 권한다.

| 파일명 | 우선순위 | 쓰는 곳 | 왜 필요한가 |
| --- | --- | --- | --- |
| `finale_epilogue` | 필수 | 사건 10 에필로그(301호의 아침, 102호의 이야기, 마지막 문장) | 시즌 전체의 감정이 모이는 장면. 지금은 solved(60초)가 반복된다 |
| `ending` | 필수 | 엔딩 화면(크레딧, 시즌 2 예고) | v7 §6의 엔딩 화면에 맞는 곡이 없다 |
| `confession` | 권장 | 사건 9 에필로그(관리인의 진술, 「あの人の夜を…」) | 진상이 밝혀지는 순간이 solved와 같은 곡이면 무게가 약하다 |
| `investigation_snow` | 권장 | 제3막(사건 9·10) 조사 화면 | 10건 중 마지막 2건만 "지켜보는 사람" 톤. investigation_night를 계속 써도 되지만 피날레 공기가 달라진다 |
| `interlude_act3` | 선택 | 「第二幕 完 → 第三幕」 막간 | 지금 interlude 하나를 두 번 쓴다. 3막 진입만 조금 더 무겁게 하고 싶을 때 |

세 곡(finale_epilogue, confession, ending)은 같은 짧은 멜로디(102호의 테마)를 공유하면 좋다. Suno v6에서 `finale_epilogue`를 먼저 만들고, 마음에 드는 결과를 오디오 참조(Cover / 업로드한 오디오로 생성)로 넣어 나머지 두 곡을 만들면 같은 모티프가 이어진다. 안 되면 각자 만들어도 괜찮다.

Suno 설정: Custom(Advanced), Instrumental 켜기, 최신 모델(v6), 곡마다 2개 생성해서 고르기, WAV로 받기. 받은 파일 이름을 아래 파일명으로 바꿔 주면 루프·페이드 처리해서 게임에 넣는다(코드 연결은 Codex 작업).

### 7.2 프롬프트

#### `finale_epilogue` (필수, 약 2분 30초, 1회 재생)

- Title: `CCTV 301 - The Last Bus`
- Style:
```
gentle cinematic finale, solo felt piano introducing a simple four-note lullaby motif, joined by warm strings and a soft music box, slow 68 bpm waltz feel in 3/4, late winter night turning into morning, tender and bittersweet, quiet hope, japanese tv drama ending, grows to a soft full string swell around two minutes then returns to solo piano, ends on a held major chord, instrumental, no vocals
```
- 메모: 장면 순서(아침의 대화 → 오후의 가족 회의 → 퇴직 → 마지막 정류장)에 맞춰 후반부가 커졌다가 피아노로 돌아오는 구조.

#### `ending` (필수, 약 3분, 1회 재생)

- Title: `CCTV 301 - Watching Over`
- Style:
```
end credits theme, warm piano and strings with light brushed percussion, 76 bpm, the same simple lullaby motif developed into a full melody, nostalgic and warm, city at night after snow, japanese mystery drama credits, steady and calm, final 20 seconds turn mysterious with low synth pad and a ticking clock for a next season teaser, instrumental, no vocals
```
- 메모: 마지막 20초가 시즌 2 예고용으로 어두워진다. 예고를 따로 쓰고 싶으면 그 부분만 잘라 쓴다.

#### `confession` (권장, 약 1분 20초, 1회 재생)

- Title: `CCTV 301 - Four Minutes`
- Style:
```
quiet confession scene, sparse solo piano with long silences, distant cello, soft room tone, 60 bpm, regret and kindness, an old man's secret, melancholic but warm, the lullaby motif played once slowly near the end, japanese drama, minimal, fades out, instrumental, no vocals
```

#### `investigation_snow` (권장, 2~3분, 루프)

- Title: `CCTV 301 - Snow Night Footage`
- Style:
```
minimal investigative ambient for a snowy night, slow 72 bpm, soft high piano notes like falling snow, warm low string drone, faint tape hiss, gentle sub bass pulse, quiet tension with tenderness underneath, lonely bus stop at night, no melody hooks, sparse, seamless loop, background music for concentration, instrumental, no vocals
```

#### `interlude_act3` (선택, 약 40초, 1회 재생)

- Title: `CCTV 301 - Into the Third Act`
- Style:
```
cinematic interlude, low piano chords and a slow rising string pad, 64 bpm, a deeper mystery about to be revealed, solemn and quietly emotional, japanese mystery drama chapter card, short swell then soft fade, 40 seconds, instrumental, no vocals
```

#### 효과음

Suno가 아니라 직접 합성(기존 방식). v7에서 새로 필요한 것: 「録画なし」 화면 진입음(짧은 저음 노이즈 + 정적), 「記録」 버튼 전환음(테이프 되감기 느낌), 수첩 확대 연출음(종이 넘김 + 셔터). 목록만 남겨 둔다.
