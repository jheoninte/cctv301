# AGENTS.md — 코딩 에이전트(Codex, Claude) 작업 규칙

이 저장소는 사람(jun) 한 명과 여러 AI 에이전트가 함께 작업한다. 작업 전에 이 파일, `README.md`, `docs/TASKS.md`를 읽는다.

## 작업 방식

1. `docs/TASKS.md`에서 담당이 비어 있거나 본인(Codex/Claude) 것인 작업 하나를 고르고, 시작할 때 상태를 `진행 중 (Codex)`처럼 바꾼다.
2. 작업은 브랜치에서 한다 (`codex/<짧은-주제>`, `claude/<짧은-주제>`). main에 직접 푸시하지 않는다.
3. 끝나면 아래 테스트를 모두 통과시키고, TASKS.md에서 체크하고, PR 설명에 무엇을 확인했는지 적는다.

## 반드시 통과할 테스트

```
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . -- --smoke
```

새 로직(판정, 데이터 검증 등)을 추가하면 `tests/run_tests.gd`에 검사를 추가한다. 화면 흐름을 바꾸면 `tests/smoke_runner.gd`도 고친다.

## 코드 규칙

- Godot 4.7 GDScript, 정적 타입(`var x: int`, `:=`)을 쓴다. 경고도 에러로 취급되는 경우가 있으니 경고를 남기지 않는다.
- Control의 내장 메서드 이름(`get_position`, `get_rect` 등)과 겹치는 함수 이름을 만들지 않는다.
- 화면은 `ScreenBase`를 상속하고 `navigate.emit("화면이름")`으로만 이동한다. 화면끼리 직접 참조하지 않고 상태는 `GameState`로 주고받는다.
- UI는 코드로 만든다 (`UiKit` 헬퍼). .tscn은 루트만 둔다. 에디터로 만든 씬을 추가해도 되지만, 그 경우 스모크 테스트가 계속 통과해야 한다.
- 고정 UI 문자열은 `scripts/ui/ui_text.gd`, 케이스 텍스트는 `case.json`. 코드에 일본어 문자열을 직접 쓰지 않는다.
- 판정·검증 로직은 씬 없이 테스트할 수 있게 `scripts/core/`에 둔다.

## 하지 말 것

- `assets/video/_placeholder/`와 원본 Veo 파일(`assets/raw/`)을 커밋하지 않는다.
- 정답(`solution`)이나 판정 문구를 임의로 바꾸지 않는다. 기획 변경은 jun이 정한다.
- 시크릿, API 키를 커밋하지 않는다.
