# 정식 출시용 리소스 프롬프트 (시즌 1 v7)

- `RELEASE_PROMPTS.md`: 읽기용 전체 문서(제작 순서, 고정 카메라 규칙, QC, 인물·소품 시트, 장소 플레이트, 사건 1~10 클립, 단서 정지 이미지, BGM Suno 프롬프트).
- `release_assets.xlsx` / `release_assets.csv`: 같은 내용을 한 줄 한 항목으로(복사용).
- `tools/`: 생성 스크립트. `data_base.py`(인물·소품·플레이트), `data_clips.py`(클립), `intro.md`, `bgm.md`를 고친 뒤 `python3 docs/release_prompts/tools/gen.py docs/release_prompts/` 로 다시 만든다.

기준 설정집: [../SEASON1_v7.md](../SEASON1_v7.md). 문서 §1.5에 v7에 없어서 영상 쪽에서 정한 것(로비 레이아웃 추가, 사건 8 3층 방 번호, 새 단서 id 제안 등)을 모아 두었다. case.json 반영 시 참고.
