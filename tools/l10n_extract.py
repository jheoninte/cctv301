"""Builds the translator sheet from the Japanese sources (ui_text.gd, index.json,
case.json, iOS strings), filled with the current translations from
localization/strings.csv. Usage:
  python tools/l10n_extract.py . out/cctv301_l10n [previous_sheet.xlsx]
writes out/cctv301_l10n.xlsx and .csv. With a previous sheet, the status column
marks rows that are NEW or whose Japanese changed (JA 변경) since then."""
import json, re, csv, sys, os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment
from openpyxl.worksheet.datavalidation import DataValidation

ROOT = sys.argv[1]; OUT = sys.argv[2]
rows = []  # key, source_file, context, max_len, ja
def add(key, src, ctx, ml, ja):
    rows.append([key, src, ctx, ml, ja.replace("\n", "\\n")])

# ---- UI strings
UI_CTX = {
 "app_title": ("타이틀 로고 (보통 번역 안 함)", 12),
 "app_subtitle": ("타이틀 화면 캐치프레이즈", 40),
 "start": ("타이틀 메인 버튼", 24),
 "briefing_header": ("브리핑 화면 작은 머리글 '의뢰'", 14),
 "go_footage": ("브리핑 화면 큰 버튼 → 조사 화면", 26),
 "evidence_count": ("조사 화면 상단 카운터. %d=찾은 증거 수", 12),
 "to_report": ("조사 화면 오른쪽 위 작은 버튼 → 보고서", 10),
 "mark": ("조사 화면 빨간 큰 버튼 (화면 절반 너비)", 16),
 "mark_new": ("마크 성공 토스트. %s=증거 제목", 40),
 "mark_already": ("이미 찾은 증거를 또 마크했을 때 토스트", 36),
 "mark_none": ("엉뚱한 곳을 마크했을 때 토스트", 36),
 "play": ("(현재 아이콘으로 대체, 화면에 안 나옴)", 2),
 "pause": ("(현재 아이콘으로 대체, 화면에 안 나옴)", 2),
 "replay": ("(현재 미사용)", 2),
 "board": ("조사 화면 아래 '증거 보드' 제목", 18),
 "board_empty": ("증거 보드가 비었을 때 안내문", 90),
 "hint_label": ("(현재 미사용)", 40),
 "report_header": ("보고서 화면 제목", 18),
 "choose_answer": ("보고서 답 선택 드롭다운의 첫 항목", 24),
 "choose_evidence": ("보고서 근거 선택 안내", 30),
 "evidence_label": ("보고서 '근거' 작은 라벨", 10),
 "need_evidence": ("증거 0개로 보고서에 왔을 때 안내", 80),
 "submit": ("보고서 제출 버튼", 24),
 "back": ("돌아가기 버튼", 12),
 "attempts": ("판정 화면. %d=제출 횟수 ('n번째 제출')", 20),
 "case_closed": ("정답 판정 '사건 해결' (뒤에 평가가 붙음)", 14),
 "rank": ("평가 표시. %s=S/A/B 등급 문자", 12),
 "truth": ("정답 판정 '진상' 머리글", 10),
 "solved_stamp": ("해결 도장(한코) 안 글자. 둥근 도장이라 매우 짧게", 4),
 "tap_skip": ("연출 화면 하단 '탭해서 건너뛰기'", 24),
 "to_title": ("(현재 미사용)", 20),
 "to_cases": ("정답 판정 후 버튼 → 사건 파일 목록", 24),
 "cases_header": ("사건 선택 화면 제목", 18),
 "case_solved": ("사건 목록 상태 '해결됨'", 10),
 "case_new": ("사건 목록 상태 '미해결'", 10),
 "case_locked": ("사건 목록 상태 '미구매'", 10),
 "case_coming": ("사건 목록 상태 '준비 중'", 10),
 "buy_pack": ("구매 버튼. 첫 %s=팩 이름, 둘째 %s=가격(예: ¥500). 순서를 바꿔야 하면 메모에 적어 주세요", 34),
 "no_ads_desc": ("광고 제거 상품 설명 (구매 버튼 위)", 70),
 "restore": ("구매 복원 버튼 (Apple 심사에 필요)", 20),
 "store_unavailable": ("스토어 연결 실패 메시지", 70),
 "purchase_failed": ("구매 실패 메시지", 40),
 "purchase_done": ("구매 성공 메시지", 70),
 "placeholder": ("임시 영상 표시 (개발용)", 10),
 "hint": ("조사 화면 힌트 버튼 (광고 아이콘 옆, 화면 절반 너비)", 12),
 "hint_title": ("힌트 팝업 제목", 12),
 "hint_offer": ("힌트 팝업 설명: 광고를 보면 증거 위치 1곳 알려줌", 80),
 "hint_watch_ad": ("힌트 팝업 버튼: 동영상 광고 보기", 30),
 "hint_no_ad": ("광고 로드 실패 메시지", 80),
 "hint_point": ("힌트 결과. 1번 %s=CAM-01 같은 카메라 번호, 2번 %s=카메라 위치 이름, 3번 %s=시간(23:40). 순서 변경 불가 → 문장 구조를 맞춰 주세요", 90),
 "hint_none": ("모든 증거를 이미 찾았을 때 힌트 결과", 80),
 "hint_skipped": ("광고를 끝까지 안 봤을 때 토스트", 40),
 "to_clip": ("증거/힌트 팝업 버튼 → 그 영상으로 이동", 24),
 "close": ("팝업 닫기 버튼", 12),
 "sound_on": ("타이틀 화면 토글 버튼", 18),
 "sound_off": ("타이틀 화면 토글 버튼", 18),
 "haptics_on": ("타이틀 화면 토글 버튼 (진동)", 18),
 "haptics_off": ("타이틀 화면 토글 버튼 (진동)", 18),
 "next": ("튜토리얼 카드 '다음' 버튼", 12),
 "tut_start": ("튜토리얼 마지막 버튼 '조사 시작'", 18),
 "coach_ok": ("코치마크 확인 버튼 '알겠다'", 12),
 "skip": ("프롤로그 건너뛰기 버튼 (▶▶ 유지)", 14),
 "tap_next": ("(현재 미사용)", 24),
 "prologue": ("(현재 미사용)", 14),
 "pro_terminal": ("프롤로그 상단 단말기 머리글. 'ARCHIVE'는 그대로 둬도 됨", 28),
 "pro_start": ("프롤로그 끝 버튼 '의뢰를 받는다'", 24),
}
UI_CTX.update({
 "opt_share_app": ("옵션 화면 버튼: 친구에게 공유", 20),
 "share_app_text": ("앱 소개 공유 문구 (공유 시트에 링크와 함께 붙음)", 0),
 "share_app_copied": ("앱 소개 문구를 복사했을 때 토스트", 40),
 "act_end": ("막(幕) 마지막 사건 해결 후 큰 글씨. %s=막 이름, 2번째 줄 '完'=끝", 20),
 "next_act": ("다음 막으로 가는 버튼", 16),
 "coming_soon_note": ("아직 안 나온 사건 안내", 60),
 "continue_case": ("타이틀 '이어서 하기' 버튼. %s=사건 제목", 30),
 "opt_support": ("옵션 버튼: 제작팀 응원하기 (App Store 리뷰 요청)", 24),
 "opt_support_note": ("응원하기 버튼 아래 설명", 70),
 "slow_on": ("0.5배속 재생 시작 토스트", 30),
 "clue_tally": ("판정 화면. 1번 %d=기록한 마크 수, 2번 %d=찾은 진짜 단서 수, 3번 %d=전체 단서 수", 50),
 "share_result": ("결과 공유 버튼", 16),
 "share_time": ("공유 카드: 수사 시간. %s=시간(예 12:34)", 20),
 "share_attempts": ("공유 카드: 제출 횟수. %d=횟수", 16),
 "share_text": ("SNS 공유 문장. 1번 %s=사건 제목, 2번 %s=평가(S/A/B), 3번 %s=수사 시간", 0),
 "share_hashtag": ("공유 해시태그 (각 언어의 스토어 이름에 맞춰도 됨, 공백 없이)", 24),
 "share_saved": ("결과 이미지를 사진에 저장했을 때 토스트", 40),
 "swap_slot": ("보고서 증거 사진 칸의 '바꾸기' 작은 태그 (⇄ 뒤)", 10),
 "choose_evidence_short": ("보고서 빈 증거 칸 안의 글자", 14),
 "clear_choice": ("증거 선택 해제 버튼", 16),
 "verdict_partial_title": ("일부 결론이 맞았을 때의 판정 제목", 24),
 "verdict_partial_body": ("틀린 문항을 특정하지 않고 사실과 추측을 구분하도록 안내", 0),
 "verdict_conclusion_title": ("맞는 결론이 없을 때의 판정 제목", 24),
 "verdict_conclusion_body": ("정답을 밝히지 않고 영상의 시간 순서를 다시 확인하도록 안내", 0),
 "verdict_evidence_title": ("결론은 맞고 증거가 부족할 때의 판정 제목", 24),
 "verdict_evidence_body": ("사진을 특정하지 않고 첨부 증거를 다시 확인하도록 안내", 0),
 "verdict_review_report": ("판정에서 작성 중인 보고서로 돌아가는 버튼", 24),
 "verdict_review_footage": ("판정에서 영상 조사 화면으로 돌아가는 버튼", 24),
 "menu_title": ("조사 중 메뉴 제목", 14),
 "menu_saved": ("메뉴 안내: 지금까지 증거는 저장됨", 50),
 "menu_resume": ("메뉴 버튼: 조사로 돌아가기", 20),
 "all_found": ("모든 증거 발견 배지", 16),
 "all_found_toast": ("모든 증거를 찾았을 때 토스트", 50),
 "evidence_of": ("증거 카운터. 1번 %d=찾은 수, 2번 %d=전체", 12),
 "case_in_progress": ("사건 목록 상태 '수사 중'", 10),
 "view_record": ("해결한 사건: 기록 보기 버튼", 22),
 "continue_replay": ("이어서 조사 버튼", 22),
 "replay_case": ("다시 조사하기 버튼", 22),
 "restart_case": ("처음부터 다시 조사 버튼", 24),
 "replay_note": ("다시 하기 설명: 최고 평가는 남는다", 50),
 "recon_open": ("해결 후 '사건 재구성' 버튼", 22),
 "recon_title": ("사건 재구성 화면 제목", 18),
 "recon_done": ("재구성 화면 닫기 버튼", 16),
 "evidence_label_n": ("보고서 '근거가 되는 증거 (n개)'. %d=개수", 30),
 "report_guide": ("보고서 화면 위 안내문", 0),
 "app_title_kicker": ("타이틀 로고 위 작은 글자 ('防犯カメラ'). 이 언어에서 필요 없으면 - 한 글자", 14),
 "options": ("옵션 화면 제목·버튼", 14),
 "opt_language": ("옵션: 언어", 14),
 "opt_lang_auto": ("언어 선택지: 자동(기기 언어)", 22),
 "opt_sound": ("옵션: 사운드 묶음 제목", 14),
 "opt_bgm": ("옵션: 배경음악 볼륨", 18),
 "opt_se": ("옵션: 효과음 볼륨", 18),
 "opt_vibration": ("옵션: 진동", 14),
 "opt_text_size": ("옵션: 글자 크기", 18),
 "opt_size_0": ("글자 크기 선택지: 보통", 8),
 "opt_size_1": ("글자 크기 선택지: 크게", 8),
 "opt_size_sample": ("글자 크기 미리보기 문장", 0),
 "opt_others": ("옵션: 기타 묶음 제목", 14),
 "opt_reset": ("옵션: 진행 상황 초기화 버튼", 24),
 "opt_reset_confirm": ("초기화 확인 (한 번 더 누르면 초기화, 구매는 남음)", 0),
 "opt_reset_done": ("초기화 완료 토스트", 40),
 "version": ("옵션 맨 아래 버전. %s=1.0 등", 16),
 "copyright": ("저작권 표기 (번역하지 않음)", 0),
 "board_more": ("증거 보드 '그 외 n건' 배지. %d=수. ↓ 유지", 14),
 "no_evidence_yet": ("증거가 없을 때 짧은 안내", 30),
 "epilogue_header": ("해결 후 에필로그 머리글 'その後(그 후)'", 12),
 "next_case": ("다음 사건으로 버튼", 20),
 "rank_detail": ("평가 상세. 1번 %d=제출 수, 2번 %d=잘못 마크 수, 3번 %s=평가", 0),
 "rank_rule": ("평가 기준 설명 (2줄)", 0),
 "locked_tap": ("잠긴 사건을 눌렀을 때 안내", 50),
 "hint_offer_free": ("힌트 팝업 설명 (광고 없음 구매자용)", 80),
 "hint_show": ("힌트 팝업 버튼 (광고 없음 구매자용)", 24),
})
src = open(os.path.join(ROOT, "scripts/ui/ui_text.gd"), encoding="utf-8").read()
for m in re.finditer(r'^\t"([a-z0-9_]+)": "((?:[^"\\]|\\.)*)",', src, re.M):
    k, v = m.group(1), m.group(2).encode().decode("unicode_escape").encode("latin1").decode("utf-8")
    if k in UI_CTX: ctx, ml = UI_CTX[k]
    elif k.startswith("coach_"): ctx, ml = ("튜토리얼 코치마크 말풍선 (2줄 권장)", 0)
    elif k.startswith("tut_") and k.endswith("_title"): ctx, ml = ("튜토리얼 카드 제목", 26)
    elif k.startswith("tut_"): ctx, ml = ("튜토리얼 카드 본문", 0)
    elif k.startswith("pro_"): ctx, ml = ("프롤로그 연출 문장 (큰 명조체, 한 줄씩 등장). \\n 줄바꿈 위치도 그 언어에 맞게 조정 OK. 한 줄 최대 약 28자(라틴)", 0)
    else: ctx, ml = ("", 0)
    add("ui." + k, "scripts/ui/ui_text.gd", ctx, ml, v)

