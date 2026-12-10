# Case 6 「届かない置き配」 촬영 목록과 Veo 프롬프트

날짜: 2027/01/10(일) 낮. case.json `"daytime": true` (오전 시간대도 당일). 시간대 4개: 10:30, 12:00, 13:20, 16:00.
카메라: C1(1층 현관, 키프레임 case01/C1), C5(엘리베이터 안, 키프레임 case02/C5), C2(3층 외부 복도, 키프레임 case01/C2).
키프레임은 `assets/keyframes/case06/`에 복사해 두었다. 키프레임은 밤 장면이므로 Veo 프롬프트에서 낮으로 바꾼다(사건 4의 08처럼). Veo 클립 9개, 정지 클립 3개(04, 05, 10, 이미 커밋).

복도 카메라는 01호 쪽에서 05호·엘리베이터 쪽을 본다. 왼쪽 문이 가까운 쪽부터 301, 302, 303, 304, 305호. 305호는 맨 안쪽(엘리베이터 바로 앞), 303호는 가운데, 302호는 앞에서 두 번째.

등장인물 모습:
- 303호 여성: 30대, 겨자색(머스터드) 코트, 캔버스 토트백, 스마트폰
- 택배기사 A: 파란 제복과 모자 / 택배기사 B: 초록 제복(사건 4의 진짜 택배기사와 같은 회사) / 택배기사 C(미끼): 회색 제복
- 관리인: 60대 남성, 연회색 작업복, 허리에 열쇠 꾸러미(사건 4와 같은 사람)
- 102호 할머니: 80대, 빨간 털모자, 베이지 코트, 지팡이 (시즌 내내 같은 모습)
- 생수 상자: 2L 페트병 6개들이 골판지 상자, 파란 물방울 그림. A와 B가 나르는 상자는 똑같이 생겼다.

| 클립 | 카메라 | 시간 | 방식 | 장면 | 단서 |
|---|---|---|---|---|---|
| 01 | C1 | 10:30 | Veo | 우편함 앞에서 관리인과 빨간 털모자 할머니가 웃으며 이야기 | (시즌 복선, 단서 없음) |
| 02 | C5 | 10:30 | Veo | 파란 제복 택배기사가 생수 상자를 안고 엘리베이터 안 | 생수 상자 |
| 03 | C2 | 10:30 | Veo | 파란 제복이 맨 안쪽 왼쪽 문(305) 앞에 상자를 두고 사진, 돌아감 | 305호 앞 |
| 04 | C1 | 12:00 | 정지(day) | 낮의 빈 현관 | |
| 05 | C5 | 12:00 | 정지(day) | 빈 엘리베이터 | |
| 06 | C2 | 12:00 | Veo | 회색 제복이 두 번째 문(302)에 작은 짐, 돌아가며 안쪽 상자를 힐끗 | 미끼 |
| 07 | C1 | 13:20 | Veo | 겨자색 코트 여성이 스마트폰을 보며 들어와 엘리베이터로 | 13:20 귀가 |
| 08 | C5 | 13:20 | Veo | 같은 여성이 엘리베이터 안에서 스마트폰을 몇 번이고 확인 | 스마트폰 |
| 09 | C2 | 13:20 | Veo | 여성이 안쪽에서 와 305 앞 상자 발견, 폰 보고 끄덕, 상자 들고 가운데 문(303)으로 | 가져감 |
| 10 | C1 | 16:00 | 정지(day) | 낮의 빈 현관 | |
| 11 | C5 | 16:00 | Veo | 초록 제복 택배기사가 똑같은 생수 상자를 안고 엘리베이터 안 | 또 하나의 상자 |
| 12 | C2 | 16:00 | Veo | 초록 제복이 가운데 문(303) 앞에 상자를 두고 사진, 돌아감 | 303호 앞 |

## Veo 프롬프트 (각 프롬프트마다 해당 키프레임을 다시 첨부)

공통 끝 문장: `Fixed security camera, the camera does not move. Keep the exact framing of the attached image. Do not add any text, timestamp or captions on screen.`
낮 장면 공통 앞 문장: `Daytime, bright natural winter light through the glass, all ceiling lights off.` (엘리베이터는 `Daytime, the elevator's normal interior light.`)

- **01 (C1):** 낮 문장 + An older building manager in a light gray work jacket with a bunch of keys on his belt stands by the mailboxes on the left, chatting and laughing with a small elderly woman in a red knit cap and a beige coat who leans on a walking cane. She pats his arm, both laugh. + 공통 문장
- **02 (C5):** 엘리베이터 낮 문장 + A delivery worker in a plain blue uniform and cap stands in the elevator holding a cardboard case of six 2-liter water bottles with a blue water-drop print, checking a handheld delivery device. + 공통 문장
- **03 (C2):** 낮 문장 + A delivery worker in a plain blue uniform walks to the last door on the left at the far end of the corridor near the elevator, sets down a cardboard case of 2-liter water bottles with a blue water-drop print in front of it, takes a photo of it with a phone, and walks away toward the elevator. + 공통 문장
- **06 (C2):** 낮 문장 + A delivery worker in a plain gray uniform hands a small parcel at the second door on the left, the door closes, and on the way back toward the far end he glances for a moment at a cardboard box sitting in front of the last door, then keeps walking. + 공통 문장
- **07 (C1):** 낮 문장 + A woman in her thirties in a mustard-yellow coat with a canvas tote bag walks in through the glass entrance door looking at her phone, frowns slightly, and walks to the elevator on the right. + 공통 문장
- **08 (C5):** 엘리베이터 낮 문장 + A woman in her thirties in a mustard-yellow coat with a canvas tote bag stands in the elevator, scrolling and re-checking her phone screen several times. + 공통 문장
- **09 (C2):** 낮 문장 + A woman in a mustard-yellow coat walks along the corridor from the far end near the elevator, stops at a cardboard case of water bottles in front of the last door, looks at her phone, nods, picks up the box, and carries it to the third door on the left and goes inside. + 공통 문장
- **11 (C5):** 엘리베이터 낮 문장 + A delivery worker in a plain green uniform and cap stands in the elevator holding a cardboard case of six 2-liter water bottles with a blue water-drop print. + 공통 문장
- **12 (C2):** 낮 문장 + A delivery worker in a plain green uniform walks along the corridor from the far end, sets down a cardboard case of 2-liter water bottles with a blue water-drop print in front of the third door on the left, takes a photo with a phone, and walks back toward the elevator. + 공통 문장
