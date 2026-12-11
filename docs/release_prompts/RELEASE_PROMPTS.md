# 〈CCTV 301号室〉 정식 출시용 영상·이미지·BGM 프롬프트 (시즌 1 설정집 v7 기준)

작성 2026-12-11. 기준 문서: `season1/SEASON1_v7.md`(§3 건물·카메라, §4 인물, §7 사건별 설정, §7.1 문항별 증거, §11 인물 외형 가이드). 알파 영상은 전부 다시 만든다는 전제로, 사건 1~10의 모든 클립과 그에 필요한 이미지를 빠짐없이 적었다. 같은 내용이 `release_assets.xlsx` / `release_assets.csv`에 한 줄 한 항목으로 들어 있다(복사용).

## 0. 한눈에

| 종류 | 개수 | 만드는 곳 |
| --- | --- | --- |
| 인물 레퍼런스 시트 | 21장 (+ 변형 문구 9개) | 이미지 모델(Gemini 이미지 / Imagen 등) |
| 소품 레퍼런스 | 10장 | 이미지 모델 |
| 장소 플레이트(카메라별 기준 화면) | 24장 | 이미지 모델로 기존 키프레임 편집 |
| 클립별 첫 프레임 / 끝 프레임 | 32장 / 18장 | 이미지 모델(플레이트 + 인물 시트 편집) |
| 영상 클립 | 129칸 = Veo 72 + 편집 합성 1 + 정지 41 + 후반 효과 11 + 게임 화면 2 + 재사용 2 | Veo 3.1 / 편집 툴 |
| 단서 확대 정지 이미지 | 7장 (필수 2: 사건 8 수첩) | 이미지 모델 |
| BGM | 기존 8곡 유지 + 신규 5곡(필수 2, 권장 2, 선택 1) | Suno v6 |

클립 수: 사건 1은 18칸, 사건 2~9는 12칸씩, 사건 10은 14칸(기록 2칸은 사건 9 재사용) + 에필로그 선택 클립 1개.

## 1. 공통 규칙

### 1.1 제작 순서 (이 순서를 지키면 인물·장소가 흔들리지 않는다)

1. **인물 시트**(§2)와 **소품 시트**(§3)를 먼저 만든다. 마음에 드는 1장을 확정하고 다시 바꾸지 않는다.
2. **장소 플레이트**(§4): 기존 키프레임을 이미지 모델에 넣고 편집한다. 낮·눈 버전은 반드시 밤 플레이트를 편집해서 만든다. 완성하면 `tools/kfcheck.py`로 같은 카메라끼리 구도가 같은지 확인한다.
3. **첫/끝 프레임**: 사람이 처음부터 화면에 있는 클립은 "플레이트 + 인물 시트"를 이미지 모델에 넣어 첫 프레임을 만든다. 인물의 최종 위치가 중요한 클립(예: 303호로 들어가는 장면)은 끝 프레임도 만든다.
4. **Veo 3.1 "프레임으로 동영상 만들기"**(첫 프레임 + 선택적으로 끝 프레임). 첫 프레임이 없는 클립은 플레이트를 첫 프레임으로 넣는다. 매번 새로 첨부한다.
5. **QC**(§1.4) 통과분만 `caseNN_clipNN_vN.mp4`로 저장해 넘긴다. Ogg 변환과 CCTV 필터, case.json 연결은 Codex 쪽 작업.

왜 이렇게 하나: 지난 작업에서 Veo는 사람이 카메라 가까이 있는 복도 장면(C2·C8)과 엘리베이터(C5)에서 첨부 키프레임을 무시하고 구도를 바꾸는 일이 많았고, 빈 화면이나 멀리서 움직이는 장면은 잘 따랐다. 사람이 이미 들어간 첫 프레임을 이미지 모델로 먼저 만들고, 끝 프레임으로 도착 위치를 묶으면 Veo가 구도와 인물을 바꿀 여지가 줄어든다.

### 1.2 화면 규칙

- 16:9, 1280×720 이상. 화면에 **글자·타임스탬프를 넣지 않는다**(시계, 날짜, 「録画なし」, 점프는 게임이 그린다).
- 화면 안에 읽혀야 하는 글자(우편함 「102」, 문패 「301」·「203」 등, 층 표시 「3」, 완장 「管理人」, 수첩 「102」「2:15」)는 **플레이트나 첫 프레임에 이미지 모델로 넣는다.** Veo가 글자를 뭉개면 카메라가 고정이므로 플레이트의 그 부분을 영상 위에 그대로 얹으면 된다. 수첩만은 처음부터 후반 합성으로 한다(§5 사건 8).
- 문 순서(v7 §3.2): C2·C8은 가장 가까운 왼쪽 문이 301·401, 두 번째 문(배관과 계량기 바로 오른쪽의 좁은 문)이 302·402. C7은 가장 가까운 문이 203, 두 번째가 204. 엘리베이터는 복도 맨 끝, 비상계단은 카메라 뒤쪽.
- 계절: 1~3월 겨울 옷. 3/4 밤은 젖은 길에 묵은 눈 약간(내리지 않음), 3/14 밤만 가벼운 눈이 내림.

### 1.3 고정 카메라 문장 (모든 Veo 영상 프롬프트 끝에 이미 붙어 있음)