# hardcoded / system strings (need small code changes later)
add("fmt.briefing_date", "scripts/ui/briefing_screen.gd:74", "브리핑 타이틀카드 날짜 형식. %s=연, %d=월, %d=일 (순서 고정). 예 en: 'Dec %d... '처럼 순서가 바뀌면 메모에 원하는 형식을 적어 주세요 → 코드에서 맞춤", 20, "%s年%d月%d日")
for k, v, c in [
 ("ios.NSCameraUsageDescription", "このアプリはカメラを使用しません。", "iOS 권한 문구 (실제로 묻지 않음)"),
 ("ios.NSMicrophoneUsageDescription", "このアプリはマイクを使用しません。", "iOS 권한 문구 (실제로 묻지 않음)"),
 ("ios.NSPhotoLibraryUsageDescription", "このアプリは写真ライブラリを使用しません。", "iOS 권한 문구 (실제로 묻지 않음)"),
 ("ios.NSPhotoLibraryAddUsageDescription", "解決した事件の結果画像を写真に保存するために使用します。", "iOS 사진 저장 권한 문구 (결과 공유 시트의 '이미지 저장')"),
 ("ios.NSUserTrackingUsageDescription", "ヒント用の広告をお客様に合った内容で表示するために使用します。許可しなくてもすべての機能を利用できます。", "iOS 추적 허용(ATT) 팝업 문구. Apple 심사 대상이라 정중하고 정확하게"),
]:
    add(k, "ios/plugins/att/att.gdip / tools/export_presets.ios.cfg", c, 0, v)
