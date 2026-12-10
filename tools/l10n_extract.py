"""Builds a fresh translator sheet from the Japanese sources (ui_text.gd, index.json,
case.json, iOS strings). Usage: python tools/l10n_extract.py . out/cctv301_l10n
writes out/cctv301_l10n.xlsx and .csv with empty ko/en/zh_CN/zh_TW columns.
To keep existing translations, copy them over by key before sending it out."""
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
 "reinvestigate": ("오답 판정 후 버튼 → 다시 조사", 24),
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
add("ios.CFBundleDisplayName", "App Store / 홈 화면", "홈 화면 앱 이름 (아이콘 아래, 매우 짧게). 지금은 'CCTV 301'", 12, "CCTV 301")

# ---- index.json
idx = json.load(open(os.path.join(ROOT, "data/cases/index.json"), encoding="utf-8"))
for p in idx["products"]:
    add(f"index.product.{p['id']}.title", "data/cases/index.json", "인앱 구매 팩 이름 (구매 버튼·설명에 표시. App Store Connect IAP 이름과 맞추면 좋음)", 22, p["title"])
for c in idx["cases"]:
    add(f"index.{c['id']}.title", "data/cases/index.json", f"사건 목록의 {c['number']} 제목 (case.json title과 같은 문장)", 26, c["title"])

# ---- cases
for cid in sorted(os.listdir(os.path.join(ROOT, "data/cases"))):
    p = os.path.join(ROOT, "data/cases", cid, "case.json")
    if not os.path.isfile(p): continue
    d = json.load(open(p, encoding="utf-8")); f = f"data/cases/{cid}/case.json"; K = f"case.{cid}"
    add(f"{K}.title", f, "사건 제목 (브리핑 타이틀카드, 큰 글씨)", 26, d["title"])
    for i, b in enumerate(d.get("briefing", [])):
        add(f"{K}.briefing.{i}", f, f"브리핑 문장 {i+1}/{len(d['briefing'])} (관리회사가 조사원에게 하는 의뢰, 정중체)", 0, b)
    for cam in d.get("cameras", []):
        add(f"{K}.camera.{cam['id']}.name", f, f"카메라 위치 이름 ({cam['label']}). 영상 왼쪽 위 + 카메라 버튼(3개가 한 줄, 2줄 표시)", 16, cam["name"])
    for cl in d.get("clips", []):
        add(f"{K}.clip.{cl['id']}.desc", f, f"클립 {cl['id']} 장면 설명. 실제 영상이 없을 때만 자막으로 나옴 → 우선순위 낮음 (번역가 참고용으로도 유용)", 0, cl["desc"])
    for q in d.get("clues", []):
        rh = " ※함정 단서(정답과 무관)" if q.get("red_herring") else ""
        add(f"{K}.clue.{q['id']}.title", f, f"증거 카드 제목 (클립 {q['clip']}). 폴라로이드 사진 캡션·드롭다운에도 쓰임 → 짧게{rh}", 22, q["title"])
        add(f"{K}.clue.{q['id']}.text", f, f"증거 카드 설명 (클립 {q['clip']}){rh}", 0, q["text"])
    for q in d.get("report", {}).get("questions", []):
        add(f"{K}.question.{q['id']}.prompt", f, "보고서 질문", 40, q["prompt"])
        ans = d.get("solution", {}).get("answers", {}).get(q["id"])
        for o in q["options"]:
            mark = " ※정답" if o["id"] == ans else ""
            add(f"{K}.question.{q['id']}.option.{o['id']}", f, f"보고서 답 선택지 (드롭다운){mark}", 30, o["label"])
        if q.get("miss"):
            add(f"{K}.question.{q['id']}.miss", f, "이 질문을 틀렸을 때 판정 문구 (어디를 다시 볼지)", 0, q["miss"])
    for i, st in enumerate(d.get("reconstruction", [])):
        add(f"{K}.recon.{i}", f, "해결 후 「사건 재구성」 한 장면 설명 (명조체)", 0, st["text"])
    for i, line in enumerate(d.get("epilogue", [])):
        add(f"{K}.epilogue.{i}", f, "정답 후 에필로그 「その後」 (명조체 한 줄)", 0, line)
    for vk, v in d.get("verdicts", {}).items():
        names = {"correct": "정답", "partial": "일부 정답", "partial_evidence": "증거 부족", "wrong": "오답"}
        add(f"{K}.verdict.{vk}.title", f, f"판정 제목 ({names.get(vk, vk)}). 아주 큰 글씨", 16, v["title"])
        add(f"{K}.verdict.{vk}.text", f, f"판정 본문 ({names.get(vk, vk)})", 0, v["text"])

LANGS = ["ko", "en", "zh_CN", "zh_TW"]
HDR = ["key", "source_file", "context_ko", "max_len", "ja"] + LANGS + ["translator_note"]

# CSV (UTF-8 BOM so Excel opens it correctly)
with open(OUT + ".csv", "w", encoding="utf-8-sig", newline="") as fh:
    w = csv.writer(fh); w.writerow(HDR)
    for r in rows: w.writerow(r + [""] * (len(LANGS) + 1))

# XLSX
wb = Workbook(); ws0 = wb.active; ws0.title = "README"
guide = open(os.path.join(ROOT, "localization", "README_translators.txt"), encoding="utf-8").read().splitlines()
for line in guide: ws0.append([line])
ws0.column_dimensions["A"].width = 130
for c in ws0["A"]: c.alignment = Alignment(wrap_text=True, vertical="top")
ws0["A1"].font = Font(bold=True, size=14)
ws = wb.create_sheet("strings"); ws.append(HDR)
for r in rows: ws.append(r + [""] * (len(LANGS) + 1))
widths = [34, 22, 46, 8, 48, 40, 40, 40, 40, 30]
for i, wdt in enumerate(widths): ws.column_dimensions[chr(65 + i)].width = wdt
hdr_fill = PatternFill("solid", fgColor="1F3B45"); edit_fill = PatternFill("solid", fgColor="FFF8DC")
for c in ws[1]: c.font = Font(bold=True, color="FFFFFF"); c.fill = hdr_fill
for row in ws.iter_rows(min_row=2):
    for c in row:
        c.alignment = Alignment(wrap_text=True, vertical="top")
    for c in row[5:9]: c.fill = edit_fill
ws.freeze_panes = "F2"; ws.auto_filter.ref = ws.dimensions

wb.save(OUT + ".xlsx")
print(len(rows), "rows")
from collections import Counter
print(Counter(r[0].split(".")[0] + ("." + r[0].split(".")[1] if r[0].startswith("case") else "") for r in rows))