```
Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

### 1.4 QC (jun의 기준: 흔들림과 구도 둘 다 맞아야 하고, 애매하면 다시 만든다)

1. 첫 프레임이 첨부 이미지와 같은가: 96×54 회색조 MAD ≤ 0.15, 또는 `kfcheck.py clip keyframe`.
2. 카메라가 움직이지 않는가: `camshake.py`(사람·문 움직임은 오탐이 날 수 있음).
3. 키프레임 | 1.5초 | 4.5초 | 7.3초를 나란히 놓고 눈으로 확인.
4. 이 문서의 "반드시 보여야 할 것"이 **휴대폰 세로 화면 크기에서** 읽히는가(빨간 모자, 작업복, 열쇠 꾸러미, 문패, 상자 송장 유무, 빨간 테이프 등).
5. 같은 인물이 다른 클립과 같은 옷·색·체형인가(인물 시트와 나란히 비교).
6. 약간의 흔들림은 `lockcam.py` / `lockh.py`로 고칠 수 있지만, Veo가 배치를 바꿨으면 고치지 말고 다시 만든다.

### 1.5 설정집 대비 메모 (영상 쪽에서 정한 것, Codex·case.json 반영 때 참고)

- C1 레이아웃에 「管理人室 ←」 표지와 호출 버튼, 유리 덮개 게시판, 바깥 센서 조명을 추가했다(사건 9 10:00·02:41, 사건 10 02:53에 필요).
- C9 오른쪽 끝(건물 쪽 길가)에 通用口 골목 입구를 둔다(v7 §3.1).
- 사건 5의 배송 2인조 옷을 흰 상의로 바꿨다(스토커의 짙은 남색 작업복과 혼동 방지).
- 사건 8 3층(C2)의 응답/무응답은 v7에 방 번호가 없어 302(아버지가 응답, 스티커 없음) / 303(무응답, 스티커)으로 정했다. 301호는 건드리지 않는다.
- 사건 8에 새 단서 id를 제안했다: C1 11:00 `gas_notice`(미끼), C1 01:50 `night_watch`, C1 14:00 `tailgate`.
- 사건 9의 18초·12초 클립은 영상은 연속으로 만들고, 검은 화면과 시계 점프는 게임의 `time_jump`가 그린다(사건 5 클립 10과 같은 방식).
- 사건 10 에필로그 마지막 장면(C9, 세 사람이 마지막 버스를 배웅)은 선택 클립 `V10-E1`로 넣었다. 지금 에필로그는 텍스트만이라 쓰려면 코드 작업이 필요하다.


## 2. 인물 레퍼런스 시트 (이미지 모델)

한 인물당 시트 1장. 이 시트를 이후 모든 첫/끝 프레임 편집에 함께 첨부한다. 아래 영어 고정 문구는 영상 프롬프트에도 그대로 들어가 있다.

### CH01 102호 할머니 · 등장 사건 6,7,9,10
- 꼭 지킬 것: 빨간 니트 모자 + 베이지 코트 + 지팡이(오른손) + 작은 체구. 모든 장면에서 같은 빨강(채도 높은 진홍). 3/14 밤에는 301호가 둘러 준 짙은 남색 목도리가 추가됨.
- 변형: V1 기본(낮·밤) / V2 사건10 02:51 이후: 빨간 모자 아래로 짙은 남색 목도리, 어깨에 눈
```
Character reference sheet for a realistic Japanese TV mystery drama. a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH02 관리인 · 등장 사건 4,6,7,9
- 꼭 지킬 것: 회색 작업복 상하 + 오른쪽 허리의 큰 열쇠 꾸러미 + 마른 장신. 낮에는 왼팔에 흰 완장(검은 글씨 「管理人」). 밤(사건 9 02:13·02:16·02:41)에는 완장 없음. 점검업자(하늘색+캡)와 색·실루엣이 겹치지 않게 모자를 쓰지 않는다.
- 변형: V1 낮: + a white armband on his left upper arm with the black kanji 管理人 / V2 밤: 완장 없음
```
Character reference sheet for a realistic Japanese TV mystery drama. a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH03 301호 주민(여성) · 등장 사건 1,10
- 꼭 지킬 것: 사건 1: 올리브 카키 후드 파카 + 흰 운동화 + 작은 검은 크로스백(22:10과 03:10에 같은 것). 마른 체형 160cm(배달원 차림 남자 180cm·어깨 넓음과 확실히 구별). 사건 10: 옷은 다르지만 흰 운동화와 검은 크로스백 유지.
- 변형: V1 사건1 22:10: 후드 내림, 얼굴 보임 / V2 사건1 02:30·03:10: 후드 씀 + 큰 검은 더플백 어깨에 / V3 사건10: light gray wool coat, a long dark navy knitted scarf, black trousers, the same white sneakers and small black crossbody bag
```
Character reference sheet for a realistic Japanese TV mystery drama. a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH04 배달원 차림의 남자(스토커) · 등장 사건 1,4
- 꼭 지킬 것: 로고 없는 짙은 남색 작업복 + 회색 후드 + 검은 마스크 + 장갑. 180cm 어깨 넓음. 사건 1(23:40, 04:00)과 사건 4 전 장면에서 같은 옷. 진짜 배달원(초록 제복, 얼굴 드러냄)과 대비.
- 변형: 사건1 23:40: 송장 없는 상자를 안음 / 사건4: 빈손, 작은 검은 수첩
```
Character reference sheet for a realistic Japanese TV mystery drama. a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH05 402호 남성 · 등장 사건 2
- 꼭 지킬 것: 밝은 회색 후드집업. 사건 2의 C4·C5·C1에서 같은 회색. 검은 후드 미끼 청년과 색으로 구별.
- 변형: 19:30: 흰 자전거 헬멧을 손에 / 23:50: 후드를 깊게 씀
```
Character reference sheet for a realistic Japanese TV mystery drama. a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH06 자전거를 끌고 가는 여성 · 등장 사건 2
- 꼭 지킬 것: 유리문 밖을 지나가는 원경 인물. 얼굴 식별 불필요.
```
Character reference sheet for a realistic Japanese TV mystery drama. a young Japanese woman in her 20s wearing a black puffer jacket and a beige knit hat. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH07 203호 여성 · 등장 사건 3,5,8
- 꼭 지킬 것: 긴 베이지 카디건. 사건 3·5·8에서 같은 카디건(사건 8에서는 문을 열고 2인조와 이야기).
```
Character reference sheet for a realistic Japanese TV mystery drama. a Japanese woman in her 40s with shoulder-length brown hair tied back loosely, wearing a long beige knitted cardigan over a white blouse and gray slacks. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH08 204호 남성 · 등장 사건 5
- 꼭 지킬 것: 무릎까지 오는 짙은 회색 롱코트 + 검은 백팩. C1과 C7에서 같은 사람으로 바로 읽혀야 함(사건 5 ①②의 핵심).
```
Character reference sheet for a realistic Japanese TV mystery drama. a Japanese man in his 30s with short black hair, wearing a long dark charcoal-gray wool coat down to his knees and a black backpack. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH09 205호 남성(흡연자) · 등장 사건 3,5,10(에필로그)
- 꼭 지킬 것: 남색 점퍼 + 휴대용 은색 재떨이.
```
Character reference sheet for a realistic Japanese TV mystery drama. a Japanese man in his 40s with light stubble, wearing a navy blue zip-up blouson jacket and gray trousers, holding a small silver pocket ashtray. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH10 302호 아버지 · 등장 사건 1,8
- 꼭 지킬 것: 사건 1 03:10: 잠옷 + 갈색 카디건 + 슬리퍼(흰 운동화가 아님이 보여야 함). 사건 8: 같은 갈색 카디건에 베이지 바지.
- 변형: 사건8: brown knitted cardigan over a white shirt and beige trousers
```
Character reference sheet for a realistic Japanese TV mystery drama. a Japanese man in his 60s with thinning gray hair and glasses, wearing gray striped pajamas under a brown knitted cardigan and plastic slippers. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH11 302호 아들 · 등장 사건 5
- 꼭 지킬 것: 회색 티셔츠 + 검은 트레이닝 바지 + 목의 흰 수건. 01:09에는 땀에 젖은 모습.
- 변형: 19:00: 회색 티셔츠, 수건 없음
```
Character reference sheet for a realistic Japanese TV mystery drama. an athletic Japanese man in his early 20s with short black hair, wearing a gray T-shirt, black track pants, and a white towel around his neck. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH12 303호 여성 · 등장 사건 6
- 꼭 지킬 것: 겨자색 롱코트(다른 인물과 겹치지 않는 노랑). C1·C5·C2에서 같은 코트.
```
Character reference sheet for a realistic Japanese TV mystery drama. a Japanese woman in her late 20s with long dark hair, wearing a mustard-yellow long coat and carrying a black tote bag, holding a smartphone. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH13 401호 아들 · 등장 사건 7
- 꼭 지킬 것: 초등학생 남자아이, 남색 맨투맨.
```
Character reference sheet for a realistic Japanese TV mystery drama. a Japanese boy about 8 years old with short black hair, wearing a navy sweatshirt and jeans. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH14 고양이 모모 · 등장 사건 7
- 꼭 지킬 것: 삼색(흰·주황·검정)이 또렷해야 함. 미끼 검은 고양이와 구별.
```
Character reference sheet for a realistic Japanese TV mystery drama. a small calico cat with clear white, orange and black patches. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH15 가짜 점검업자 A(수첩 담당) · 등장 사건 8
- 꼭 지킬 것: 하늘색 작업복+캡, 검은 굵은 사각 안경, 노란 수첩. 사복일 때도 같은 안경·체형·노란 수첩.
- 변형: 사복(2/27): black down jacket, dark jeans, the same black thick square-rimmed glasses, no cap, the same small bright yellow notebook
```
Character reference sheet for a realistic Japanese TV mystery drama. a Japanese man in his 40s with short side-parted hair and black thick square-rimmed glasses, wearing a light sky-blue work jumpsuit and a matching light sky-blue cap, holding a small bright yellow notebook. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH16 가짜 점검업자 B · 등장 사건 8
- 꼭 지킬 것: A보다 작고 통통함. 클립보드와 은색 원형 스티커.
```
Character reference sheet for a realistic Japanese TV mystery drama. a shorter, heavier Japanese man in his 30s wearing the same light sky-blue work jumpsuit and light sky-blue cap, carrying a clipboard and a sheet of small round silver stickers. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH17 진짜 배달원(초록 제복) · 등장 사건 4,6
- 꼭 지킬 것: 얼굴을 가리지 않음, 송장 붙은 상자. 스토커와 대비.
```
Character reference sheet for a realistic Japanese TV mystery drama. a real delivery driver with his face uncovered, wearing a green delivery uniform polo and green cap with no readable text, carrying a box with a white shipping label. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH18 배달원(파란 제복) · 등장 사건 6
- 꼭 지킬 것: 
```
Character reference sheet for a realistic Japanese TV mystery drama. a delivery driver in a bright blue uniform jacket and blue cap with no readable text. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH19 배달원(회색 제복) · 등장 사건 6
- 꼭 지킬 것: 
```
Character reference sheet for a realistic Japanese TV mystery drama. a delivery driver in a gray uniform jacket and gray cap with no readable text. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH20 가구 배송 2인조 · 등장 사건 5
- 꼭 지킬 것: 사건 4의 스토커(남색)와 헷갈리지 않게 흰 상의.
```
Character reference sheet for a realistic Japanese TV mystery drama. two furniture delivery workers in matching white polo shirts, black work trousers and black caps, wearing work gloves. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH21 이삿짐센터 직원 · 등장 사건 7
- 꼭 지킬 것: 
```
Character reference sheet for a realistic Japanese TV mystery drama. moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Full-body turnaround on a plain light-gray studio background: front view, left side view, back view and three-quarter view, plus one extra panel showing the same person seen from a high ceiling-mounted security camera angle, full body, at a distance of about 4 meters. Photorealistic, natural soft lighting, neutral expression, winter clothing exactly as described, consistent colors in every panel. No text, no labels, no watermark.
```

### CH22 미끼·엑스트라
- 사건1 취객(구겨진 정장), 사건2 검은 후드 청년, 사건3 스웨트 남성, 사건8 오토록 앞 주민, 사건10 벤치 취객, 택시
- 각 클립 프롬프트 안에 외형을 직접 적었다(시트 불필요).


### 변형 문구 (해당 클립 프롬프트에 이미 반영됨)

- `KANRI:day`: a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人
- `KANRI:night`: a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, no armband
- `R301:hood`: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag, with the parka hood pulled up and a large black duffel bag on one shoulder
- `R301:c10`: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat, a long dark navy knitted scarf, black trousers, clean white sneakers and a small black leather crossbody bag
- `R301:c10after`: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag
- `OLD102:scarf`: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand, with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders
- `INSP_A:plain`: man A in plain clothes: a Japanese man in his 40s with short side-parted hair and the same black thick square-rimmed glasses, wearing a black down jacket and dark jeans, no cap, holding the same small bright yellow notebook
- `R302F:day`: a Japanese man in his 60s with thinning gray hair and glasses, wearing a brown knitted cardigan over a white shirt and beige trousers
- `R302S:plain`: an athletic Japanese man in his early 20s with short black hair, wearing a gray T-shirt and black track pants

## 3. 소품 레퍼런스 (이미지 모델)

### PR01 송장 없는 상자(사건 1)
- 꼭 지킬 것: 송장이 없다는 것이 C2 화면에서 읽혀야 함(정면에 흰 라벨 없음).
```
Product reference photo: a plain brown corrugated cardboard box about 40 cm wide, sealed with clear packing tape, with NO shipping label, no printing and no text anywhere. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR02 흰 전동자전거 + 파란 체인 자물쇠(사건 2)
- 꼭 지킬 것: 흰 차체와 파란 체인이 야간 C4에서 구별돼야 함. 체인은 자르지 않고 열쇠로 풂.
```
Product reference photo: a brand-new glossy white electric city bicycle with a front basket, and a thick bright blue chain lock. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR03 부푼 모바일 배터리 + 표시가 되는 쓰레기 봉투(사건 3)
- 꼭 지킬 것: 21:00 봉투와 03:40 연기 나는 봉투가 같은 봉투(분홍 비닐이 비침, 큰 매듭)로 읽혀야 함(v7 §7 사건 3).
```
Product reference photo: a swollen, puffed-up black mobile power bank, and a semi-transparent white garbage bag tied with a large double-ear knot, with a bright pink plastic shopping bag clearly visible inside it. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR04 러닝머신 상자(사건 5)
- 꼭 지킬 것: 달리는 사람 그림이 C1·C2에서 보여야 함. 접힌 상태(01:05)도 같은 그림.
```
Product reference photo: a very large flat cardboard box with a simple black line-drawing pictogram of a person running on a treadmill printed on its side, no text. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR05 2L 생수 6병 상자(사건 6)
- 꼭 지킬 것: 10:30(305호 앞)과 16:00(303호 앞)이 완전히 같은 제품으로 보여야 함(착각 트릭의 핵심).
```
Product reference photo: a cardboard case of six 2-liter water bottles, white with a simple blue water-drop and wave graphic, no brand name and no text. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR06 빨간 테이프 이삿짐 상자(사건 7)
- 꼭 지킬 것: C8 봉함 → C5 흔들림 → C1 트럭까지 빨간 테이프로 같은 상자임을 이음.
```
Product reference photo: a plain brown moving box sealed with one strip of bright red packing tape across the top and down both sides. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR07 노란 수첩(사건 8)
- 꼭 지킬 것: 표지 노랑. 2/26과 2/27에 같은 페이지 같은 위치.
```
Product reference photo: a small bright yellow A6 notebook with a black elastic band. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR08 은색 원형 스티커(사건 8)
- 꼭 지킬 것: 응답 없던 집 문패 옆에만.
```
Product reference photo: a small round plain silver sticker about 2 cm wide, stuck on the wall right next to a door's room-number plate. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR09 「管理人」 완장 + 열쇠 꾸러미
- 꼭 지킬 것: 사건 9 10:00에서 완장 글자가 휴대폰 화면에서 읽혀야 함.
```
Product reference photo: a white cloth armband with the black kanji 管理人, and a large ring of about twenty old keys. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```

### PR10 빨간 니트 모자 + 짙은 남색 목도리(사건 10)
- 꼭 지킬 것: 빨강과 남색의 대비가 눈 오는 밤 C9·C5에서 보여야 함.
```
Product reference photo: a bright red knit beanie and a long dark navy knitted scarf. Shown from the front, side and top on a plain light-gray background, photorealistic, soft even lighting, true colors. No brand names, no text, no watermark.
```


## 4. 장소 플레이트 (카메라별 고정 구도 키프레임)

플레이트는 "사람 없는 기준 화면"이다. 같은 카메라의 모든 클립이 이 화면과 같은 구도여야 한다. 기존 키프레임(repo `assets/keyframes/...`)을 이미지 모델에 넣고 편집해서 만든다. 낮·눈 변형은 반드시 밤 플레이트를 편집해서 만들고, 완성 후 `kfcheck.py`로 원본과 구도를 비교한다.

### P-C1-N · C1 1층 엔트런스 · 밤
- 원본: `assets/keyframes/case01/C1.jpg` · 쓰는 곳: 사건 1,2,3,4(밤),5,8(01:50),9(2/22 기록)
- 꼭 보여야 할 것: 「102」 우편함 라벨(사건 9), 「管理人室 ←」 표지와 호출 버튼(사건 9·10), 유리 덮개 게시판(사건 9), 바깥 키 패널(사건 4·5·10), 바깥 센서 조명(사건 9 미끼), 화단(사건 7 미끼), 오른쪽 엘리베이터
```
Edit this security camera image of a Japanese apartment building lobby at night. Keep the exact framing, camera angle, fisheye lens distortion and lighting. Make sure the following are clearly visible and stay in place: on the left wall a bank of metal mailboxes, where the compartment closest to the camera at eye height has a white label with the black number 102 that can be read; just left of the mailboxes at the image edge a small wall sign reading 管理人室 with an arrow pointing left and a small intercom call button under it; a glass-fronted locked notice board with a few paper notices pinned inside, mounted on the wall above the mailboxes; gray delivery lockers; the glass double auto-lock entrance doors in the center, with the stainless key-and-intercom panel visible through the glass just outside the doors on the right; a small motion-sensor light under the entrance canopy outside (currently off); a low flower bed outside to the left of the doors and the dark street beyond; the stainless elevator door on the right edge. Nobody in the scene. No timestamp, no other text.
```

### P-C1-D · C1 1층 엔트런스 · 낮
- 원본: `P-C1-N` · 쓰는 곳: 사건 4(翌10:00),6,7,8(낮),9(10:00)
- 꼭 보여야 할 것: P-C1-N과 겹쳐 놓았을 때 구도 차이가 없어야 함(kfcheck.py).
```
Edit image 1. Change only the time of day to a clear winter late morning: daylight through the glass doors, the street outside bright, the lobby ceiling light still on, the outside sensor light off. Keep the exact framing, lens distortion and every object (mailboxes with the 102 label, 管理人室 sign, notice board, lockers, doors, key panel, flower bed, elevator) in exactly the same place. Nobody in the scene. No timestamp.
```

### P-C1-N0304 · C1 1층 엔트런스 · 3/4 밤(묵은 눈)
- 원본: `P-C1-N` · 쓰는 곳: 사건 9(3/4 02:13·02:41)
- 꼭 보여야 할 것: 눈이 내리지 않음(3/14의 눈 오는 밤과 구별).
```
Edit image 1. Keep everything identical. Outside only: the street is wet, a few lumps of old snow remain on the edge of the entrance canopy and along the base of the flower bed. No falling snow. Nobody in the scene. No timestamp.
```

### P-C1-SNOW · C1 1층 엔트런스 · 3/14 눈 오는 밤
- 원본: `P-C1-N` · 쓰는 곳: 사건 10
- 꼭 보여야 할 것: 가벼운 늦은 눈. 실내는 그대로.
```
Edit image 1. Keep everything identical. Outside only: light snow is falling, a thin layer of fresh snow covers the ground and the flower bed outside the glass doors. Nobody in the scene. No timestamp.
```

### P-C2-N · C2 3층 외부 복도 · 밤
- 원본: `assets/keyframes/case01/C2.jpg` · 쓰는 곳: 사건 1,4,5,8(01:50)
- 꼭 보여야 할 것: 문패 301(가장 가까운 왼쪽 문, 크게), 302 위치 표식(배관과 계량기 오른쪽의 좁은 문), 소화기·감지기(사건 8), 끝의 엘리베이터
```
Edit this security camera image of a Japanese apartment open-air corridor at night. Keep the exact framing, angle and lens distortion. Doors are on the left, the open railing on the right, the elevator at the far end. Add a small room-number plate next to every door: the large nearest door on the left reads 301 (clearly readable), then 302 (the narrower door just right of the vertical pipes and the gas meter box), 303, 304 and 305 near the elevator. Add a red fire extinguisher box on the wall between 302 and 303 and a round white smoke detector on the ceiling. Nobody in the scene. No timestamp, no other text.
```

### P-C2-D · C2 3층 외부 복도 · 낮
- 원본: `assets/keyframes/season1/C2_day.jpg` · 쓰는 곳: 사건 6,8(낮)
- 꼭 보여야 할 것: memory: 밤→낮 변환은 Veo에서 실패. 낮 플레이트는 이미지 편집으로 만들고 P-C2-N과 겹쳐 확인.
```
Edit image 1 so that it matches P-C2-N exactly in framing, door plates (301 to 305), pipes, meter box, fire extinguisher box and smoke detector, but in clear winter daylight. Nobody in the scene. No timestamp.
```

### P-C2-SNOW · C2 3층 외부 복도 · 3/14 눈 오는 밤
- 원본: `P-C2-N` · 쓰는 곳: 사건 10
```
Edit image 1. Keep everything identical. Beyond the open railing on the right, light snow is falling against the dark sky, and a thin dusting of snow lies on the top of the railing. Nobody in the scene. No timestamp.
```

### P-C3-N · C3 비상계단 3F-2F · 밤
- 원본: `assets/keyframes/case01/C3.jpg` · 쓰는 곳: 사건 1,4
- 꼭 보여야 할 것: 살짝 열린 방화문(사건 1 03:10 미끼), 전구(깜빡임 미끼)
```
Edit this security camera image of an emergency staircase landing at night. Keep the exact framing. Make sure there is a heavy gray steel fire door on the right standing slightly open, a green emergency exit sign above it, a bare ceiling bulb, the stairs going down on the left. Nobody in the scene. No timestamp.
```

### P-C3-D · C3 비상계단 · 낮
- 원본: `P-C3-N` · 쓰는 곳: 사건 4(翌10:00)
```
Edit image 1. Same framing and objects, daytime: daylight through the small window, bulb off. Nobody in the scene. No timestamp.
```

### P-C4-N · C4 주륜장 · 밤
- 원본: `assets/keyframes/case02/C4.jpg` · 쓰는 곳: 사건 2
- 꼭 보여야 할 것: 가운데 앞 빈칸(자전거가 서는 자리)
```
Edit this security camera image of a covered bicycle parking area at night. Keep the exact framing. Leave one clearly empty slot in the middle front of the rack. Exit to the outside on the right. Nobody in the scene. No timestamp.
```

### P-C5 · C5 엘리베이터 내부
- 원본: `assets/keyframes/case02/C5.jpg` · 쓰는 곳: 사건 2,6,7,10
- 꼭 보여야 할 것: 층 표시(사건 10은 P-C5-F3)
```
Edit this security camera image of a small elevator interior seen from a high corner. Keep the exact framing. Above the door add a small digital floor indicator showing the number 1 in orange LED digits. Doors closed, nobody inside. No other text.
```

### P-C5-F3 · C5 엘리베이터 내부 · 층 표시 3
- 원본: `P-C5` · 쓰는 곳: 사건 10(02:54)
- 꼭 보여야 할 것: 「3」이 휴대폰 화면에서 읽혀야 함. 글자가 뭉개지면 영상 위에 합성(카메라 고정이라 쉬움).
```
Edit image 1. Keep everything identical except the floor indicator above the door, which now shows the number 3 in orange LED digits, clearly readable.
```

### P-C6-N · C6 쓰레기장 · 밤
- 원본: `assets/keyframes/case03/C6.jpg` · 쓰는 곳: 사건 3
- 꼭 보여야 할 것: 앞 왼쪽 더미(봉투 위치 단서)
```
Edit this security camera image of a fenced garbage collection area at night. Keep the exact framing. A pile of white garbage bags in the front left, gray bins at the back, a motion-sensor light above (off). Nobody in the scene. No timestamp.
```

### P-C7-N · C7 2층 외부 복도 · 밤
- 원본: `assets/keyframes/case03/C7.jpg` · 쓰는 곳: 사건 3,5,8(01:50)
- 꼭 보여야 할 것: 가장 가까운 문 = 203, 두 번째 = 204(v7 §3.2). 소화기·감지기(사건 8)
```
Edit this security camera image of a Japanese apartment open-air corridor at night, camera mounted between two doors. Keep the exact framing. Add room-number plates: the nearest door on the left reads 203 (readable), the second door 204, the third 205, elevator at the far end. Add a red fire extinguisher box on the wall between 203 and 204 and a round white smoke detector on the ceiling. Nobody in the scene. No timestamp, no other text.
```

### P-C7-D · C7 2층 외부 복도 · 낮
- 원본: `P-C7-N` · 쓰는 곳: 사건 8(2/26 11:00, 2/27 14:00)
```
Edit image 1 into clear winter daylight. Keep framing, door plates 203/204/205, fire extinguisher box and smoke detector exactly the same. Nobody in the scene. No timestamp.
```

### P-C8-D · C8 4층 외부 복도 · 낮
- 원본: `assets/keyframes/case07/C8_day.jpg` · 쓰는 곳: 사건 7
- 꼭 보여야 할 것: memory: C8_day.jpg는 Veo에서 잘 붙은 낮 프레임. 401 = 가장 가까운 문, 402 = 두 번째.
```
Edit image 1. Keep the exact framing. Add room-number plates: nearest left door 401 (readable), second door 402 (the narrower door just right of the vertical pipes and meter box), 403, 404, 405, elevator at the far end. Daylight. Nobody in the scene. No timestamp.
```

### P-C9-N · C9 정면·버스 거리 · 3/4 밤
- 원본: `assets/keyframes/season1/C9.jpg` · 쓰는 곳: 사건 9
- 꼭 보여야 할 것: 정류장 벤치, 자판기와 그 그늘(관리인이 서는 곳), 오른쪽 끝 골목 입구(通用口 쪽, v7 §3.1), 건물 입구
```
Edit this security camera image looking from the front of a Japanese apartment building along a two-lane street at night. Keep the exact framing. Lower left: the building's lit glass entrance. Across the street: a bus stop shelter with a roof and a bench, a bus-stop pole, a lit drink vending machine beside the shelter whose side casts a dark shadow, a streetlight. At the right edge of the frame on the near side of the street: the dark mouth of a narrow alley between the building's concrete fence and the neighboring house. The road is wet, a few patches of old snow remain on the shelter roof edge. No falling snow. Nobody in the scene. No timestamp, no text.
```

### P-C9-D · C9 정면·버스 거리 · 낮
- 원본: `P-C9-N` · 쓰는 곳: 사건 9(10:00)
```
Edit image 1 into a clear winter late morning. Keep framing, bus shelter, bench, vending machine, streetlight and alley mouth exactly the same. Nobody in the scene. No timestamp.
```

### P-C9-SNOW · C9 정면·버스 거리 · 3/14 눈 오는 밤
- 원본: `P-C9-N` · 쓰는 곳: 사건 10
- 꼭 보여야 할 것: 눈이 가볍게 내리고 얇게 쌓임(v7 §7 사건 10). 3/4(P-C9-N)과 한눈에 구별
```
Edit image 1. Keep everything identical. Light snow is falling in the streetlight, a thin layer of fresh snow covers the roadside, the bench roof and the top of the vending machine; the road surface is wet with thin slush. Nobody in the scene. No timestamp.
```

### P-C9-SPRING · C9 정면·버스 거리 · 3월 말 밤(눈 녹음)
- 원본: `P-C9-N` · 쓰는 곳: 사건 10 에필로그 마지막 장면(선택)
```
Edit image 1. Keep everything identical. Dry road, no snow anywhere, a calm late-March night. Nobody in the scene. No timestamp.
```

### P-C2-N-FLAT302 · C2 3층 복도 · 밤 · 302 옆 접힌 상자
- 원본: `P-C2-N` · 쓰는 곳: 사건 5(01:05·01:09·02:12)
- 꼭 보여야 할 것: 달리는 사람 그림이 보이게.
```
Edit image 1. Keep everything identical. Add the large flattened treadmill box (simple black pictogram of a person running on a treadmill, no text) leaning against the wall right next to the door of room 302 (the narrower door just right of the vertical pipes and meter box). Nobody in the scene.
```

### P-C2-D-BOX305 · C2 3층 복도 · 낮 · 305 앞 생수
- 원본: `P-C2-D` · 쓰는 곳: 사건 6(12:00·13:20 첫 프레임)
- 꼭 보여야 할 것: 사건 6 클립 03의 끝 프레임과 같은 위치.
```
Edit image 1. Keep everything identical. Add the white case of six 2-liter water bottles with a blue water-drop graphic on the floor in front of room 305 (the last door on the left, next to the elevator). Nobody in the scene.
```

### P-C7-D-STICKER · C7 2층 복도 · 낮 · 204 스티커
- 원본: `P-C7-D` · 쓰는 곳: 사건 8(2/26 11:20, 2/27 14:00)
- 꼭 보여야 할 것: 203 옆에는 없음.
```
Edit image 1. Keep everything identical. Add a small round plain silver sticker on the wall right next to the 204 room-number plate. Nobody in the scene.
```

### P-C2-D-STICKER · C2 3층 복도 · 낮 · 303 스티커
- 원본: `P-C2-D` · 쓰는 곳: 사건 8(2/27 14:00)
- 꼭 보여야 할 것: 302·301 옆에는 없음.
```
Edit image 1. Keep everything identical. Add a small round plain silver sticker on the wall right next to the 303 room-number plate. Nobody in the scene.
```


## 5. 사건별 클립

표의 `방식`: **Veo** = 첫 프레임(+끝 프레임)으로 Veo 생성 · **정지** = 플레이트를 8초 영상으로(움직임 없음, 게임 필터가 노이즈를 얹음) · **후반** = 플레이트 + 깜빡임·센서 조명 같은 단순 효과(ffmpeg/편집 툴) · **게임** = 영상 없음(「録画なし」) · **재사용** = 다른 클립 파일 그대로.

Veo 클립마다 영상 프롬프트 끝에 고정 카메라 문장(§1.3)과 인물 외형 고정 문구가 이미 붙어 있다. 첫/끝 프레임 프롬프트에는 해당 인물 시트와 플레이트를 함께 첨부한다.


### 사건 1 · 301号室の宅配便
- 날짜: 2027/01/10 밤 ~ 01/11 새벽 · 카메라: C1, C2, C3 · 시간대: 22:10, 23:40, 01:15, 02:30, 03:10, 04:00
- 프롤로그·타이틀 화면도 이 사건의 클립(05, 13 등)을 쓴다. ④ 합격 조건: 22:10 주민 ↔ 03:10 후드(가방·흰 운동화), 23:40 상자 인물 ↔ 04:00 유리문 밖 인물(같은 작업복·마스크), 04:00 인물과 03:10 인물의 체형 차이.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C1 | 22:10 | 2027-01-10 22:10 | 8 | Veo | P-C1-N | 작은 검은 크로스백만 들고 있음(큰 짐 없음), 흰 운동화, 올리브 파카. 얼굴이 한 번 보임. | small_bag |
| 02 | C2 | 22:10 | 2027-01-10 22:12 | 8 | Veo | V01-02-F (플레이트 P-C2-N 편집) | 가장 가까운 왼쪽 문(301)으로 들어감. |  |
| 03 | C3 | 22:10 | 2027-01-10 22:10 | 8 | 정지 | P-C3-N | 빈 계단, 비상구 유도등만. |  |
| 04 | C1 | 23:40 | 2027-01-10 23:40 | 8 | Veo | P-C1-N | 얼굴을 숙여 카메라를 피함. 로고 없는 남색 작업복 + 회색 후드 + 마스크. 상자에 송장 없음. | courier_hides |
| 05 | C2 | 23:40 | 2027-01-10 23:42 | 8 | Veo | V01-05-F (플레이트 P-C2-N 편집) | 301호 앞에 상자를 놓음, 노크·초인종 없음, 상자 정면에 송장 없음. 끝 프레임에 301호 앞 상자가 남아 있음. | no_label_box |
| 06 | C3 | 23:40 | 2027-01-10 23:43 | 8 | Veo | P-C3-N | 엘리베이터가 아니라 계단으로, 빈손으로 내려감(상자 없음). | courier_stairs |
| 07 | C1 | 01:15 | 2027-01-11 01:15 | 8 | 정지 | P-C1-N | 빈 로비. 센서 조명 꺼짐. |  |
| 08 | C2 | 01:15 | 2027-01-11 01:15 | 8 | 후반 | P-C2-N | 301호 앞 상자 없음. 조명 1회 깜빡임은 후반 합성. | box_gone |
| 09 | C3 | 01:15 | 2027-01-11 01:15 | 8 | 후반 | P-C3-N | 전구 깜빡임(미끼). | stair_flicker |
| 10 | C1 | 02:30 | 2027-01-11 02:30 | 8 | Veo | P-C1-N | 미끼: 비틀거리는 다른 주민. 301호와 체형·옷 모두 다름. | drunk_neighbor |
| 11 | C2 | 02:30 | 2027-01-11 02:30 | 8 | 후반 | P-C2-N | 화면 밖 움직임(계단 쪽) 암시. | lights_offscreen |
| 12 | C3 | 02:30 | 2027-01-11 02:30 | 8 | Veo | P-C3-N | 큰 검은 더플백 + 작은 크로스백 + 흰 운동화 + 후드. 마른 체형. | bigger_bag |
| 13 | C1 | 03:10 | 2027-01-11 03:10 | 8 | Veo | V01-13-F (플레이트 P-C1-N 편집) | 카메라를 올려다보는 1초(프롤로그의 「こちらを、見た」). 흰 운동화가 바닥에서 잘 보임. 01과 같은 크로스백. | white_sneakers |
| 14 | C2 | 03:10 | 2027-01-11 03:10 | 8 | Veo | P-C2-N | 미끼: 302호 아버지. 슬리퍼(흰 운동화 아님). 301호 문을 힐끗. | neighbor_glance |
| 15 | C3 | 03:10 | 2027-01-11 03:10 | 8 | 후반 | P-C3-N | 방화문이 천천히 닫힘(미끼). Veo로 해도 됨. | door_closing |
| 16 | C1 | 04:00 | 2027-01-11 04:00 | 8 | Veo | P-C1-N | 23:40과 같은 작업복·마스크·후드. 03:10의 마른 여성보다 확실히 크고 어깨가 넓음(합격 조건 다). | courier_return |
| 17 | C2 | 04:00 | 2027-01-11 04:00 | 8 | 정지 | P-C2-N | 301호 문 닫힘, 빈 복도. |  |
| 18 | C3 | 04:00 | 2027-01-11 04:00 | 8 | 정지 | P-C3-N | 빈 계단. |  |

#### V01-01 · C1 22:10 (Veo)
- 인물: CH03 301호 주민(여성)
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C1-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the woman standing in front of the elevator on the right, facing it, small black crossbody bag and white sneakers clearly visible. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C1-N, 끝 프레임 = V01-01-L)
```
The woman walks in through the glass entrance doors from outside, hood down so her face is visible, a small black crossbody bag at her hip, crosses the lobby and stops in front of the elevator on the right, pressing the button and waiting. Appearance (keep exactly): a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-02 · C2 22:10 (Veo)
- 인물: CH03 301호 주민(여성)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C2-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the woman far down the corridor near the elevator, walking toward the camera. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V01-02-F (플레이트 P-C2-N 편집))
```
The woman walks toward the camera from the elevator at the far end of the corridor, stops at the large nearest door on the left (room 301), unlocks it and goes inside. The door closes. Appearance (keep exactly): a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-04 · C1 23:40 (Veo)
- 인물: CH04 배달원 차림의 남자(스토커)
- 메모: 오토록: 상자를 든 채 유리문이 열리는 이유는 주민이 나가는 순간 들어오는 연출로 해도 좋다(선택).
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C1-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man standing at the elevator on the right with his back half turned to the camera, holding the plain cardboard box, head down. People must match the attached character reference sheets exactly: a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C1-N, 끝 프레임 = V01-04-L)
```
The man walks in through the glass entrance doors carrying the cardboard box in both arms, head bowed so the camera cannot see his face, and walks quickly toward the elevator on the right. Appearance (keep exactly): a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-05 · C2 23:40 (Veo)
- 인물: CH04 배달원 차림의 남자(스토커)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C2-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man halfway down the corridor walking toward the camera carrying the plain brown box. People must match the attached character reference sheets exactly: a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V01-05-F (플레이트 P-C2-N 편집))
```
The man walks toward the camera from the elevator end of the corridor carrying the box, sets it down on the floor in front of the large nearest door on the left (room 301) without knocking or ringing, looks around once, then walks past the camera and out of frame at the bottom left toward the emergency stairs behind the camera. Appearance (keep exactly): a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-06 · C3 23:40 (Veo)
- 인물: CH04 배달원 차림의 남자(스토커)
- 영상 (Veo, 첫 프레임 = P-C3-N)
```
The man comes through the slightly open fire door on the right empty-handed and hurries down the stairs on the left, head down, and disappears below. Appearance (keep exactly): a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-08 · C2 01:15 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Empty corridor, the box is gone from in front of room 301. The ceiling light flickers once.
```

#### V01-09 · C3 01:15 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Empty staircase, the bulb hums and dims for a moment.
```