add("ios.CFBundleDisplayName", "App Store / 홈 화면", "홈 화면 앱 이름 (아이콘 아래, 매우 짧게)", 12, "防犯カメラ301")

# ---- index.json
idx = json.load(open(os.path.join(ROOT, "data/cases/index.json"), encoding="utf-8"))
for p in idx["products"]:
    add(f"index.product.{p['id']}.title", "data/cases/index.json", "인앱 구매 팩 이름 (구매 버튼·설명에 표시. App Store Connect IAP 이름과 맞추면 좋음)", 22, p["title"])
for c in idx["cases"]:
    add(f"index.{c['id']}.title", "data/cases/index.json", f"사건 목록의 {c['number']} 제목 (case.json title과 같은 문장)", 26, c["title"])
    if c.get("teaser"):
        add(f"index.{c['id']}.teaser", "data/cases/index.json", f"사건 목록의 {c['number']} 예고 한 줄 (아직 못 하는 사건 카드에 표시)", 0, c["teaser"])
for a in idx.get("acts", []):
    add(f"index.act{a['act']}.label", "data/cases/index.json", f"사건 목록의 막 번호 ('제{a['act']}막')", 10, a["label"])
    add(f"index.act{a['act']}.name", "data/cases/index.json", f"제{a['act']}막의 이름 (막 번호 옆)", 20, a["name"])

