# 로컬라이징

원문은 일본어. 지원 언어: 일본어(ja), 한국어(ko), 영어(en), 중국어 간체(zh_CN), 번체(zh_TW).

## 언어 선택
- 기기(OS) 언어를 자동으로 따른다 (`scripts/core/l10n.gd` `L10n.pick`).
  ja/ko/en 은 그대로, zh 는 Hant·TW·HK·MO 면 번체, 그 외는 간체. 목록에 없는 언어는 영어.
- 테스트용: `-- --lang=ko` 로 강제.
- 자동로드 `Loc`(목록 맨 앞)가 시작할 때 고른다. 게임 중 전환 버튼은 없음.

## 문장이 있는 곳
- 고정 UI: `scripts/ui/ui_text.gd` (일본어 원문) → 번역 키 `ui.<key>`
- 사건 내용: `data/cases/<id>/case.json` (일본어 그대로 둔다) → 로드할 때 `case.<id>.…` 키로 덮어씀 (`L10n.localize_case`)
- 사건 목록·IAP 팩 이름: `data/cases/index.json` → `index.…` (`L10n.localize_index`)
- 브리핑 날짜 형식: `fmt.briefing_date`
- 번역 데이터: `localization/strings.csv` (keys,ja,ko,en,zh_CN,zh_TW). Godot가 `.translation`으로 가져옴 (gitignore).
- 한국어는 단어 단위 줄바꿈을 위해 한글 음절 사이에 WORD JOINER를 넣는다 (`L10n.keep_words`).

## 번역 갱신 순서
1. 원문을 바꾸거나 사건을 추가하면 `python tools/l10n_extract.py . out/cctv301_l10n` 로 번역 시트를 새로 만든다 (README 시트 포함). 기존 번역은 key 기준으로 옮겨 붙인다.
2. 번역된 시트를 `localization/cctv301_l10n.xlsx` 로 두고 `python tools/l10n_import.py localization/cctv301_l10n.xlsx`
   (%s/%d 개수, 실제 줄바꿈, 글자 수 초과를 검사하고 `strings.csv` 생성).
3. 폰트 서브셋 다시 만들기: `python tools/subset_l10n_fonts.py <폰트 폴더>` (한국어·중국어),
   일본어 명조는 `python tools/subset_font.py <ttf> --story`.
4. Godot `--import` 후 테스트 (`tests/run_tests.gd` 에 언어 검사 포함).

## 폰트
- ko: Noto Sans KR / Noto Serif KR, zh_CN: Noto Sans SC / Noto Serif SC, zh_TW: Noto Sans TC / Noto Serif TC (모두 OFL, `assets/fonts/OFL-Noto-CJK.txt`).
- 그 언어일 때 먼저 쓰고, 뒤에 일본어 폰트가 fallback.

## iOS
- 카메라·마이크·사진 권한 문구는 `tools/export_presets.ios.cfg` 의 `*_localized` 로 언어별 지정.
- ATT 팝업 문구: 기본값은 `ios/plugins/att/att.gdip`(일본어). 내보낸 뒤 `tools/ios_localize_infoplist.py`가 시트의 `ios.NSUserTrackingUsageDescription`을 언어별 InfoPlist.strings에 넣고, zh_CN/zh_TW 폴더를 zh-Hans/zh-Hant로 바꾼다.
- App Store 스토어 페이지(설명·키워드·스크린샷)와 IAP 표시 이름은 App Store Connect에서 언어별로 따로 입력.