#### V01-10 · C1 02:30 (Veo)
- 인물: 없음
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
A middle-aged man in a rumpled dark suit with a loosened tie, swaying drunkenly, comes in through the glass doors using a key, bumps lightly into the mailboxes, and staggers to the elevator. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-11 · C2 02:30 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) The corridor sensor lights turn on one after another from the near end, but nobody appears in the frame.
```

#### V01-12 · C3 02:30 (Veo)
- 인물: CH03 301호 주민(여성)(후드)
- 영상 (Veo, 첫 프레임 = P-C3-N)
```
A slim person with the olive-khaki parka hood pulled up comes through the fire door carrying a large black duffel bag on one shoulder, a small black crossbody bag at the hip, and goes down the stairs carefully. Appearance (keep exactly): a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag, with the parka hood pulled up and a large black duffel bag on one shoulder. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-13 · C1 03:10 (Veo)
- 인물: CH03 301호 주민(여성)(후드)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C1-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the hooded person in the olive-khaki parka entering from the right near the elevator, large black duffel bag on the shoulder. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag, with the parka hood pulled up and a large black duffel bag on one shoulder. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V01-13-F (플레이트 P-C1-N 편집))
```
The same slim hooded person with the large black duffel bag walks from the elevator side across the lobby toward the glass doors, stops for one second and looks straight up at the camera, then pushes out through the doors into the night. Appearance (keep exactly): a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing an olive-khaki hooded parka, dark jeans, clean bright white sneakers, and a small black leather crossbody shoulder bag, with the parka hood pulled up and a large black duffel bag on one shoulder. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-14 · C2 03:10 (Veo)
- 인물: CH10 302호 아버지
- 영상 (Veo, 첫 프레임 = P-C2-N)
```
The second door on the left (room 302, the narrower door just right of the vertical pipes and the meter box) opens. The man in pajamas steps out holding a garbage bag, glances at the door of room 301 for a moment, then walks away down the corridor toward the elevator. Appearance (keep exactly): a Japanese man in his 60s with thinning gray hair and glasses, wearing gray striped pajamas under a brown knitted cardigan and plastic slippers. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V01-15 · C3 03:10 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Empty staircase, the slightly open fire door slowly swings closed by itself.
```

#### V01-16 · C1 04:00 (Veo)
- 인물: CH04 배달원 차림의 남자(스토커)
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
Outside the glass entrance doors, the man appears, presses his face close to the glass and peers into the lobby for a few seconds, looks toward the elevator, then turns and walks away into the dark. Appearance (keep exactly): a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```