# ---- cases
for cid in sorted(os.listdir(os.path.join(ROOT, "data/cases"))):
    p = os.path.join(ROOT, "data/cases", cid, "case.json")
    if not os.path.isfile(p): continue
    d = json.load(open(p, encoding="utf-8")); f = f"data/cases/{cid}/case.json"; K = f"case.{cid}"
    add(f"{K}.title", f, "사건 제목 (브리핑 타이틀카드, 큰 글씨)", 26, d["title"])
    for i, b in enumerate(d.get("briefing", [])):
        add(f"{K}.briefing.{i}", f, f"브리핑 문장 {i+1}/{len(d['briefing'])} (관리회사가 조사원에게 하는 의뢰, 정중체)", 0, b)
    for cam in d.get("cameras", []):
        if cam.get("archive"):
            add(f"{K}.camera.{cam['id']}.label", f, "과거 기록 버튼", 16, cam.get("label", ""))
        add(f"{K}.camera.{cam['id']}.name", f, f"카메라 위치 이름 ({cam['label']}). 영상 왼쪽 위 + 카메라 버튼(3개가 한 줄, 2줄 표시)", 16, cam["name"])
    for cl in d.get("clips", []):
        if not cl.get("desc"):
            continue
        add(f"{K}.clip.{cl['id']}.desc", f, f"클립 {cl['id']} 장면 설명. 실제 영상이 없을 때만 자막으로 나옴 → 우선순위 낮음 (번역가 참고용으로도 유용)", 0, cl["desc"])
    for q in d.get("clues", []):
        rh = " ※함정 단서(정답과 무관)" if q.get("red_herring") else ""
        add(f"{K}.clue.{q['id']}.title", f, f"증거 카드 제목 (클립 {q['clip']}). 폴라로이드 사진 캡션·드롭다운에도 쓰임 → 짧게{rh}", 22, q["title"])
        add(f"{K}.clue.{q['id']}.text", f, f"증거 카드 설명 (클립 {q['clip']}){rh}", 0, q["text"])
    for q in d.get("report", {}).get("questions", []):
        add(f"{K}.question.{q['id']}.prompt", f, "보고서 질문", 40, q["prompt"])
        if q.get("topic"):
            add(f"{K}.question.{q['id']}.topic", f, "판정 화면 재검토 버튼에 표시하는 질문 주제", 22, q["topic"])
        ans = d.get("solution", {}).get("answers", {}).get(q["id"])
        for o in q["options"]:
            mark = " ※정답" if o["id"] == ans else ""
            add(f"{K}.question.{q['id']}.option.{o['id']}", f, f"보고서 답 선택지 (드롭다운){mark}", 30, o["label"])
        if q.get("miss"):
            add(f"{K}.question.{q['id']}.miss", f, "이 질문을 틀렸을 때 판정 문구 (어디를 다시 볼지)", 0, q["miss"])
        if q.get("evidence_miss"):
            add(f"{K}.question.{q['id']}.evidence_miss", f, "결론은 맞지만 증거가 부족할 때 확인할 내용", 0, q["evidence_miss"])
    for i, st in enumerate(d.get("reconstruction", [])):
        add(f"{K}.recon.{i}", f, "해결 후 「사건 재구성」 한 장면 설명 (명조체)", 0, st["text"])
    for i, line in enumerate(d.get("epilogue", [])):
        add(f"{K}.epilogue.{i}", f, "정답 후 에필로그 「その後」 (명조체 한 줄)", 0, line)
    for vk, v in d.get("verdicts", {}).items():
        names = {"correct": "정답", "partial": "일부 정답", "partial_evidence": "증거 부족", "wrong": "오답"}
        add(f"{K}.verdict.{vk}.title", f, f"판정 제목 ({names.get(vk, vk)}). 아주 큰 글씨", 16, v["title"])
        add(f"{K}.verdict.{vk}.text", f, f"판정 본문 ({names.get(vk, vk)})", 0, v["text"])

