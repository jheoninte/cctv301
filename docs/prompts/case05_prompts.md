# Case 5 「真夜中の足音」 촬영 목록과 Veo 프롬프트

날짜: 2027/01/02 밤 ~ 01/03 새벽. 시간대 4개: 19:00, 01:05, 01:09, 02:12.
카메라: C1(1층 현관, 키프레임 case01/C1), C7(2층 외부 복도, 키프레임 case03/C7), C2(3층 외부 복도, 키프레임 case01/C2).
키프레임은 `assets/keyframes/case05/`에 복사해 두었다. Veo 클립 9개, 정지 클립 3개(이미 만들어 커밋함).

복도 카메라는 01호 쪽(계단 쪽)에서 05호·엘리베이터 쪽을 본다. 왼쪽 문이 가까운 쪽부터 01, 02, 03, 04, 05호.
그래서 203호 = 왼쪽 세 번째 문, 204호 = 왼쪽 네 번째 문, 302호 = 왼쪽 네 번째 문. 엘리베이터는 복도 맨 안쪽.

등장인물 모습 (사건 6 이후에도 같은 모습으로):
- 204호 남성: 30대, 짙은 회색 롱코트, 검은 백팩
- 302호 남성: 20대, 운동복(검은 트레이닝 바지, 회색 티셔츠), 목에 흰 수건
- 203호 여성: 40대, 베이지 카디건(사건 3과 같은 사람)
- 205호 남성: 남색 점퍼, 흡연자(사건 3과 같은 사람)

| 클립 | 카메라 | 시간 | 방식 | 장면 | 단서 |
|---|---|---|---|---|---|
| 01 | C1 | 19:00 | Veo | 배달원 둘이 달리는 사람 그림이 있는 큰 상자를 들고 들어와 엘리베이터로 | 큰 짐 |
| 02 | C7 | 19:00 | Veo | 코트 남성이 왼쪽 네 번째 문(204)에서 나와 잠그고 안쪽 엘리베이터로 | 외출 |
| 03 | C2 | 19:00 | Veo | 배달원 둘이 큰 상자를 왼쪽 네 번째 문(302)으로 들이고, 젊은 남성이 서명 | 302호의 짐 |
| 04 | C1 | 01:05 | Veo | 남색 점퍼 남성이 담뱃갑을 들고 엘리베이터에서 내려 밖으로 (미끼) | |
| 05 | C7 | 01:05 | Veo | 왼쪽 세 번째 문(203)이 열리고 여성이 천장을 올려다보며 얼굴을 찡그린다 | 올려다봄 |
| 06 | C2 | 01:05 | Veo | 사람 없음. 왼쪽 네 번째 문 옆에 접은 큰 골판지 상자가 세워져 있다 | 접힌 상자 |
| 07 | C1 | 01:09 | Veo | 코트 남성이 밖에서 열쇠로 오토록을 열고 들어와 엘리베이터로 | 01:09 귀가 |
| 08 | C7 | 01:09 | Veo | 코트 남성이 안쪽(엘리베이터)에서 걸어와 왼쪽 네 번째 문으로 들어간다 | 204호로 |
| 09 | C2 | 01:09 | Veo | 운동복 젊은 남성이 왼쪽 네 번째 문에서 나와 땀을 닦고 심호흡 후 들어간다 | 땀범벅 |
| 10 | C1 | 02:12 | 정지 | 빈 현관. 게임이 화면 시계를 02:13:59 → 02:18:00으로 건너뛰게 그린다 | (복선) |
| 11 | C7 | 02:12 | 정지 | 빈 2층 복도 | |
| 12 | C2 | 02:12 | 정지 | 빈 3층 복도 | |

C7의 화면 시계는 게임이 7분 늦게 그린다(case.json `clock_offset`). 영상에는 시계를 넣지 않는다.

## Veo 프롬프트 (각 프롬프트마다 해당 키프레임을 다시 첨부)

공통 끝 문장: `Fixed security camera, the camera does not move. Keep the exact framing of the attached image. Do not add any text, timestamp or captions on screen.`

- **01 (C1 키프레임):** Night. Two delivery workers in plain dark blue uniforms carry a very large flat cardboard box between them through the glass entrance door. The side of the box shows a simple printed picture of a person running on a treadmill. They walk carefully across the lobby to the elevator on the right. + 공통 문장
- **02 (C7 키프레임):** Night. The fourth door on the left side of the corridor opens. A man in his thirties wearing a long dark gray coat and a black backpack steps out, locks the door with a key, and walks away down the corridor toward the far end. + 공통 문장
- **03 (C2 키프레임):** Night. Two delivery workers in plain dark blue uniforms carry a very large flat cardboard box with a printed picture of a person running on a treadmill along the corridor and stop at the fourth door on the left. A young man in a gray T-shirt opens the door, signs a slip on a small clipboard, and they slide the box inside. + 공통 문장
- **04 (C1 키프레임):** Night. The elevator door on the right opens. A middle-aged man in a navy blue zip-up jacket steps out holding a pack of cigarettes and a lighter, walks across the lobby and goes out through the glass entrance door. + 공통 문장
- **05 (C7 키프레임):** Night, quiet. The third door on the left side of the corridor opens halfway. A woman in her forties in a beige cardigan leans out, looks up at the ceiling with an annoyed frown, glances at the dark door next to hers, and closes her door again. + 공통 문장
- **06 (C2 키프레임):** Night, nobody in the corridor. A large flattened cardboard box with a printed picture of a person running on a treadmill leans against the wall next to the fourth door on the left. Very slight movement only: the ceiling lights hum, a moth flutters near a light. + 공통 문장
- **07 (C1 키프레임):** Night. A man in his thirties in a long dark gray coat and a black backpack walks up to the glass entrance door from outside, uses a key on the key panel, the door opens, and he walks across the lobby to the elevator on the right. + 공통 문장
- **08 (C7 키프레임):** Night. A man in his thirties in a long dark gray coat and a black backpack walks toward the camera from the far end of the corridor, stops at the fourth door on the left, unlocks it, and goes inside. The door closes. + 공통 문장
- **09 (C2 키프레임):** Night. The fourth door on the left side of the corridor opens. A young man in a gray T-shirt and black track pants, a white towel around his neck, steps out breathing hard, wipes the sweat from his face with the towel, takes a few deep breaths of the cold air, and goes back inside. + 공통 문장

## 단서 구간

실제 영상이 들어오면 `anomalies`의 start/end를 행동이 보이는 구간으로 좁힌다.