### 사건 2 · 消えた自転車
- 날짜: 2027/01/17 밤 · 카메라: C4, C5, C1 · 시간대: 19:30, 23:50, 00:05, 00:10
- 402호는 裏口로 자전거를 끌고 나가 정문 앞에서 여성에게 넘긴 뒤 정문으로 다시 들어온다.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C4 | 19:30 | 2027-01-17 19:30 | 8 | Veo | P-C4-N | 흰 전동자전거 + 파란 체인. 열쇠로 잠금. | blue_chain |
| 02 | C5 | 19:30 | 2027-01-17 19:30 | 8 | 정지 | P-C5 | 빈 엘리베이터. |  |
| 03 | C1 | 19:30 | 2027-01-17 19:31 | 8 | Veo | P-C1-N | 밝은 회색 후드집업 + 흰 헬멧. | gray_hoodie |
| 04 | C4 | 23:50 | 2027-01-17 23:52 | 8 | Veo | V02-04-F (플레이트 P-C4-N 편집) | 자르지 않고 열쇠로 풂. 체인을 챙겨 감. 같은 회색 후드. | key_unlock |
| 05 | C5 | 23:50 | 2027-01-17 23:50 | 8 | Veo | V02-05-F (플레이트 P-C5 편집) | 혼자, 여유 있게 열쇠 꾸러미를 돌림. | elevator_keys |
| 06 | C1 | 23:50 | 2027-01-17 23:50 | 8 | Veo | P-C1-N | 미끼: 검은 후드 청년(건물 안에 있음). 회색 후드와 색이 확실히 다름. | black_hood |
| 07 | C4 | 00:05 | 2027-01-18 00:05 | 8 | 정지 | P-C4-N | 가운데 앞 빈칸, 잘린 체인 없음. | no_cut_chain |
| 08 | C5 | 00:05 | 2027-01-18 00:05 | 8 | 후반 | P-C5 | 미끼: 조명 깜빡임. | elevator_flicker |
| 09 | C1 | 00:05 | 2027-01-18 00:05 | 8 | Veo | P-C1-N | 유리문 밖에서 여성이 흰 자전거를 끌고 감 + 남자가 흰 봉투를 주머니에. 여성 얼굴은 불필요. | envelope |
| 10 | C4 | 00:10 | 2027-01-18 00:10 | 8 | 후반 | P-C4-N | 미끼: 센서 조명. | rack_light |
| 11 | C5 | 00:10 | 2027-01-18 00:10 | 8 | 정지 | P-C5 | 빈 엘리베이터. |  |
| 12 | C1 | 00:10 | 2027-01-18 00:10 | 8 | 정지 | P-C1-N | 빈 로비. |  |

#### V02-01 · C4 19:30 (Veo)
- 인물: CH05 402호 남성
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C4-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the white electric bicycle parked in the middle front slot locked with the blue chain, nobody in frame. People must match the attached character reference sheets exactly: a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C4-N, 끝 프레임 = V02-01-L)
```
The man walks in from the right pushing the brand-new white electric bicycle, parks it in the empty slot in the middle front of the rack, wraps the thick blue chain lock through the rear wheel and the rack, locks it with a key, checks it once and walks out to the right. Appearance (keep exactly): a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V02-03 · C1 19:30 (Veo)
- 인물: CH05 402호 남성
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C1-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man waiting at the elevator, light gray hoodie and white helmet clearly visible. People must match the attached character reference sheets exactly: a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C1-N, 끝 프레임 = V02-03-L)
```
The man walks in through the glass doors holding a white bicycle helmet and goes to the elevator on the right. Appearance (keep exactly): a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V02-04 · C4 23:50 (Veo)
- 인물: CH05 402호 남성
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C4-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the white electric bicycle parked in the middle front slot locked with the thick blue chain. People must match the attached character reference sheets exactly: a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V02-04-F (플레이트 P-C4-N 편집))
```
A person in the light gray hoodie with the hood pulled up low walks in, crouches by the white bicycle, unlocks the blue chain with a key without cutting it, hangs the chain over a shoulder and wheels the bicycle out to the right. Appearance (keep exactly): a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V02-05 · C5 23:50 (Veo)
- 인물: CH05 402호 남성
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C5). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man standing alone in the elevator facing the door. People must match the attached character reference sheets exactly: a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V02-05-F (플레이트 P-C5 편집))
```
The man stands alone in the elevator facing the door, calmly spinning a small key ring on one finger, relaxed. Appearance (keep exactly): a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V02-06 · C1 23:50 (Veo)
- 인물: 없음
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
A young man in a black hoodie carrying a black helmet and a wire bicycle lock comes in through the glass doors with a key and waits for the elevator, scrolling his phone. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V02-08 · C5 00:05 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Empty elevator, the ceiling light flickers twice.
```

#### V02-09 · C1 00:05 (Veo)
- 인물: CH05 402호 남성, CH06 자전거를 끌고 가는 여성
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
Outside the glass doors, the young woman walks past from left to right wheeling the white electric bicycle. The man in the light gray hoodie, standing outside, waves goodbye to her, opens the door with his key at the outside panel, comes in, and slips a white envelope into his hoodie pocket with a small smile. Appearance (keep exactly): a Japanese man in his 30s with short brown hair, wearing a light gray zip-up hoodie, black jeans and white sneakers; a young Japanese woman in her 20s wearing a black puffer jacket and a beige knit hat. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V02-10 · C4 00:10 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Quiet bicycle parking, the motion-sensor light turns on for a few seconds and goes off.
```


### 사건 3 · ゴミ置き場の煙
- 날짜: 2027/01/24 밤 ~ 01/25 새벽 · 카메라: C6, C7, C1 · 시간대: 21:00, 23:30, 02:00, 03:40
- 이날 C7 시계는 정상(정전 점검 전). 203호는 裏口 경로라 C1에 안 찍힘. 21:00 봉투와 03:40 봉투는 같은 봉투(분홍 비닐, 큰 매듭)로 읽혀야 함.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C6 | 21:00 | 2027-01-24 21:05 | 8 | Veo | P-C6-N | 봉투가 앞 왼쪽 더미 위에 놓임. 분홍 비닐이 비치고 큰 매듭. | bag_position |
| 02 | C7 | 21:00 | 2027-01-24 21:00 | 8 | Veo | P-C7-N | 부푼 배터리를 흔들고 봉투에 넣음. 같은 봉투(분홍 비닐). | swollen_battery |
| 03 | C1 | 21:00 | 2027-01-24 21:00 | 8 | 정지 | P-C1-N | 빈 로비(203호는 裏口). |  |
| 04 | C6 | 23:30 | 2027-01-24 23:30 | 8 | 후반 | P-C6-N | 미끼: 센서 조명. | trash_light |
| 05 | C7 | 23:30 | 2027-01-24 23:30 | 8 | 후반 | P-C7-N | 미끼: 복도 조명 깜빡임. | corridor_flicker |
| 06 | C1 | 23:30 | 2027-01-24 23:30 | 8 | Veo | P-C1-N | 휴대용 재떨이에 꽁초를 넣는 동작이 분명히 보임. | pocket_ashtray |
| 07 | C6 | 02:00 | 2027-01-25 02:00 | 8 | 정지 | P-C6-N | 어두운 쓰레기장, 아무도 오지 않음(이 장면에서는). | nobody_came |
| 08 | C7 | 02:00 | 2027-01-25 02:00 | 8 | 정지 | P-C7-N | 빈 복도. |  |
| 09 | C1 | 02:00 | 2027-01-25 02:00 | 8 | Veo | P-C1-N | 미끼: 로비 흡연 남성(남색 점퍼 205호와 다른 사람). | lobby_smoker |
| 10 | C6 | 03:40 | 2027-01-25 03:40 | 8 | Veo | V03-10-F (플레이트 P-C6-N 편집) | 21:00과 같은 위치·같은 봉투에서 연기와 작은 불. | fire_spot |
| 11 | C7 | 03:40 | 2027-01-25 03:40 | 8 | 정지 | P-C7-N | 빈 복도. |  |
| 12 | C1 | 03:40 | 2027-01-25 03:40 | 8 | 정지 | P-C1-N | 빈 로비. |  |

#### V03-01 · C6 21:00 (Veo)
- 인물: CH07 203호 여성
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C6-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the distinctive bag (large double-ear knot, pink plastic visible inside) sitting on top of the front-left pile, nobody in frame. People must match the attached character reference sheets exactly: a Japanese woman in her 40s with shoulder-length brown hair tied back loosely, wearing a long beige knitted cardigan over a white blouse and gray slacks. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C6-N, 끝 프레임 = V03-01-L)
```
The woman in the beige cardigan walks in from the right carrying the semi-transparent garbage bag with the pink shopping bag visible inside, and sets it on top of the pile in the front left, then leaves to the right. Appearance (keep exactly): a Japanese woman in her 40s with shoulder-length brown hair tied back loosely, wearing a long beige knitted cardigan over a white blouse and gray slacks. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V03-02 · C7 21:00 (Veo)
- 인물: CH07 203호 여성
- 영상 (Veo, 첫 프레임 = P-C7-N)
```
The nearest door on the left (room 203) opens. The woman in the beige cardigan steps out holding the garbage bag open in one hand and a swollen black power bank in the other, shakes the power bank once with a puzzled look, drops it into the bag, ties the bag with a big double knot, and walks toward the camera and out of frame at the bottom (toward the stairs and the back door). Appearance (keep exactly): a Japanese woman in her 40s with shoulder-length brown hair tied back loosely, wearing a long beige knitted cardigan over a white blouse and gray slacks. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V03-04 · C6 23:30 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Quiet garbage area, the motion-sensor light turns on for a few seconds and goes off, nobody in frame.
```

#### V03-05 · C7 23:30 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Empty corridor, the ceiling light flickers.
```

#### V03-06 · C1 23:30 (Veo)
- 인물: CH09 205호 남성(흡연자)
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
Just outside the glass doors the man in the navy blouson stubs out his cigarette into a small silver pocket ashtray, snaps it shut, opens the door with his key, and walks across the lobby to the elevator. Appearance (keep exactly): a Japanese man in his 40s with light stubble, wearing a navy blue zip-up blouson jacket and gray trousers, holding a small silver pocket ashtray. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V03-09 · C1 02:00 (Veo)
- 인물: 없음
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
The elevator door on the right opens. A man in his 50s in a gray sweatsuit steps out, lights a cigarette in the lobby and paces slowly back and forth, smoking. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V03-10 · C6 03:40 (Veo)
- 인물: 없음
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C6-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the distinctive bag with the pink plastic inside sitting on top of the front-left pile, exactly where it was placed at 21:00. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V03-10-F (플레이트 P-C6-N 편집))
```
Nobody in frame. From the distinctive bag on top of the front-left pile (pink plastic visible inside, large double knot), thin white smoke begins to rise, and a small orange flame flickers inside the bag. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```


### 사건 4 · 301号室、再び
- 날짜: 2027/01/31 밤 ~ 02/01 · 카메라: C1, C2, C3 · 시간대: 22:00, 23:30, 翌10:00, 翌23:50
- 翌는 2/1(월). 아침에 관리인이 예정대로 301호 자물쇠 교체.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C1 | 22:00 | 2027-01-31 22:00 | 8 | Veo | P-C1-N | 빈손. 사건 1과 같은 작업복·후드·마스크. | empty_hands |
| 02 | C2 | 22:00 | 2027-01-31 22:00 | 8 | 정지 | P-C2-N | 빈 3층 복도. |  |
| 03 | C3 | 22:00 | 2027-01-31 22:00 | 8 | 정지 | P-C3-N | 빈 계단. |  |
| 04 | C1 | 23:30 | 2027-01-31 23:30 | 8 | 정지 | P-C1-N | 빈 로비. |  |
| 05 | C2 | 23:30 | 2027-01-31 23:30 | 8 | Veo | V04-05-F (플레이트 P-C2-N 편집) | 301호 문손잡이를 돌리고 열쇠 구멍을 들여다봄. 문패 301 보임. | keyhole |
| 06 | C3 | 23:30 | 2027-01-31 23:34 | 8 | Veo | V04-06-F (플레이트 P-C3-N 편집) | 작은 검은 수첩에 메모(사건 8의 노란 수첩과 다른 물건). | notebook |
| 07 | C1 | 翌10:00 | 2027-02-01 10:00 | 8 | 정지 | P-C1-D | 밝은 아침 로비. |  |
| 08 | C2 | 翌10:00 | 2027-02-01 10:00 | 8 | Veo | V04-08-F (플레이트 P-C2-D 편집) | 관리인(낮: 완장)이 301호 자물쇠 교체. | lock_changed |
| 09 | C3 | 翌10:00 | 2027-02-01 10:00 | 8 | Veo | P-C3-D | 미끼: 초록 제복, 얼굴 드러냄, 송장 있음. | uniformed_courier |
| 10 | C1 | 翌23:50 | 2027-02-01 23:50 | 8 | Veo | P-C1-N | 열쇠를 꽂지만 돌지 않음(두 번 시도). 같은 작업복. | wrong_key |
| 11 | C2 | 翌23:50 | 2027-02-01 23:50 | 8 | 정지 | P-C2-N | 301호 문 닫힌 빈 복도. |  |
| 12 | C3 | 翌23:50 | 2027-02-01 23:50 | 8 | 후반 | P-C3-N | 미끼: 조명 깜빡임. | stair_flicker |