from l10n_import import LANGS as GAME_LANGS

LANGS = GAME_LANGS[1:]
HDR = ["key", "status", "source_file", "context_ko", "max_len", "ja"] + LANGS + ["translator_note"]

# Current translations (localization/strings.csv) are the source of truth for
# ja and the four target columns; a previous sheet (optional 3rd argument)
# marks rows that are new or whose Japanese changed since then.
cur = {}
cur_path = os.path.join(ROOT, "localization", "strings.csv")
if os.path.isfile(cur_path):
    with open(cur_path, encoding="utf-8") as fh:
        cur = {r["keys"]: r for r in csv.DictReader(fh)}
esc = lambda v: (v or "").replace("\r\n", "\n").replace("\n", "\\n")
prev = {}
if len(sys.argv) > 3:
    import openpyxl
    pws = openpyxl.load_workbook(sys.argv[3], read_only=True)["strings"]
    it = pws.iter_rows(values_only=True); ph = list(next(it))
    for r in it:
        if r[0]: prev[r[0]] = dict(zip(ph, r))
seen = set()
out = []
for key, src, ctx, ml, ja in rows:
    seen.add(key)
    c = cur.get(key)
    if c and c.get("ja"):
        ja = esc(c["ja"])
    tr = [esc(c.get(l, "")) if c else "" for l in LANGS]
    status = ""
    if prev:
        if key not in prev: status = "NEW"
        elif esc(str(prev[key].get("ja") or "")) != ja: status = "JA 변경"
    if not all(tr): status = (status + " 번역 없음").strip()
    width = lambda v: sum(2 if ord(ch) > 0x2E80 else 1 for ch in v.replace("\\n", ""))
    if ml and any(width(v) > int(ml) for v in tr): status = (status + " 길이 초과").strip()
    out.append([key, status, src, ctx, ml, ja] + tr + [""])
