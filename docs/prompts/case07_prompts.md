# Case 7 「401号室の猫」 촬영 목록과 Veo 프롬프트

날짜: 2027/01/17(일) 낮, `"daytime": true`. 시간대 09:30, 11:00, 11:40, 13:10.
카메라: C8(4층 외부 복도, 새 키프레임 필요, 에셋 스레드가 제작 중), C5(엘리베이터, case02/C5), C1(1층 현관, case01/C1).
C8 키프레임이 들어오면 `assets/keyframes/case07/C8.jpg`로 넣고 `python tools/make_static_clips.py case07 --only=10`.
Veo 클립 9개(01-04, 06-09, 12). 정지 클립 05, 11은 커밋됨, 10은 C8 키프레임 대기.

C8은 C2·C7과 같은 구도: 01호 쪽에서 05호·엘리베이터 쪽을 본다. 왼쪽 가장 가까운 문 = 401, 두 번째 = 402.

등장인물 모습:
- 401호 남자아이: 초등학생, 노란 후드티 / 모모: 작은 삼색(흰·검정·주황) 고양이 / 미끼 고양이: 검은 고양이
- 이삿짐센터 직원: 초록 작업복과 캡(2~3명), 접이식 카트
- 문제의 상자: 중간 크기 골판지 상자, 빨간 테이프로 봉함
- 102호 할머니: 빨간 털모자, 베이지 코트, 지팡이 / 관리인: 연회색 작업복

| 클립 | 카메라 | 시간 | 방식 | 장면 | 단서 |
|---|---|---|---|---|---|
| 01 | C8 | 09:30 | Veo | 402에서 상자 반출, 401 문틈으로 아이가 구경하다 문을 조금 연 채 들어감 | 열린 문 |
| 02 | C5 | 09:30 | Veo | 이삿짐 직원이 카트에 상자를 싣고 엘리베이터 | 이삿짐센터 |
| 03 | C1 | 09:30 | Veo | 유리문 밖 트럭, 직원들이 상자를 내감 | 트럭 |
| 04 | C8 | 11:00 | Veo | 조금 열린 401에서 삼색 고양이가 나와 열린 402로 들어감 | 삼색 고양이 |
| 05 | C5 | 11:00 | 정지(day) | 빈 엘리베이터 | |
| 06 | C1 | 11:00 | Veo | 유리문 밖 화단을 검은 고양이가 가로지름 | 미끼 |
| 07 | C8 | 11:40 | Veo | 402 앞에서 마지막 상자를 빨간 테이프로 봉해 카트로 | 빨간 테이프 |
| 08 | C5 | 11:40 | Veo | 카트 위 빨간 테이프 상자가 저절로 흔들림, 직원이 갸웃 | 흔들리는 상자 |
| 09 | C1 | 11:40 | Veo | 빨간 테이프 상자를 트럭에 싣고 트럭 출발 | 실린 상자 |
| 10 | C8 | 13:10 | 정지(day) | 402 문이 닫힌 빈 복도 | 닫힌 402 |
| 11 | C5 | 13:10 | 정지(day) | 빈 엘리베이터 | |
| 12 | C1 | 13:10 | Veo | 우편함 앞에서 102호 할머니가 아이에게 사탕, 관리인이 곁에서 웃음 | (시즌 복선) |

## Veo 프롬프트 (각 프롬프트마다 해당 키프레임을 다시 첨부)

공통 끝 문장: `Fixed security camera, the camera does not move. Keep the exact framing of the attached image. Do not add any text, timestamp or captions on screen.`
낮 문장: `Daytime, bright natural winter light, ceiling lights off.` (엘리베이터는 `Daytime, the elevator's normal interior light.`)

- **01 (C8):** 낮 문장 + Moving day. Two movers in green work clothes and caps carry cardboard boxes out of the second door on the left, which is propped wide open. The nearest door on the left opens a little; a young boy in a yellow hoodie peeks out and watches the movers, then goes back inside, leaving his door slightly ajar. + 공통 문장
- **02 (C5):** 엘리베이터 낮 문장 + A mover in green work clothes and a cap stands in the elevator beside a folding hand truck stacked with taped cardboard boxes. + 공통 문장
- **03 (C1):** 낮 문장 + Outside the glass entrance doors a small white moving truck is parked with its back open; movers in green work clothes carry cardboard boxes out through the doors and load them. + 공통 문장
- **04 (C8):** 낮 문장 + The corridor is empty. A small calico cat (white with black and orange patches) slips out through the slightly open nearest door on the left, sniffs the air, trots along the corridor and walks into the wide-open second door on the left. + 공통 문장
- **06 (C1):** 낮 문장 + Outside the glass entrance doors, a black cat walks slowly through the planter and out of view. The lobby is empty. + 공통 문장
- **07 (C8):** 낮 문장 + In front of the wide-open second door on the left, a mover in green work clothes folds the flaps of a medium cardboard box shut, seals it with bright red packing tape, puts it on a hand truck and wheels it away toward the far end. + 공통 문장
- **08 (C5):** 엘리베이터 낮 문장 + A mover in green work clothes stands beside a hand truck; the top box is sealed with bright red packing tape. The red-taped box suddenly twitches and shifts slightly by itself. The mover looks down at it and tilts his head, puzzled. + 공통 문장
- **09 (C1):** 낮 문장 + Movers in green work clothes wheel a hand truck with a red-taped cardboard box out through the glass doors, load the box into the small white truck outside, close the back, and the truck drives away. + 공통 문장
- **12 (C1):** 낮 문장 + By the mailboxes on the left, a small elderly woman in a red knit cap and a beige coat, leaning on a cane, gives a wrapped candy to a young boy in a yellow hoodie; an older building manager in a light gray work jacket stands beside them, smiling. + 공통 문장