#### V04-01 · C1 22:00 (Veo)
- 인물: CH04 배달원 차림의 남자(스토커)
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C1-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man standing at the elevator with his head down, empty-handed. People must match the attached character reference sheets exactly: a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C1-N, 끝 프레임 = V04-01-L)
```
A resident leaves through the glass doors; just before the door closes, the man slips in empty-handed, head bowed, and walks to the elevator. Appearance (keep exactly): a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V04-05 · C2 23:30 (Veo)
- 인물: CH04 배달원 차림의 남자(스토커)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C2-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man standing in front of the nearest door on the left (301), reaching for the handle. People must match the attached character reference sheets exactly: a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V04-05-F (플레이트 P-C2-N 편집))
```
The man stands at the large nearest door on the left (room 301), slowly turns the door handle, then crouches and peers closely into the keyhole for several seconds. Appearance (keep exactly): a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V04-06 · C3 23:30 (Veo)
- 인물: CH04 배달원 차림의 남자(스토커)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C3-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man sitting on the stairs with a small black notebook. People must match the attached character reference sheets exactly: a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V04-06-F (플레이트 P-C3-N 편집))
```
The man sits on the stairs and writes something in a small black notebook, glancing up toward the fire door now and then. Appearance (keep exactly): a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V04-08 · C2 翌10:00 (Veo)
- 인물: CH02 관리인(낮)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C2-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the caretaker kneeling at the nearest door on the left with an open toolbox. People must match the attached character reference sheets exactly: a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V04-08-F (플레이트 P-C2-D 편집))
```
The caretaker kneels at the large nearest door on the left (room 301) with a small toolbox, removes the old lock cylinder and fits a new one, then tests it with a new key. Appearance (keep exactly): a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V04-09 · C3 翌10:00 (Veo)
- 인물: CH17 진짜 배달원(초록 제복)
- 영상 (Veo, 첫 프레임 = P-C3-D)
```
The real delivery driver comes through the fire door and walks down the stairs carrying a box with a white shipping label, face fully visible. Appearance (keep exactly): a real delivery driver with his face uncovered, wearing a green delivery uniform polo and green cap with no readable text, carrying a box with a white shipping label. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V04-10 · C1 翌23:50 (Veo)
- 인물: CH04 배달원 차림의 남자(스토커)
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
Outside the glass doors, the man takes out a key and inserts it into the outside key panel, tries to turn it, tries again harder, it does not turn; he pulls it out, looks at it, and walks away. Appearance (keep exactly): a tall, broad-shouldered man about 180 cm tall, wearing a plain dark navy work jacket and work trousers with no logos or text, the gray hood of a hoodie underneath pulled up over his head, a black face mask, black work gloves and black work boots, keeping his head down. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V04-12 · C3 翌23:50 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Empty staircase, the bulb flickers.
```


### 사건 5 · 真夜中の足音
- 날짜: 2027/02/06 밤 ~ 02/07 새벽 · 카메라: C1, C7, C2 · 시간대: 19:00, 01:05, 01:09, 02:12
- C7 화면 시계만 7분 늦음(게임이 clock_offset -420으로 그림). 영상에는 시계를 넣지 않는다. 302호 = C2 두 번째 문, 204호 = C7 두 번째 문, 203호 = C7 가장 가까운 문.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C1 | 19:00 | 2027-02-06 19:00 | 8 | Veo | P-C1-N | 상자 옆면의 달리는 사람 그림. | big_box |
| 02 | C7 | 19:00 | 2027-02-06 19:00 | 8 | Veo | P-C7-N | 두 번째 문(204)에서 나가 잠금. | leaves_204 |
| 03 | C2 | 19:00 | 2027-02-06 19:05 | 8 | Veo | P-C2-N | 302호(두 번째 문)로 반입. 달리는 사람 그림. | box_302 |
| 04 | C1 | 01:05 | 2027-02-07 01:05 | 8 | Veo | P-C1-N | 미끼: 205호가 담배를 들고 밖으로. | smoker_out |
| 05 | C7 | 01:05 | 2027-02-07 01:05 | 8 | Veo | P-C7-N | 천장을 올려다보며 찡그림(화면 표시 00:58). | looks_up |
| 06 | C2 | 01:05 | 2027-02-07 01:05 | 8 | 후반 | P-C2-N-FLAT302 | 302호 문 옆 접힌 상자(달리는 사람 그림). 정지 플레이트 + 나방·조명 합성으로 충분. | flat_box |
| 07 | C1 | 01:09 | 2027-02-07 01:09 | 8 | Veo | P-C1-N | 밖에서 열쇠로 오토록을 엶(입장 시각 01:09). | enters_0109 |
| 08 | C7 | 01:09 | 2027-02-07 01:10 | 8 | Veo | V05-08-F (플레이트 P-C7-N 편집) | 07과 같은 사람으로 바로 읽힘(코트·백팩). 204호로 들어감. 화면 표시 01:03. | arrives_2f |
| 09 | C2 | 01:09 | 2027-02-07 01:09 | 8 | Veo | P-C2-N-FLAT302 | 땀범벅 운동복, 302호. 접힌 상자 그대로. | sweaty |
| 10 | C1 | 02:12 | 2027-02-07 02:13:53 | 8 | 정지 | P-C1-N | 빈 로비. 게임이 6.5초에 0.35초 검은 화면 + 02:13:59→02:18:00 점프를 그림(time_jump). 영상 자체는 연속. | time_skip |
| 11 | C7 | 02:12 | 2027-02-07 02:12 | 8 | 정지 | P-C7-N | 빈 복도. |  |
| 12 | C2 | 02:12 | 2027-02-07 02:12 | 8 | 정지 | P-C2-N-FLAT302 | 빈 복도. |  |

#### V05-01 · C1 19:00 (Veo)
- 인물: CH20 가구 배송 2인조
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
The two delivery workers carry the very large flat treadmill box between them through the glass doors, the running-person pictogram on its side facing the camera, and walk carefully to the elevator on the right. Appearance (keep exactly): two furniture delivery workers in matching white polo shirts, black work trousers and black caps, wearing work gloves. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V05-02 · C7 19:00 (Veo)
- 인물: CH08 204호 남성
- 영상 (Veo, 첫 프레임 = P-C7-N)
```
The second door on the left (room 204) opens. The man in the long charcoal-gray coat and black backpack steps out, locks the door with a key, and walks away down the corridor toward the elevator at the far end. Appearance (keep exactly): a Japanese man in his 30s with short black hair, wearing a long dark charcoal-gray wool coat down to his knees and a black backpack. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V05-03 · C2 19:00 (Veo)
- 인물: CH20 가구 배송 2인조, CH11 302호 아들(사복)
- 메모: memory: '두 번째 문'이라고 쓰면 Veo가 가장 가까운 문을 쓰는 경향 → 배관·계량기 오른쪽의 좁은 문으로 지정, last frame으로 고정.
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C2-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the young man in the gray T-shirt at the open door of room 302 with the large treadmill box half inside. People must match the attached character reference sheets exactly: two furniture delivery workers in matching white polo shirts, black work trousers and black caps, wearing work gloves; an athletic Japanese man in his early 20s with short black hair, wearing a gray T-shirt and black track pants. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C2-N, 끝 프레임 = V05-03-L)
```
The two delivery workers carry the very large treadmill box along the corridor from the elevator and stop at the second door on the left (room 302, the narrower door just right of the vertical pipes and meter box). The young man in a gray T-shirt opens the door, signs a slip on a clipboard, and they slide the box inside. Appearance (keep exactly): two furniture delivery workers in matching white polo shirts, black work trousers and black caps, wearing work gloves; an athletic Japanese man in his early 20s with short black hair, wearing a gray T-shirt and black track pants. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V05-04 · C1 01:05 (Veo)
- 인물: CH09 205호 남성(흡연자)
- 영상 (Veo, 첫 프레임 = P-C1-N)
```
The elevator door on the right opens. The man in the navy blouson steps out holding a pack of cigarettes and a lighter, crosses the lobby and goes out through the glass doors. Appearance (keep exactly): a Japanese man in his 40s with light stubble, wearing a navy blue zip-up blouson jacket and gray trousers, holding a small silver pocket ashtray. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V05-05 · C7 01:05 (Veo)
- 인물: CH07 203호 여성
- 영상 (Veo, 첫 프레임 = P-C7-N)
```
The nearest door on the left (room 203) opens halfway. The woman in the beige cardigan leans out, looks up at the ceiling with an annoyed frown, glances at the dark door of room 204 next to hers, and closes her door. Appearance (keep exactly): a Japanese woman in her 40s with shoulder-length brown hair tied back loosely, wearing a long beige knitted cardigan over a white blouse and gray slacks. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V05-06 · C2 01:05 (후반)
- 인물: 없음
- 메모: 플레이트 변형 P-C2-N-FLAT302 = P-C2-N에 접힌 러닝머신 상자를 302호 문 옆에 세운 이미지(이미지 편집).
- 후반 효과
```
(후반 효과) Nobody in the corridor. The large flattened treadmill box leans against the wall next to the door of room 302. The ceiling light hums, a moth flutters near it.
```

#### V05-07 · C1 01:09 (Veo)
- 인물: CH08 204호 남성
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C1-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man waiting at the elevator, coat and backpack clearly visible. People must match the attached character reference sheets exactly: a Japanese man in his 30s with short black hair, wearing a long dark charcoal-gray wool coat down to his knees and a black backpack. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C1-N, 끝 프레임 = V05-07-L)
```
The man in the long charcoal-gray coat and black backpack walks up to the glass doors from outside, uses his key on the outside key panel, the doors slide open, and he walks across the lobby to the elevator. Appearance (keep exactly): a Japanese man in his 30s with short black hair, wearing a long dark charcoal-gray wool coat down to his knees and a black backpack. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V05-08 · C7 01:09 (Veo)
- 인물: CH08 204호 남성
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C7-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the man far down the corridor near the elevator walking toward the camera. People must match the attached character reference sheets exactly: a Japanese man in his 30s with short black hair, wearing a long dark charcoal-gray wool coat down to his knees and a black backpack. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V05-08-F (플레이트 P-C7-N 편집))
```
The man in the long charcoal-gray coat and black backpack walks toward the camera from the elevator end of the corridor, stops at the second door on the left (room 204), unlocks it and goes inside. The door closes. Appearance (keep exactly): a Japanese man in his 30s with short black hair, wearing a long dark charcoal-gray wool coat down to his knees and a black backpack. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V05-09 · C2 01:09 (Veo)
- 인물: CH11 302호 아들
- 영상 (Veo, 첫 프레임 = P-C2-N-FLAT302)
```
The door of room 302 opens. The young man in a gray T-shirt and black track pants, a white towel around his neck, steps out breathing hard and drenched in sweat, wipes his face with the towel, takes a few deep breaths of cold air, and goes back inside. Appearance (keep exactly): an athletic Japanese man in his early 20s with short black hair, wearing a gray T-shirt, black track pants, and a white towel around his neck. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```


### 사건 6 · 届かない置き配
- 날짜: 2027/02/14 낮 · 카메라: C1, C5, C2 · 시간대: 10:30, 12:00, 13:20, 16:00
- 승인 기준(v7 §9-10): C2 09는 303호가 305호 앞 상자를 들어 303호로 들고 들어가는 동선, C2 12는 다른 기사가 같은 제품을 303호 앞에 두는 장면이 휴대폰에서 읽혀야 함. memory: Veo는 303 대신 301/302에 행동을 두는 경향 → first/last frame을 반드시 쓴다.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C1 | 10:30 | 2027-02-14 10:30 | 8 | Veo | V06-01-F (플레이트 P-C1-D 편집) | 복선: 관리인과 102호가 웃으며 대화. 단서 없음. 빨간 모자·지팡이 일관. |  |
| 02 | C5 | 10:30 | 2027-02-14 10:30 | 8 | Veo | V06-02-F (플레이트 P-C5 편집) | 파란 제복 + 생수 상자. | water_1030 |
| 03 | C2 | 10:30 | 2027-02-14 10:32 | 8 | Veo | P-C2-D | 305호(마지막 문, 엘리베이터 옆) 앞에 상자. 사진 촬영. | box_305 |
| 04 | C1 | 12:00 | 2027-02-14 12:00 | 8 | 정지 | P-C1-D | 낮 로비. |  |
| 05 | C5 | 12:00 | 2027-02-14 12:00 | 8 | 정지 | P-C5 | 빈 엘리베이터. |  |
| 06 | C2 | 12:00 | 2027-02-14 12:00 | 8 | Veo | P-C2-D-BOX305 | 미끼: 회색 제복 기사가 305호 앞 상자를 힐끗. 상자는 그대로. | glance |
| 07 | C1 | 13:20 | 2027-02-14 13:20 | 8 | Veo | P-C1-D | 스마트폰을 보며 귀가(무엇을 보는지는 단정하지 않음). | home_1320 |
| 08 | C5 | 13:20 | 2027-02-14 13:21 | 8 | Veo | V06-08-F (플레이트 P-C5 편집) | 스마트폰을 거듭 확인. | phone_check |
| 09 | C2 | 13:20 | 2027-02-14 13:22 | 8 | Veo | P-C2-D-BOX305 | 305호 앞 상자를 들어 303호(소화기 바로 다음 문)로. 끝에 305호 앞은 비어 있음. | takes_box |
| 10 | C1 | 16:00 | 2027-02-14 16:00 | 8 | 정지 | P-C1-D | 낮 로비. |  |
| 11 | C5 | 16:00 | 2027-02-14 16:00 | 8 | Veo | V06-11-F (플레이트 P-C5 편집) | 10:30과 완전히 같은 생수 상자. | second_water |
| 12 | C2 | 16:00 | 2027-02-14 16:02 | 8 | Veo | P-C2-D | 같은 제품이 303호 앞에 따로 배송됨. | box_303 |