for key, c in cur.items():  # in strings.csv but not found in the sources
    if key not in seen:
        out.append([key, "NEW" if prev and key not in prev else "", "localization/strings.csv", "(원문 위치 미확인)", 0, esc(c["ja"])] + [esc(c.get(l, "")) for l in LANGS] + [""])

# CSV (UTF-8 BOM so Excel opens it correctly)
with open(OUT + ".csv", "w", encoding="utf-8-sig", newline="") as fh:
    w = csv.writer(fh); w.writerow(HDR)
    for r in out: w.writerow(r)

# XLSX
wb = Workbook(); ws0 = wb.active; ws0.title = "README"
guide = open(os.path.join(ROOT, "localization", "README_translators.txt"), encoding="utf-8").read().splitlines()
for line in guide: ws0.append([line])
ws0.column_dimensions["A"].width = 130
for c in ws0["A"]: c.alignment = Alignment(wrap_text=True, vertical="top")
ws0["A1"].font = Font(bold=True, size=14)
ws = wb.create_sheet("strings"); ws.append(HDR)
for r in out: ws.append(r)
from openpyxl.utils import get_column_letter
widths = [34, 12, 22, 46, 8, 48] + [40] * len(LANGS) + [30]
for i, wdt in enumerate(widths, 1): ws.column_dimensions[get_column_letter(i)].width = wdt
hdr_fill = PatternFill("solid", fgColor="1F3B45"); edit_fill = PatternFill("solid", fgColor="FFF8DC")
new_fill = PatternFill("solid", fgColor="FFD6D6")
for c in ws[1]: c.font = Font(bold=True, color="FFFFFF"); c.fill = hdr_fill
for row in ws.iter_rows(min_row=2):
    for c in row:
        c.alignment = Alignment(wrap_text=True, vertical="top")
    for c in row[6:6 + len(LANGS)]: c.fill = edit_fill
    if row[1].value: row[1].fill = new_fill
ws.freeze_panes = "G2"; ws.auto_filter.ref = ws.dimensions

wb.save(OUT + ".xlsx")
print(len(out), "rows,", sum(1 for r in out if r[1]), "flagged")
from collections import Counter
print(Counter(r[1] for r in out if r[1]))