#### V06-01 · C1 10:30 (Veo)
- 인물: CH02 관리인(낮), CH01 102호 할머니
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C1-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the caretaker and the old woman standing at the mailboxes on the left, facing each other. People must match the attached character reference sheets exactly: a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V06-01-F (플레이트 P-C1-D 편집))
```
At the mailboxes on the left, the caretaker and the old woman stand chatting and laughing together; she holds a few letters, he gestures warmly. Appearance (keep exactly): a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V06-02 · C5 10:30 (Veo)
- 인물: CH18 배달원(파란 제복)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C5). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the blue-uniform driver standing in the elevator holding the white water case with the blue drop graphic. People must match the attached character reference sheets exactly: a delivery driver in a bright blue uniform jacket and blue cap with no readable text. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V06-02-F (플레이트 P-C5 편집))
```
The delivery driver rides the elevator holding the case of 2-liter water bottles in both arms. Appearance (keep exactly): a delivery driver in a bright blue uniform jacket and blue cap with no readable text. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V06-03 · C2 10:30 (Veo)
- 인물: CH18 배달원(파란 제복)
- 메모: 끝 프레임 = P-C2-D-BOX305(305호 앞에 생수 상자). 이 이미지를 06·09의 첫 프레임으로도 쓴다.
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C2-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the white water case sitting on the floor in front of room 305 (the last door on the left next to the elevator), nobody in the corridor. People must match the attached character reference sheets exactly: a delivery driver in a bright blue uniform jacket and blue cap with no readable text. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C2-D, 끝 프레임 = V06-03-L)
```
The blue-uniform driver walks away from the camera down the corridor carrying the water case, sets it down in front of the fifth door on the left (room 305, the last door next to the elevator), takes a photo of it with a smartphone, and walks back toward the camera and out of frame. Appearance (keep exactly): a delivery driver in a bright blue uniform jacket and blue cap with no readable text. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V06-06 · C2 12:00 (Veo)
- 인물: CH19 배달원(회색 제복)
- 영상 (Veo, 첫 프레임 = P-C2-D-BOX305)
```
The gray-uniform driver comes from the elevator end, hands a small parcel at the second door on the left (room 302), and on his way back glances for a moment at the water case in front of room 305, then leaves toward the elevator. Appearance (keep exactly): a delivery driver in a gray uniform jacket and gray cap with no readable text. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V06-07 · C1 13:20 (Veo)
- 인물: CH12 303호 여성
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C1-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the woman waiting at the elevator looking at her phone. People must match the attached character reference sheets exactly: a Japanese woman in her late 20s with long dark hair, wearing a mustard-yellow long coat and carrying a black tote bag, holding a smartphone. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C1-D, 끝 프레임 = V06-07-L)
```
The woman in the mustard-yellow coat comes in through the glass doors looking at her smartphone and walks to the elevator, still looking at the screen. Appearance (keep exactly): a Japanese woman in her late 20s with long dark hair, wearing a mustard-yellow long coat and carrying a black tote bag, holding a smartphone. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V06-08 · C5 13:20 (Veo)
- 인물: CH12 303호 여성
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C5). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the woman standing in the elevator holding her phone. People must match the attached character reference sheets exactly: a Japanese woman in her late 20s with long dark hair, wearing a mustard-yellow long coat and carrying a black tote bag, holding a smartphone. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V06-08-F (플레이트 P-C5 편집))
```
The woman in the mustard-yellow coat stands in the elevator checking her smartphone screen again and again, scrolling and looking. Appearance (keep exactly): a Japanese woman in her late 20s with long dark hair, wearing a mustard-yellow long coat and carrying a black tote bag, holding a smartphone. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V06-09 · C2 13:20 (Veo)
- 인물: CH12 303호 여성
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C2-D-BOX305). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the woman at the open door of room 303 (third door, just past the fire extinguisher box) stepping inside holding the water case; nothing left in front of room 305. People must match the attached character reference sheets exactly: a Japanese woman in her late 20s with long dark hair, wearing a mustard-yellow long coat and carrying a black tote bag, holding a smartphone. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C2-D-BOX305, 끝 프레임 = V06-09-L)
```
The woman in the mustard-yellow coat walks out of the elevator at the far end, notices the water case in front of room 305, checks her smartphone, nods to herself, picks up the case and carries it toward the camera, stopping at the third door on the left (room 303, just past the red fire extinguisher box), opens it and goes inside with the case. The door closes. Appearance (keep exactly): a Japanese woman in her late 20s with long dark hair, wearing a mustard-yellow long coat and carrying a black tote bag, holding a smartphone. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V06-11 · C5 16:00 (Veo)
- 인물: CH17 진짜 배달원(초록 제복)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C5). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the green-uniform driver in the elevator holding the identical white water case with the blue drop graphic. People must match the attached character reference sheets exactly: a real delivery driver with his face uncovered, wearing a green delivery uniform polo and green cap with no readable text, carrying a box with a white shipping label. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V06-11-F (플레이트 P-C5 편집))
```
The green-uniform delivery driver rides the elevator holding an identical case of 2-liter water bottles. Appearance (keep exactly): a real delivery driver with his face uncovered, wearing a green delivery uniform polo and green cap with no readable text, carrying a box with a white shipping label. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V06-12 · C2 16:00 (Veo)
- 인물: CH17 진짜 배달원(초록 제복)
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C2-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the identical water case sitting in front of room 303 (third door, just past the fire extinguisher box), the driver walking away toward the elevator. People must match the attached character reference sheets exactly: a real delivery driver with his face uncovered, wearing a green delivery uniform polo and green cap with no readable text, carrying a box with a white shipping label. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C2-D, 끝 프레임 = V06-12-L)
```
The green-uniform driver walks down the corridor from the elevator carrying the identical water case, sets it in front of the third door on the left (room 303, just past the red fire extinguisher box), takes a photo with a smartphone, and walks back toward the elevator. Appearance (keep exactly): a real delivery driver with his face uncovered, wearing a green delivery uniform polo and green cap with no readable text, carrying a box with a white shipping label. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```


### 사건 7 · 401号室の猫
- 날짜: 2027/02/21 낮(402호 이삿날) · 카메라: C8, C5, C1 · 시간대: 09:30, 11:00, 11:40, 13:10
- 고양이가 건물을 나가는 장면은 어디에도 없어야 함. 401 = C8 가장 가까운 문, 402 = 두 번째 문.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C8 | 09:30 | 2027-02-21 09:30 | 8 | Veo | P-C8-D | 401호 문이 조금 열린 채로 끝남. | door_ajar |
| 02 | C5 | 09:30 | 2027-02-21 09:35 | 8 | Veo | V07-02-F (플레이트 P-C5 편집) | 이삿짐 직원과 상자. | movers |
| 03 | C1 | 09:30 | 2027-02-21 09:40 | 8 | Veo | P-C1-D | 유리문 밖 트럭. | truck |
| 04 | C8 | 11:00 | 2027-02-21 11:00 | 8 | Veo | V07-04-F (플레이트 P-C8-D 편집) | 삼색 고양이가 401 → 402로. 무늬가 보일 만큼 크게. | cat_402 |
| 05 | C5 | 11:00 | 2027-02-21 11:00 | 8 | 정지 | P-C5 | 빈 엘리베이터. |  |
| 06 | C1 | 11:00 | 2027-02-21 11:00 | 8 | Veo | P-C1-D | 미끼: 검은 고양이(삼색 아님). | black_cat |
| 07 | C8 | 11:40 | 2027-02-21 11:40 | 8 | Veo | V07-07-F (플레이트 P-C8-D 편집) | 빨간 테이프로 봉함. | red_tape |
| 08 | C5 | 11:40 | 2027-02-21 11:42 | 8 | Veo | V07-08-F (플레이트 P-C5 편집) | 빨간 테이프 상자가 혼자 흔들림. | box_moves |
| 09 | C1 | 11:40 | 2027-02-21 11:45 | 8 | Veo | P-C1-D | 빨간 테이프 상자가 트럭으로, 트럭 출발. | box_out |
| 10 | C8 | 13:10 | 2027-02-21 13:10 | 8 | 정지 | P-C8-D | 402호 문 닫힌 조용한 복도(401도 닫힘). | closed_402 |
| 11 | C5 | 13:10 | 2027-02-21 13:10 | 8 | 정지 | P-C5 | 빈 엘리베이터. |  |
| 12 | C1 | 13:10 | 2027-02-21 13:10 | 8 | Veo | V07-12-F (플레이트 P-C1-D 편집) | 복선: 102호가 401호 아이에게 사탕, 관리인이 곁에. |  |

#### V07-01 · C8 09:30 (Veo)
- 인물: CH21 이삿짐센터 직원, CH13 401호 아들
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C8-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: room 401 door left slightly ajar, room 402 door wide open, nobody in frame. People must match the attached character reference sheets exactly: moving company workers in orange and white uniforms with no text or logos, white cotton gloves; a Japanese boy about 8 years old with short black hair, wearing a navy sweatshirt and jeans. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C8-D, 끝 프레임 = V07-01-L)
```
Movers carry cardboard boxes out of the open second door on the left (room 402) and walk away toward the elevator. The nearest door on the left (room 401) opens, the boy peeks out curiously at the movers, then goes back inside leaving the door slightly ajar. Appearance (keep exactly): moving company workers in orange and white uniforms with no text or logos, white cotton gloves; a Japanese boy about 8 years old with short black hair, wearing a navy sweatshirt and jeans. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V07-02 · C5 09:30 (Veo)
- 인물: CH21 이삿짐센터 직원
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C5). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: two movers in the elevator with a hand cart of boxes. People must match the attached character reference sheets exactly: moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V07-02-F (플레이트 P-C5 편집))
```
Movers ride the elevator with a hand cart stacked with cardboard boxes. Appearance (keep exactly): moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V07-03 · C1 09:30 (Veo)
- 인물: CH21 이삿짐센터 직원
- 영상 (Veo, 첫 프레임 = P-C1-D)
```
Outside the glass doors a small moving truck is parked; movers carry boxes out through the lobby and load them. Appearance (keep exactly): moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V07-04 · C8 11:00 (Veo)
- 인물: CH14 고양이 모모
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C8-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: room 401 door slightly ajar, room 402 door wide open, nobody in the corridor. People must match the attached character reference sheets exactly: a small calico cat with clear white, orange and black patches. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V07-04-F (플레이트 P-C8-D 편집))
```
The calico cat squeezes out through the slightly open door of room 401, walks along the corridor and slips into the wide-open door of room 402. Appearance (keep exactly): a small calico cat with clear white, orange and black patches. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V07-06 · C1 11:00 (Veo)
- 인물: 없음
- 영상 (Veo, 첫 프레임 = P-C1-D)
```
Outside the glass doors, a black cat walks across the flower bed and disappears. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V07-07 · C8 11:40 (Veo)
- 인물: CH21 이삿짐센터 직원
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C8-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: a mover crouching in front of the open door of room 402 beside an open cardboard box. People must match the attached character reference sheets exactly: moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V07-07-F (플레이트 P-C8-D 편집))
```
In front of room 402 a mover closes the flaps of the last cardboard box and seals it with bright red packing tape, then lifts it and carries it away toward the elevator. Appearance (keep exactly): moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V07-08 · C5 11:40 (Veo)
- 인물: CH21 이삿짐센터 직원
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C5). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: a mover in the elevator beside a hand cart carrying the box sealed with bright red tape on top. People must match the attached character reference sheets exactly: moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V07-08-F (플레이트 P-C5 편집))
```
On the hand cart in the elevator, the box sealed with red tape wobbles by itself a little; the mover beside it tilts his head, puzzled. Appearance (keep exactly): moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V07-09 · C1 11:40 (Veo)
- 인물: CH21 이삿짐센터 직원
- 영상 (Veo, 첫 프레임 = P-C1-D)
```
A mover carries the box sealed with red tape out through the glass doors and loads it into the truck; the truck drives away. Appearance (keep exactly): moving company workers in orange and white uniforms with no text or logos, white cotton gloves. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V07-12 · C1 13:10 (Veo)
- 인물: CH01 102호 할머니, CH13 401호 아들, CH02 관리인(낮)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C1-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman, the boy and the caretaker standing together at the mailboxes on the left. People must match the attached character reference sheets exactly: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a Japanese boy about 8 years old with short black hair, wearing a navy sweatshirt and jeans; a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V07-12-F (플레이트 P-C1-D 편집))
```
At the mailboxes, the old woman gives a candy to the boy; the caretaker stands beside them smiling. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a Japanese boy about 8 years old with short black hair, wearing a navy sweatshirt and jeans; a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```


### 사건 8 · 点検業者
- 날짜: 2027/02/26 ~ 02/27 (대표일 02/28) · 카메라: C7, C2, C1 · 시간대: 2/26 11:00, 2/26 11:20, 2/27 01:50, 2/27 14:00
- 수첩 글자는 Veo에 맡기지 말고 후반 합성: 수첩 페이지가 카메라를 향하는 2초 구간에 ST-08-NB1/NB2 이미지를 평면 트래킹으로 얹는다. 두 날 같은 페이지·같은 위치. C7 시계 정상.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C7 | 2/26 11:00 | 2027-02-26 11:00 | 8 | Veo | V08-01-F (플레이트 P-C7-D 편집) | 설비를 지나치고 문패만 봄. 203 응답(문이 열리고 주민 얼굴) → 스티커 없음. 204 무응답(몇 초 대기) → 스티커. 수첩 페이지가 2초간 카메라를 향함(「102」 합성). | (① 설비 무시, ② 스티커 대비, ③ 수첩 「102」) |
| 02 | C2 | 2/26 11:00 | 2027-02-26 11:00 | 8 | 정지 | P-C2-D | 정상 복도. |  |
| 03 | C1 | 2/26 11:00 | 2027-02-26 11:00 | 8 | Veo | P-C1-D | 미끼: 진짜 가스 점검 안내문(다른 날짜·다른 업체). 글자 판독 불필요. | gas_notice |
| 04 | C7 | 2/26 11:20 | 2027-02-26 11:20 | 8 | 정지 | P-C7-D | 정상 복도(203 응답, 204 스티커 그대로). |  |
| 05 | C2 | 2/26 11:20 | 2027-02-26 11:20 | 8 | Veo | V08-05-F (플레이트 P-C2-D 편집) | 3층에서도 같은 대비: 응답 없는 303 → 스티커, 응답한 302 → 없음. 301호는 건드리지 않음. | (①② 3층 대비) |
| 06 | C1 | 2/26 11:20 | 2027-02-26 11:25 | 8 | Veo | P-C1-D | 2인조가 정문으로 나감. A의 안경이 보임. |  |
| 07 | C7 | 2/27 01:50 | 2027-02-27 01:50 | 8 | 정지 | P-C7-N | 정상 복도(밤). |  |
| 08 | C2 | 2/27 01:50 | 2027-02-27 01:50 | 8 | 정지 | P-C2-N | 정상 복도(밤). |  |
| 09 | C1 | 2/27 01:50 | 2027-02-27 01:50 | 8 | Veo | V08-09-F (플레이트 P-C1-N 편집) | 사복의 같은 남자(체형·안경). 길가에서 건물을 바라봄. | night_watch |
| 10 | C7 | 2/27 14:00 | 2027-02-27 14:00 | 8 | Veo | V08-10-F (플레이트 P-C7-D-STICKER 편집) | 사복 + 같은 안경 + 같은 노란 수첩. 같은 페이지가 2초간 카메라를 향함(「102　2:15」 합성). | (③ 수첩 「102 2:15」) |
| 11 | C2 | 2/27 14:00 | 2027-02-27 14:00 | 8 | 정지 | P-C2-D-STICKER | 정상 복도(303 스티커 그대로). |  |
| 12 | C1 | 2/27 14:00 | 2027-02-27 14:05 | 8 | Veo | P-C1-D | 다른 주민 뒤를 따라 오토록 통과. | tailgate |

#### V08-01 · C7 2/26 11:00 (Veo)
- 인물: CH15 가짜 점검업자 A(수첩 담당), CH16 가짜 점검업자 B, CH07 203호 여성
- 메모: Veo 한 번에 안 되면 203 장면과 204 장면을 8초 두 개로 나눠 만들고 이어 붙인다(16초).
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C7-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the two men in light sky-blue jumpsuits and caps in the middle of the corridor walking toward the camera. People must match the attached character reference sheets exactly: a Japanese man in his 40s with short side-parted hair and black thick square-rimmed glasses, wearing a light sky-blue work jumpsuit and a matching light sky-blue cap, holding a small bright yellow notebook; a shorter, heavier Japanese man in his 30s wearing the same light sky-blue work jumpsuit and light sky-blue cap, carrying a clipboard and a sheet of small round silver stickers; a Japanese woman in her 40s with shoulder-length brown hair tied back loosely, wearing a long beige knitted cardigan over a white blouse and gray slacks. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C7-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the two men standing between doors 203 and 204, a small silver sticker beside the 204 plate, man A holding the open yellow notebook. People must match the attached character reference sheets exactly: a Japanese man in his 40s with short side-parted hair and black thick square-rimmed glasses, wearing a light sky-blue work jumpsuit and a matching light sky-blue cap, holding a small bright yellow notebook; a shorter, heavier Japanese man in his 30s wearing the same light sky-blue work jumpsuit and light sky-blue cap, carrying a clipboard and a sheet of small round silver stickers; a Japanese woman in her 40s with shoulder-length brown hair tied back loosely, wearing a long beige knitted cardigan over a white blouse and gray slacks. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V08-01-F (플레이트 P-C7-D 편집), 끝 프레임 = V08-01-L)
```
The two men in light sky-blue jumpsuits walk toward the camera from the elevator end, passing the fire extinguisher box and the smoke detector without looking at them, reading only the door plates. At the nearest door (room 203) man B rings the intercom; the door opens and the woman in the beige cardigan leans out and talks with them briefly; no sticker. At the second door (room 204) man B rings, they wait several seconds, the door stays shut, and man B sticks a small round silver sticker right next to the 204 plate. Man A opens the yellow notebook toward the camera for two seconds. Appearance (keep exactly): a Japanese man in his 40s with short side-parted hair and black thick square-rimmed glasses, wearing a light sky-blue work jumpsuit and a matching light sky-blue cap, holding a small bright yellow notebook; a shorter, heavier Japanese man in his 30s wearing the same light sky-blue work jumpsuit and light sky-blue cap, carrying a clipboard and a sheet of small round silver stickers; a Japanese woman in her 40s with shoulder-length brown hair tied back loosely, wearing a long beige knitted cardigan over a white blouse and gray slacks. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V08-03 · C1 2/26 11:00 (Veo)
- 인물: 없음
- 영상 (Veo, 첫 프레임 = P-C1-D)
```
A resident checks the mailboxes and pulls out a printed gas safety inspection notice that was stuck in several mailboxes, reads it and puts it in her bag. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V08-05 · C2 2/26 11:20 (Veo)
- 인물: CH15 가짜 점검업자 A(수첩 담당), CH16 가짜 점검업자 B, CH10 302호 아버지(낮)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C2-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the two men in light sky-blue jumpsuits in the middle of the corridor near room 303. People must match the attached character reference sheets exactly: a Japanese man in his 40s with short side-parted hair and black thick square-rimmed glasses, wearing a light sky-blue work jumpsuit and a matching light sky-blue cap, holding a small bright yellow notebook; a shorter, heavier Japanese man in his 30s wearing the same light sky-blue work jumpsuit and light sky-blue cap, carrying a clipboard and a sheet of small round silver stickers; a Japanese man in his 60s with thinning gray hair and glasses, wearing a brown knitted cardigan over a white shirt and beige trousers. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V08-05-F (플레이트 P-C2-D 편집))
```
The two men in light sky-blue jumpsuits walk toward the camera from the elevator end, ignoring the fire extinguisher box and smoke detector, reading only the door plates. At the third door (room 303, just past the fire extinguisher box) man B rings, they wait, the door stays shut, and he sticks a small silver sticker next to the plate. At the second door (room 302) man B rings; the door opens and the older man in a brown cardigan answers briefly; no sticker. They turn back toward the elevator. Appearance (keep exactly): a Japanese man in his 40s with short side-parted hair and black thick square-rimmed glasses, wearing a light sky-blue work jumpsuit and a matching light sky-blue cap, holding a small bright yellow notebook; a shorter, heavier Japanese man in his 30s wearing the same light sky-blue work jumpsuit and light sky-blue cap, carrying a clipboard and a sheet of small round silver stickers; a Japanese man in his 60s with thinning gray hair and glasses, wearing a brown knitted cardigan over a white shirt and beige trousers. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V08-06 · C1 2/26 11:20 (Veo)
- 인물: CH15 가짜 점검업자 A(수첩 담당), CH16 가짜 점검업자 B
- 영상 (Veo, 첫 프레임 = P-C1-D)
```
The two men in light sky-blue jumpsuits come from the elevator, cross the lobby and leave through the glass doors. Appearance (keep exactly): a Japanese man in his 40s with short side-parted hair and black thick square-rimmed glasses, wearing a light sky-blue work jumpsuit and a matching light sky-blue cap, holding a small bright yellow notebook; a shorter, heavier Japanese man in his 30s wearing the same light sky-blue work jumpsuit and light sky-blue cap, carrying a clipboard and a sheet of small round silver stickers. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V08-09 · C1 2/27 01:50 (Veo)
- 인물: CH15 가짜 점검업자 A(수첩 담당)(사복)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C1-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: man A in a black down jacket standing on the roadside beyond the glass doors, looking up at the building. People must match the attached character reference sheets exactly: man A in plain clothes: a Japanese man in his 40s with short side-parted hair and the same black thick square-rimmed glasses, wearing a black down jacket and dark jeans, no cap, holding the same small bright yellow notebook. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V08-09-F (플레이트 P-C1-N 편집))
```
Outside the glass doors, on the dark roadside, man A in plain clothes (black down jacket, glasses) stands still with his hands in his pockets, looking up at the building for a long time. Appearance (keep exactly): man A in plain clothes: a Japanese man in his 40s with short side-parted hair and the same black thick square-rimmed glasses, wearing a black down jacket and dark jeans, no cap, holding the same small bright yellow notebook. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V08-10 · C7 2/27 14:00 (Veo)
- 인물: CH15 가짜 점검업자 A(수첩 담당)(사복)
- 메모: P-C7-D-STICKER = P-C7-D + 204 문패 옆 은색 스티커.
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C7-D-STICKER). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: man A in a black down jacket in the middle of the corridor walking toward the camera. People must match the attached character reference sheets exactly: man A in plain clothes: a Japanese man in his 40s with short side-parted hair and the same black thick square-rimmed glasses, wearing a black down jacket and dark jeans, no cap, holding the same small bright yellow notebook. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V08-10-F (플레이트 P-C7-D-STICKER 편집))
```
Man A in plain clothes walks alone toward the camera from the elevator end, stops at room 204, looks at the silver sticker beside the plate, then opens the yellow notebook to the same page and holds it toward the camera for two seconds, writes something, and walks away. Appearance (keep exactly): man A in plain clothes: a Japanese man in his 40s with short side-parted hair and the same black thick square-rimmed glasses, wearing a black down jacket and dark jeans, no cap, holding the same small bright yellow notebook. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V08-12 · C1 2/27 14:00 (Veo)
- 인물: CH15 가짜 점검업자 A(수첩 담당)(사복)
- 영상 (Veo, 첫 프레임 = P-C1-D)
```
A resident opens the auto-lock glass door with a key and walks in; man A in plain clothes follows closely behind and slips through before the door closes, then heads for the elevator. Appearance (keep exactly): man A in plain clothes: a Japanese man in his 40s with short side-parted hair and the same black thick square-rimmed glasses, wearing a black down jacket and dark jeans, no cap, holding the same small bright yellow notebook. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```


### 사건 9 · 消えた4分間
- 날짜: 2027/03/04 (기록 2/22), 대표일 03/07 · 카메라: C1(3/4), C9(3/4), 記録 2/22 · 시간대: 02:13, 02:16, 02:41, 10:00
- 점프·검은 화면·화면 시계는 게임이 그림(time_jump). 영상은 연속으로 만든다. 3/4 밤: 비 온 뒤 젖은 길, 처마에 묵은 눈 약간, 눈 안 내림.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C1 | 02:13 | 2027-03-04 02:13:46 | 18 | 편집 | P-C1-N0304 | 0~11초: 관리인이 「管理人室 ←」 쪽 왼쪽 밖으로 나감. 12~18초: 빈 로비. 게임이 12초에 02:13:58→02:18:02 점프. | cr_enters (0~11s) / gap_0304 (12~18s) |
| 02 | C9 | 02:13 | 2027-03-04 02:13:46 | 18 | 정지 | P-C9-N | 빈 정류장. |  |
| 03 | 記録2/22 | 02:13 | 2027-02-22 02:14:01 | 12 | 정지 | P-C1-N | 빈 로비 12초. 게임이 6초에 02:14:07→02:18:10 점프, 화면 날짜 2027/02/22. | gap_0222 |
| 04 | C1 | 02:16 | 2027-03-04 02:16 | 8 | 게임 | — | 「録画なし」 검은 화면(영상 불필요). |  |
| 05 | C9 | 02:16 | 2027-03-04 02:16 | 8 | Veo | P-C9-N | 빨간 모자·지팡이의 작은 사람이 정류장 벤치에. 회색 작업복이 거리를 두고 자판기 그늘에. 하늘색 작업복 2인조는 없음. 원경이라도 빨강이 보여야 함. | red_cap_bus, watcher |
| 06 | 記録2/22 | 02:16 | 2027-02-22 02:16 | 8 | 게임 | — | 「録画なし」. |  |
| 07 | C1 | 02:41 | 2027-03-04 02:41 | 8 | 후반 | P-C1-N0304 | 미끼: 사람 없이 센서 조명 켜짐. | snow_light |
| 08 | C9 | 02:41 | 2027-03-04 02:41 | 8 | Veo | V09-08-F (플레이트 P-C9-N 편집) | 두 사람이 함께 오른쪽 끝 골목 입구로(정문 쪽이 아님). | alley_two |
| 09 | 記録2/22 | 02:41 | 2027-02-22 02:41 | 8 | 정지 | P-C1-N | 빈 로비. |  |
| 10 | C1 | 10:00 | 2027-03-04 10:00 | 8 | Veo | V09-10-F (플레이트 P-C1-D 편집) | 「102」 우편함 라벨과 「管理人」 완장이 휴대폰에서 읽힘. 빨간 모자·지팡이. 열쇠 꾸러미. | mailbox_102, armband |
| 11 | C9 | 10:00 | 2027-03-04 10:00 | 8 | 정지 | P-C9-D | 낮의 정류장. |  |
| 12 | 記録2/22 | 10:00 | 2027-02-22 10:00 | 8 | 정지 | P-C1-D | 낮의 로비. |  |

#### V09-01 · C1 02:13 (편집)
- 인물: CH02 관리인(밤)
- 메모: 편집: Veo 8초(관리인 통과, 7초까지 화면 밖으로) + 같은 플레이트 정지 10초를 이어 18초. 관리인은 8초 이전에 화면을 벗어나야 함.
- 영상 (Veo, 첫 프레임 = P-C1-N0304)
```
The caretaker (no armband at night) walks in from the elevator side, crosses the lobby without hurrying and goes out of frame at the left edge toward the 管理人室 sign. Appearance (keep exactly): a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, no armband. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V09-05 · C9 02:16 (Veo)
- 인물: CH01 102호 할머니, CH02 관리인(밤)
- 메모: 사건 10의 「記録 3/4 02:16」로 그대로 재사용.
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C9-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman sitting on the bus shelter bench, the man in gray standing in the shadow of the vending machine several meters away. People must match the attached character reference sheets exactly: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, no armband. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C9-N, 끝 프레임 = V09-05-L)
```
The old woman with the red beanie and cane comes out of the building's entrance at the lower left, slowly crosses the street and sits down on the bench under the bus shelter. A little later the tall thin man in the gray work jacket appears from the right and stops in the dark shadow beside the vending machine, keeping his distance, watching her, not approaching. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, no armband. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V09-07 · C1 02:41 (후반)
- 인물: 없음
- 후반 효과
```
(후반 효과) Nobody in the lobby. Outside, a small lump of old snow slides off the edge of the entrance canopy and the motion-sensor light outside turns on.
```

#### V09-08 · C9 02:41 (Veo)
- 인물: CH01 102호 할머니, CH02 관리인(밤)
- 메모: 사건 10의 「記録 3/4 02:41」로 재사용.
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C9-N). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman sitting on the bench, the man in gray standing in the shadow of the vending machine. People must match the attached character reference sheets exactly: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, no armband. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V09-08-F (플레이트 P-C9-N 편집))
```
The old woman with the red beanie gets up from the bench; the man in the gray work jacket walks over, and the two cross the street together slowly side by side and turn into the narrow alley at the right edge of the frame, disappearing. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, no armband. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V09-10 · C1 10:00 (Veo)
- 인물: CH01 102호 할머니, CH02 관리인(낮)
- 메모: 글자는 첫 프레임(이미지 모델)에서 만들고 Veo는 작은 움직임만. 글자가 뭉개지면 완장은 ST-09-ARMBAND 정지 이미지를 단서 카드로 쓰는 대신 확대 크롭으로 대응.
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C1-D). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman standing at the mailbox labeled 102 (label readable), the caretaker beside her at the glass notice board holding his ring of keys, the white armband with the black kanji 管理人 on his left arm facing the camera. People must match the attached character reference sheets exactly: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V09-10-F (플레이트 P-C1-D 편집))
```
The old woman opens the mailbox labeled 102 and takes out her mail. Beside her, the caretaker with the white 管理人 armband unlocks the glass notice board with his ring of keys and pins up a new notice. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a tall, thin Japanese man in his 60s with short gray hair, wearing a plain gray work jacket and matching gray work trousers, a large ring of many keys hanging from the right side of his belt, black work shoes, with a white armband on his left upper arm bearing the black kanji 管理人. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```


### 사건 10 · 赤い帽子
- 날짜: 2027/03/14 새벽 (관리인 입원 다음 날) · 카메라: C1, C9, C5, C2 + 記録 3/4 · 시간대: 02:14〜, 02:46〜, 02:51〜02:55 (記録 3/4: 02:16, 02:41)
- 가벼운 늦은 눈이 내리다 그침. 바깥 장면은 눈, 실내 장면은 사람 어깨·모자에 눈. 102호의 빨간 모자와 301호가 둘러 준 짙은 남색 목도리의 대비가 핵심.

| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |
|---|---|---|---|---|---|---|---|---|
| 01 | C1 | 02:14〜 | 2027-03-14 02:14:00 | 8 | Veo | V10-01-F (플레이트 P-C1-SNOW 편집) | 빨간 모자·지팡이로 정문을 나감. 공백 없음. | goes_out |
| 02 | C9 | 02:14〜 | 2027-03-14 02:15:00 | 8 | Veo | P-C9-SNOW | 눈 속 정류장 벤치. 자판기 그늘이 비어 있음(관리인 없음). | bench_snow, no_watcher |
| 03 | C5 | 02:14〜 | 2027-03-14 02:14:00 | 8 | 정지 | P-C5 | 빈 엘리베이터. |  |
| 04 | C2 | 02:14〜 | 2027-03-14 02:14:00 | 8 | 정지 | P-C2-SNOW | 조용한 3층 복도, 난간 너머 눈. |  |
| 05 | C1 | 02:46〜 | 2027-03-14 02:46:00 | 8 | Veo | V10-05-F (플레이트 P-C1-SNOW 편집) | 혼자 밀어도 열리지 않음 → 인터폰 앞에서 망설이다 돌아섬. | door_shut |
| 06 | C9 | 02:46〜 | 2027-03-14 02:47:00 | 8 | Veo | V10-06-F (플레이트 P-C9-SNOW 편집) | 정류장으로 돌아와 앉음. 미끼: 벤치 끝 취객이 떠남. | back_bench, drunk_leaves |
| 07 | C5 | 02:46〜 | 2027-03-14 02:46:00 | 8 | 정지 | P-C5 | 빈 엘리베이터. |  |
| 08 | C2 | 02:46〜 | 2027-03-14 02:46:00 | 8 | 정지 | P-C2-SNOW | 조용한 3층 복도. |  |
| 09 | C1 | 02:51〜02:55 | 2027-03-14 02:53:00 | 8 | Veo | V10-09-F (플레이트 P-C1-SNOW 편집) | 동행 여성이 열쇠로 엶. 관리인실 호출 버튼을 눌러도 응답 없음. 빨간 모자 + 남색 목도리. | key_opens, no_answer |
| 10 | C9 | 02:51〜02:55 | 2027-03-14 02:51:00 | 8 | Veo | V10-10-F (플레이트 P-C9-SNOW 편집) | 택시 → 정류장의 102호에게 다가가 짙은 남색 목도리를 둘러 줌. 대사 없이 관계가 보이는 장면. | scarf |
| 11 | C5 | 02:51〜02:55 | 2027-03-14 02:54:00 | 8 | Veo | V10-11-F (플레이트 P-C5-F3 편집) | 층 표시 「3」 + 빨간 모자·남색 목도리의 두 사람. | to_3f |
| 12 | C2 | 02:51〜02:55 | 2027-03-14 02:55:00 | 8 | Veo | V10-12-F (플레이트 P-C2-SNOW 편집) | 가장 가까운 왼쪽 문(문패 「301」)으로 들어감. | door_301 |
| 13 | 記録3/4 | 02:16 | 2027-03-04 02:16 | 8 | 재사용 | case09/05 | 사건 9 클립 05와 같은 파일. | rec_bench |
| 14 | 記録3/4 | 02:41 | 2027-03-04 02:41 | 8 | 재사용 | case09/08 | 사건 9 클립 08과 같은 파일. | rec_alley |
| E1 | C9 | 에필로그(선택) | 2027-03-28 02:30 | 8 | Veo | P-C9-SPRING | 마지막 장면: 세 사람이 마지막 버스를 배웅하고 정문으로 함께 돌아옴. 엔딩 마지막 문장 앞에 사용. |  |

#### V10-01 · C1 02:14〜 (Veo)
- 인물: CH01 102호 할머니
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C1-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman entering from the right near the elevator. People must match the attached character reference sheets exactly: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V10-01-F (플레이트 P-C1-SNOW 편집))
```
The old woman with the red beanie and cane walks slowly from the right side past the elevator, crosses the lobby and pushes out through the glass doors into the falling snow. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V10-02 · C9 02:14〜 (Veo)
- 인물: CH01 102호 할머니
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C9-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman sitting alone on the bench under the snowy bus shelter, the shadow by the vending machine empty. People must match the attached character reference sheets exactly: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = P-C9-SNOW, 끝 프레임 = V10-02-L)
```
In the light falling snow, the old woman comes out of the entrance at the lower left, crosses the street slowly with her cane and sits on the bus shelter bench. Nobody stands by the vending machine. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V10-05 · C1 02:46〜 (Veo)
- 인물: CH01 102호 할머니
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C1-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman standing outside the glass doors in the falling snow, hand on the door. People must match the attached character reference sheets exactly: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V10-05-F (플레이트 P-C1-SNOW 편집))
```
Outside the glass doors in the snow, the old woman pushes on the door; it does not open. She pushes again, then stands in front of the outside intercom panel, hesitating, lifts her hand toward the buttons, lowers it, and turns away into the snow. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V10-06 · C9 02:46〜 (Veo)
- 인물: CH01 102호 할머니
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C9-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman at the building entrance at the lower left in the snow; a man in a dark coat dozing at the far end of the bus shelter bench. People must match the attached character reference sheets exactly: a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V10-06-F (플레이트 P-C9-SNOW 편집))
```
The old woman walks back across the snowy street to the bus shelter and sits down. A man in a dark coat who was dozing at the far end of the bench gets up unsteadily and walks off to the left. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V10-09 · C1 02:51〜02:55 (Veo)
- 인물: CH03 301호 주민(여성)(목도리를 준 뒤), CH01 102호 할머니(남색 목도리)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C1-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the two women standing outside the glass doors in the snow, the younger one with a key at the outside panel; the old woman wearing the dark navy scarf under her red beanie. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand, with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V10-09-F (플레이트 P-C1-SNOW 편집))
```
Outside the glass doors, the woman in the light gray coat holds the old woman's arm; she unlocks the auto-lock with her key at the outside panel and the doors open. They come in, snow on their shoulders. The younger woman goes to the small 管理人室 call button by the sign on the left and presses it, waits, presses again; no answer. They walk together to the elevator on the right. Appearance (keep exactly): a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand, with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V10-10 · C9 02:51〜02:55 (Veo)
- 인물: CH03 301호 주민(여성)(사건10), CH01 102호 할머니
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C9-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the old woman sitting alone on the snowy bench. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat, a long dark navy knitted scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C9-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the two women standing together at the bus shelter, the dark navy scarf wrapped around the old woman's neck under the red beanie. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat, a long dark navy knitted scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V10-10-F (플레이트 P-C9-SNOW 편집), 끝 프레임 = V10-10-L)
```
A black taxi with its roof light on stops on the far side by the bus shelter. The woman in the light gray coat gets out, notices the old woman on the bench, walks over and crouches in front of her, then unwinds her own long dark navy scarf and wraps it gently around the old woman's neck under the red beanie. She helps her stand. Appearance (keep exactly): a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat, a long dark navy knitted scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V10-11 · C5 02:51〜02:55 (Veo)
- 인물: CH03 301호 주민(여성)(목도리를 준 뒤), CH01 102호 할머니(남색 목도리)
- 메모: 「3」이 뭉개지면 P-C5-F3의 표시부를 영상 위에 합성.
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C5-F3). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the two women standing in the elevator facing the door, the floor indicator above the door showing 3, red beanie and dark navy scarf clearly visible, melting snow on their shoulders. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand, with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V10-11-F (플레이트 P-C5-F3 편집))
```
The two women ride the elevator, the younger one supporting the old woman's arm. The floor indicator shows 3, the doors open, and they step out together. Appearance (keep exactly): a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand, with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V10-12 · C2 02:51〜02:55 (Veo)
- 인물: CH03 301호 주민(여성)(목도리를 준 뒤), CH01 102호 할머니(남색 목도리)
- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)
```
Edit image 1 (plate P-C2-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the two women walking toward the camera from the elevator end, red beanie and dark navy scarf visible. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand, with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 끝 프레임 (이미지 편집)
```
Edit image 1 (plate P-C2-SNOW). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. Add only: the door of room 301 (nearest door on the left, plate 301 readable) closing, the corridor empty. People must match the attached character reference sheets exactly: a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand, with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders. Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.
```
- 영상 (Veo, 첫 프레임 = V10-12-F (플레이트 P-C2-SNOW 편집), 끝 프레임 = V10-12-L)
```
The two women walk slowly toward the camera from the elevator at the far end, the younger one supporting the old woman, and stop at the large nearest door on the left (room 301, plate clearly visible). The younger woman unlocks it and they go inside together. The door closes. Appearance (keep exactly): a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand, with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```

#### V10-E1 · C9 에필로그(선택) (Veo)
- 인물: CH01 102호 할머니, CH03 301호 주민(여성)(사건10), CH09 205호 남성(흡연자)
- 메모: 에필로그는 지금 텍스트만 쓰므로 선택 사항. 쓰면 엔딩 화면 배경으로 좋음.
- 영상 (Veo, 첫 프레임 = P-C9-SPRING)
```
On a calm night with no snow, a bus passes and drives away. At the bus shelter, the old woman with the red beanie, the woman in the light gray coat and the man in the navy blouson stand watching it go, then cross the street together slowly and walk into the building's front entrance at the lower left. Appearance (keep exactly): a small, slightly hunched Japanese woman in her 80s, short white hair under a bright red knit beanie, knee-length beige wool coat, dark gray slacks, black walking shoes, walking slowly with a plain black wooden cane in her right hand; a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat, a long dark navy knitted scarf, black trousers, clean white sneakers and a small black leather crossbody bag; a Japanese man in his 40s with light stubble, wearing a navy blue zip-up blouson jacket and gray trousers, holding a small silver pocket ashtray. Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.
```


## 6. 단서 확대 정지 이미지

v7 원칙: 단서 카드의 확대 이미지는 영상에 있던 것을 읽기 쉽게 보여 주는 것이지 새 정보를 그려 넣는 것이 아니다. 그래서 수첩은 **이미지를 먼저 만들고 그 이미지를 영상에 합성**하는 순서로 한다(영상과 카드가 반드시 일치).

### ST-08-NB1 · 수첩 확대 · 2/26(「102」만) (필수)
- 원본 위치: 사건 8 클립 01의 수첩이 카메라를 향한 프레임
- 「102」만. 이 이미지를 사건 8 클립 01의 수첩 페이지에 합성.
```
Close-up of a small bright yellow A6 notebook held open in a man's hand, seen slightly from above. On the right-hand page, near the upper left, the number 102 is handwritten in black ballpoint pen. Nothing else is written on either page; faint ruled lines only. Slightly grainy, soft focus at the edges, as if enlarged and enhanced from security camera footage. No other text.
```

### ST-08-NB2 · 수첩 확대 · 2/27(「102　2:15」) (필수)
- 원본 위치: ST-08-NB1을 편집
- 같은 페이지·같은 위치·같은 필체(v7 사건 8). 반드시 NB1을 편집해서 만든다.
```
Edit image 1 (ST-08-NB1). Keep the notebook, page, hand, angle, lighting and the handwritten 102 exactly the same. Add, in the same handwriting and the same black ballpoint pen, the time 2:15 written just to the right of 102 on the same line. Nothing else changes.
```

### ST-08-STICKER · 스티커 확대 (선택)
- 원본 위치: 사건 8 클립 01 끝 프레임
- 단서 카드가 영상 프레임으로 읽히면 불필요.
```
Close-up of a gray apartment door frame with a small room-number plate reading 204 and a small round plain silver sticker stuck right next to it. Slightly grainy, as if enlarged from security camera footage.
```

### ST-09-MAILBOX · 「102」 우편함 확대 (백업)
- 원본 위치: 사건 9 클립 10
- 영상 프레임에서 안 읽힐 때만. 영상의 라벨과 같은 모양이어야 함(새 정보 금지).
```
Close-up of a metal apartment mailbox door with a white label showing the black number 102, an elderly woman's hand in a beige coat sleeve opening it. Slightly grainy, as if enlarged from security camera footage.
```

### ST-09-ARMBAND · 「管理人」 완장 확대 (백업)
- 원본 위치: 사건 9 클립 10
- 영상 프레임에서 안 읽힐 때만.
```
Close-up of the upper arm of a man in a plain gray work jacket wearing a white cloth armband with the black kanji 管理人; a large ring of keys in his hand. Slightly grainy, as if enlarged from security camera footage.
```

### ST-10-PLATE301 · 문패 「301」 확대 (백업)
- 원본 위치: 사건 10 클립 12
- 영상 프레임에서 안 읽힐 때만.
```
Close-up of a gray steel apartment door with a small room-number plate reading 301, a little snow melting on the floor in front of it. Slightly grainy, as if enlarged from security camera footage.
```

### ST-10-FLOOR3 · 층 표시 「3」 확대 (백업)
- 원본 위치: 사건 10 클립 11
- 영상 프레임에서 안 읽힐 때만.
```
Close-up of a small elevator floor indicator above stainless doors showing the number 3 in orange LED digits. Slightly grainy, as if enlarged from security camera footage.
```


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
