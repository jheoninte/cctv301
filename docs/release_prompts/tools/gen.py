# -*- coding: utf-8 -*-
import csv, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from data_base import CHARS, CH, SHEET_TEMPLATE, PROPS, PROP_TEMPLATE, PLATES
from data_clips import CASES

OUT = sys.argv[1]

VAR = {
 "KANRI:day": CH["KANRI"]["en"] + ", with a white armband on his left upper arm bearing the black kanji 管理人",
 "KANRI:night": CH["KANRI"]["en"] + ", no armband",
 "R301:hood": CH["R301"]["en"] + ", with the parka hood pulled up and a large black duffel bag on one shoulder",
 "R301:c10": "a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat, a long dark navy knitted scarf, black trousers, clean white sneakers and a small black leather crossbody bag",
 "R301:c10after": "a slim Japanese woman in her early 30s, about 160 cm tall, shoulder-length straight black hair, wearing a light gray wool coat with no scarf, black trousers, clean white sneakers and a small black leather crossbody bag",
 "OLD102:scarf": CH["OLD102"]["en"] + ", with a long dark navy knitted scarf wrapped around her neck under the red beanie and a little snow on her shoulders",
 "INSP_A:plain": "man A in plain clothes: a Japanese man in his 40s with short side-parted hair and the same black thick square-rimmed glasses, wearing a black down jacket and dark jeans, no cap, holding the same small bright yellow notebook",
 "R302F:day": "a Japanese man in his 60s with thinning gray hair and glasses, wearing a brown knitted cardigan over a white shirt and beige trousers",
 "R302S:plain": "an athletic Japanese man in his early 20s with short black hair, wearing a gray T-shirt and black track pants",
}
OVR = {
 (1,"12"):["R301:hood"], (1,"13"):["R301:hood"], (4,"08"):["KANRI:day"], (5,"03"):["DELIV_DUO","R302S:plain"],
 (6,"01"):["KANRI:day","OLD102"], (7,"12"):["OLD102","BOY401","KANRI:day"], (8,"05"):["INSP_A","INSP_B","R302F:day"],
 (8,"09"):["INSP_A:plain"], (8,"10"):["INSP_A:plain"], (8,"12"):["INSP_A:plain"],
 (9,"01"):["KANRI:night"], (9,"05"):["OLD102","KANRI:night"], (9,"08"):["OLD102","KANRI:night"], (9,"10"):["OLD102","KANRI:day"],
 (10,"09"):["R301:c10after","OLD102:scarf"], (10,"10"):["R301:c10","OLD102"], (10,"11"):["R301:c10after","OLD102:scarf"],
 (10,"12"):["R301:c10after","OLD102:scarf"], (10,"E1"):["OLD102","R301:c10","R205"],
}
EXTRA_PLATES = [
 dict(id="P-C2-N-FLAT302", cam="C2", ko="3층 복도 · 밤 · 302 옆 접힌 상자", base="P-C2-N", used="사건 5(01:05·01:09·02:12)",
      en="Edit image 1. Keep everything identical. Add the large flattened treadmill box (simple black pictogram of a person running on a treadmill, no text) leaning against the wall right next to the door of room 302 (the narrower door just right of the vertical pipes and meter box). Nobody in the scene.", must="달리는 사람 그림이 보이게."),
 dict(id="P-C2-D-BOX305", cam="C2", ko="3층 복도 · 낮 · 305 앞 생수", base="P-C2-D", used="사건 6(12:00·13:20 첫 프레임)",
      en="Edit image 1. Keep everything identical. Add the white case of six 2-liter water bottles with a blue water-drop graphic on the floor in front of room 305 (the last door on the left, next to the elevator). Nobody in the scene.", must="사건 6 클립 03의 끝 프레임과 같은 위치."),
 dict(id="P-C7-D-STICKER", cam="C7", ko="2층 복도 · 낮 · 204 스티커", base="P-C7-D", used="사건 8(2/26 11:20, 2/27 14:00)",
      en="Edit image 1. Keep everything identical. Add a small round plain silver sticker on the wall right next to the 204 room-number plate. Nobody in the scene.", must="203 옆에는 없음."),
 dict(id="P-C2-D-STICKER", cam="C2", ko="3층 복도 · 낮 · 303 스티커", base="P-C2-D", used="사건 8(2/27 14:00)",
      en="Edit image 1. Keep everything identical. Add a small round plain silver sticker on the wall right next to the 303 room-number plate. Nobody in the scene.", must="302·301 옆에는 없음."),
]
ALL_PLATES = PLATES + EXTRA_PLATES

STILLS = [
 dict(id="ST-08-NB1", req="필수", case=8, ko="수첩 확대 · 2/26(「102」만)", src="사건 8 클립 01의 수첩이 카메라를 향한 프레임",
      en="Close-up of a small bright yellow A6 notebook held open in a man's hand, seen slightly from above. On the right-hand page, near the upper left, the number 102 is handwritten in black ballpoint pen. Nothing else is written on either page; faint ruled lines only. Slightly grainy, soft focus at the edges, as if enlarged and enhanced from security camera footage. No other text.",
      must="「102」만. 이 이미지를 사건 8 클립 01의 수첩 페이지에 합성."),
 dict(id="ST-08-NB2", req="필수", case=8, ko="수첩 확대 · 2/27(「102　2:15」)", src="ST-08-NB1을 편집",
      en="Edit image 1 (ST-08-NB1). Keep the notebook, page, hand, angle, lighting and the handwritten 102 exactly the same. Add, in the same handwriting and the same black ballpoint pen, the time 2:15 written just to the right of 102 on the same line. Nothing else changes.",
      must="같은 페이지·같은 위치·같은 필체(v7 사건 8). 반드시 NB1을 편집해서 만든다."),
 dict(id="ST-08-STICKER", req="선택", case=8, ko="스티커 확대", src="사건 8 클립 01 끝 프레임",
      en="Close-up of a gray apartment door frame with a small room-number plate reading 204 and a small round plain silver sticker stuck right next to it. Slightly grainy, as if enlarged from security camera footage.", must="단서 카드가 영상 프레임으로 읽히면 불필요."),
 dict(id="ST-09-MAILBOX", req="백업", case=9, ko="「102」 우편함 확대", src="사건 9 클립 10",
      en="Close-up of a metal apartment mailbox door with a white label showing the black number 102, an elderly woman's hand in a beige coat sleeve opening it. Slightly grainy, as if enlarged from security camera footage.", must="영상 프레임에서 안 읽힐 때만. 영상의 라벨과 같은 모양이어야 함(새 정보 금지)."),
 dict(id="ST-09-ARMBAND", req="백업", case=9, ko="「管理人」 완장 확대", src="사건 9 클립 10",
      en="Close-up of the upper arm of a man in a plain gray work jacket wearing a white cloth armband with the black kanji 管理人; a large ring of keys in his hand. Slightly grainy, as if enlarged from security camera footage.", must="영상 프레임에서 안 읽힐 때만."),
 dict(id="ST-10-PLATE301", req="백업", case=10, ko="문패 「301」 확대", src="사건 10 클립 12",
      en="Close-up of a gray steel apartment door with a small room-number plate reading 301, a little snow melting on the floor in front of it. Slightly grainy, as if enlarged from security camera footage.", must="영상 프레임에서 안 읽힐 때만."),
 dict(id="ST-10-FLOOR3", req="백업", case=10, ko="층 표시 「3」 확대", src="사건 10 클립 11",
      en="Close-up of a small elevator floor indicator above stainless doors showing the number 3 in orange LED digits. Slightly grainy, as if enlarged from security camera footage.", must="영상 프레임에서 안 읽힐 때만."),
]

TAIL = ("Fixed security camera mounted high on the wall. The camera is completely locked: no pan, no tilt, no zoom, no shake, no cuts, no change of framing. "
        "Keep the exact framing, wide-angle lens distortion and lighting of the first frame for the whole clip. Realistic surveillance footage, natural real-time movement. "
        "No overlay text, no timestamp, no captions, no logos (signs, labels and room numbers already in the scene stay exactly as they are), no music, no dialogue; quiet ambient sound only.")
FRAME_TMPL = ("Edit image 1 (plate {plate}). Keep the framing, camera angle, lens distortion, lighting and every object exactly the same. "
              "Add only: {desc}. {people}Photorealistic, same image quality and noise as the plate. Keep any signs, labels and numbers already in the plate unchanged; do not add any other text, timestamp or watermark.")

def appearance(keys):
    out = []
    for k in keys:
        if k in VAR: out.append(VAR[k])
        else: out.append(CH[k]["en"])
    return out

def people_line(keys):
    if not keys: return ""
    return "People must match the attached character reference sheets exactly: " + "; ".join(appearance(keys)) + ". "

def cast_ko(keys):
    names = []
    for k in keys:
        base, _, v = k.partition(":")
        VK={"day":"낮","night":"밤","hood":"후드","c10":"사건10","c10after":"목도리를 준 뒤","scarf":"남색 목도리","plain":"사복"}
        names.append(CH[base]["id"] + " " + CH[base]["ko"] + (f"({VK.get(v,v)})" if v else ""))
    return ", ".join(names)

rows = []
def add(**kw): rows.append(kw)

for c in CHARS:
    if c["key"] == "EXTRAS": continue
    add(asset_id=f"IMG-{c['id']}", type="인물 시트", case=c["cases"], clip="", camera="", slot="", shoot="", dur="", method="IMAGE",
        plate="", last="", cast=c["ko"], must=c["must"] + (" / 변형: " + c["variants"] if c["variants"] else ""),
        p_first=SHEET_TEMPLATE.format(en=c["en"]), p_last="", p_video="", clue="", note="")
for p in PROPS:
    add(asset_id=f"IMG-{p['id']}", type="소품 시트", case="", clip="", camera="", slot="", shoot="", dur="", method="IMAGE",
        plate="", last="", cast=p["ko"], must=p["must"], p_first=PROP_TEMPLATE.format(en=p["en"]), p_last="", p_video="", clue="", note="")
for p in ALL_PLATES:
    add(asset_id=p["id"], type="장소 플레이트", case=p["used"], clip="", camera=p["cam"], slot="", shoot="", dur="", method="IMAGE EDIT",
        plate=p["base"], last="", cast=p["ko"], must=p["must"], p_first=p["en"], p_last="", p_video="", clue="", note="")
for s in STILLS:
    add(asset_id=s["id"], type=f"단서 정지 이미지({s['req']})", case=str(s["case"]), clip="", camera="", slot="", shoot="", dur="", method="IMAGE",
        plate=s["src"], last="", cast=s["ko"], must=s["must"], p_first=s["en"], p_last="", p_video="", clue="", note="")

METHOD_KO = {"VEO":"Veo(첫/끝 프레임)", "STATIC":"정지(플레이트+노이즈)", "POST":"플레이트+후반 효과", "GAME":"게임이 그림(영상 없음)",
             "REUSE":"재사용", "COMP":"편집 합성"}
for case in CASES:
    for k in case["clips"]:
        keys = OVR.get((case["no"], k["clip"]), k["cast"])
        aid = f"V{case['no']:02d}-{k['clip']}"
        p_first = p_last = p_video = ""
        first_ref = k["plate"]
        if k["method"] in ("VEO", "COMP"):
            if k["first"]:
                p_first = FRAME_TMPL.format(plate=k["plate"], desc=k["first"], people=people_line(keys))
                first_ref = f"{aid}-F (플레이트 {k['plate']} 편집)"
            if k["last"]:
                p_last = FRAME_TMPL.format(plate=k["plate"], desc=k["last"], people=people_line(keys))
            p_video = k["action"] + (" Appearance (keep exactly): " + "; ".join(appearance(keys)) + "." if keys else "") + " " + TAIL
        elif k["method"] == "POST":
            p_video = "(후반 효과) " + k["action"]
        add(asset_id=aid, type="영상 클립", case=str(case["no"]), clip=k["clip"], camera=k["cam"], slot=k["slot"], shoot=k["dt"],
            dur=str(k["dur"]), method=METHOD_KO[k["method"]], plate=first_ref, last=(f"{aid}-L" if p_last else ""), cast=cast_ko(keys),
            must=k["must"], p_first=p_first, p_last=p_last, p_video=p_video, clue=k["clue"], note=k["note"])

COLS = [("asset_id","ID"),("type","종류"),("case","사건"),("clip","클립"),("camera","카메라"),("slot","시간대 버튼"),("shoot","촬영 일시"),
        ("dur","길이(초)"),("method","제작 방식"),("plate","첫 프레임/원본"),("last","끝 프레임"),("cast","인물·대상"),("must","반드시 보여야 할 것"),
        ("p_first","프롬프트: 첫 프레임/이미지(EN)"),("p_last","프롬프트: 끝 프레임(EN)"),("p_video","프롬프트: 영상(EN)"),("clue","단서 id"),("note","메모")]

os.makedirs(OUT, exist_ok=True)
with open(os.path.join(OUT, "release_assets.csv"), "w", newline="", encoding="utf-8-sig") as f:
    w = csv.writer(f); w.writerow([c[1] for c in COLS])
    for r in rows: w.writerow([r[c[0]] for c in COLS])

# xlsx
from openpyxl import Workbook
from openpyxl.styles import Font, Alignment, PatternFill
wb = Workbook(); first = True
groups = [("인물·소품", lambda r: r["type"] in ("인물 시트","소품 시트")), ("장소 플레이트", lambda r: r["type"]=="장소 플레이트"),
          ("영상 클립", lambda r: r["type"]=="영상 클립"), ("단서 정지 이미지", lambda r: r["type"].startswith("단서"))]
widths = {"ID":13,"종류":12,"사건":8,"클립":6,"카메라":9,"시간대 버튼":12,"촬영 일시":18,"길이(초)":7,"제작 방식":16,"첫 프레임/원본":22,"끝 프레임":12,
          "인물·대상":24,"반드시 보여야 할 것":45,"프롬프트: 첫 프레임/이미지(EN)":70,"프롬프트: 끝 프레임(EN)":60,"프롬프트: 영상(EN)":80,"단서 id":18,"메모":40}
for name, flt in groups:
    ws = wb.active if first else wb.create_sheet(); first = False
    ws.title = name
    ws.append([c[1] for c in COLS])
    for r in rows:
        if flt(r): ws.append([r[c[0]] for c in COLS])
    for i, (_, h) in enumerate(COLS, 1):
        col = ws.cell(1, i).column_letter; ws.column_dimensions[col].width = widths.get(h, 14)
        ws.cell(1, i).font = Font(bold=True, color="FFFFFF"); ws.cell(1, i).fill = PatternFill("solid", fgColor="333333")
    for row in ws.iter_rows(min_row=2):
        for cell in row: cell.alignment = Alignment(wrap_text=True, vertical="top")
    ws.freeze_panes = "B2"
wb.save(os.path.join(OUT, "release_assets.xlsx"))

# markdown
import json
json.dump(rows, open("/tmp/rows.json","w"), ensure_ascii=False)
def md():
    L = []
    A = L.append
    A(open(os.path.join(os.path.dirname(__file__), "intro.md"), encoding="utf-8").read())
    A("\n## 2. 인물 레퍼런스 시트 (이미지 모델)\n")
    A("한 인물당 시트 1장. 이 시트를 이후 모든 첫/끝 프레임 편집에 함께 첨부한다. 아래 영어 고정 문구는 영상 프롬프트에도 그대로 들어가 있다.\n")
    for c in CHARS:
        if c["key"] == "EXTRAS":
            A(f"### {c['id']} {c['ko']}\n- {c['must']}\n- 각 클립 프롬프트 안에 외형을 직접 적었다(시트 불필요).\n"); continue
        A(f"### {c['id']} {c['ko']} · 등장 사건 {c['cases']}\n- 꼭 지킬 것: {c['must']}")
        if c["variants"]: A(f"- 변형: {c['variants']}")
        A("```\n" + SHEET_TEMPLATE.format(en=c["en"]) + "\n```\n")
    A("\n### 변형 문구 (해당 클립 프롬프트에 이미 반영됨)\n")
    for k, v in VAR.items(): A(f"- `{k}`: {v}")
    A("\n## 3. 소품 레퍼런스 (이미지 모델)\n")
    for p in PROPS:
        A(f"### {p['id']} {p['ko']}\n- 꼭 지킬 것: {p['must']}\n```\n" + PROP_TEMPLATE.format(en=p["en"]) + "\n```\n")
    A("\n## 4. 장소 플레이트 (카메라별 고정 구도 키프레임)\n")
    A("플레이트는 \"사람 없는 기준 화면\"이다. 같은 카메라의 모든 클립이 이 화면과 같은 구도여야 한다. 기존 키프레임(repo `assets/keyframes/...`)을 이미지 모델에 넣고 편집해서 만든다. 낮·눈 변형은 반드시 밤 플레이트를 편집해서 만들고, 완성 후 `kfcheck.py`로 원본과 구도를 비교한다.\n")
    for p in ALL_PLATES:
        A(f"### {p['id']} · {p['cam']} {p['ko']}\n- 원본: `{p['base']}` · 쓰는 곳: {p['used']}")
        if p["must"]: A(f"- 꼭 보여야 할 것: {p['must']}")
        A("```\n" + p["en"] + "\n```\n")
    A("\n## 5. 사건별 클립\n")
    A("표의 `방식`: **Veo** = 첫 프레임(+끝 프레임)으로 Veo 생성 · **정지** = 플레이트를 8초 영상으로(움직임 없음, 게임 필터가 노이즈를 얹음) · **후반** = 플레이트 + 깜빡임·센서 조명 같은 단순 효과(ffmpeg/편집 툴) · **게임** = 영상 없음(「録画なし」) · **재사용** = 다른 클립 파일 그대로.\n")
    A("Veo 클립마다 영상 프롬프트 끝에 고정 카메라 문장(§1.3)과 인물 외형 고정 문구가 이미 붙어 있다. 첫/끝 프레임 프롬프트에는 해당 인물 시트와 플레이트를 함께 첨부한다.\n")
    mk = {"Veo(첫/끝 프레임)":"Veo","정지(플레이트+노이즈)":"정지","플레이트+후반 효과":"후반","게임이 그림(영상 없음)":"게임","재사용":"재사용","편집 합성":"편집"}
    for case in CASES:
        A(f"\n### 사건 {case['no']} · {case['title']}\n- 날짜: {case['date']} · 카메라: {case['cams']} · 시간대: {case['slots']}\n- {case['note']}\n")
        A("| 클립 | 카메라 | 버튼 | 촬영 일시 | 초 | 방식 | 첫 프레임 | 장면에서 꼭 보여야 할 것 | 단서 |\n|---|---|---|---|---|---|---|---|---|")
        crs = [r for r in rows if r["type"]=="영상 클립" and r["case"]==str(case["no"])]
        for r in crs:
            A(f"| {r['clip']} | {r['camera']} | {r['slot']} | {r['shoot']} | {r['dur']} | {mk[r['method']]} | {r['plate']} | {r['must']} | {r['clue']} |")
        A("")
        for r in crs:
            if not (r["p_first"] or r["p_last"] or r["p_video"]): continue
            A(f"#### {r['asset_id']} · {r['camera']} {r['slot']} ({mk[r['method']]})")
            A(f"- 인물: {r['cast'] or '없음'}")
            if r["note"]: A(f"- 메모: {r['note']}")
            if r["p_first"]: A("- 첫 프레임 (이미지 편집, 플레이트 + 인물 시트 첨부)\n```\n" + r["p_first"] + "\n```")
            if r["p_last"]: A("- 끝 프레임 (이미지 편집)\n```\n" + r["p_last"] + "\n```")
            if r["p_video"]: A(("- 영상 (Veo, 첫 프레임 = " + r["plate"] + (", 끝 프레임 = " + r["last"] if r["last"] else "") + ")") if mk[r['method']] in ("Veo","편집") else "- 후반 효과")
            if r["p_video"]: A("```\n" + r["p_video"] + "\n```")
            A("")
    A("\n## 6. 단서 확대 정지 이미지\n")
    A("v7 원칙: 단서 카드의 확대 이미지는 영상에 있던 것을 읽기 쉽게 보여 주는 것이지 새 정보를 그려 넣는 것이 아니다. 그래서 수첩은 **이미지를 먼저 만들고 그 이미지를 영상에 합성**하는 순서로 한다(영상과 카드가 반드시 일치).\n")
    for s in STILLS:
        A(f"### {s['id']} · {s['ko']} ({s['req']})\n- 원본 위치: {s['src']}\n- {s['must']}\n```\n{s['en']}\n```\n")
    A(open(os.path.join(os.path.dirname(__file__), "bgm.md"), encoding="utf-8").read())
    return "\n".join(L)
open(os.path.join(OUT, "RELEASE_PROMPTS.md"), "w", encoding="utf-8").write(md())

# counts
from collections import Counter
cnt = Counter(r["method"] for r in rows if r["type"]=="영상 클립")
print(cnt, len([r for r in rows if r["type"]=="영상 클립"]), len(rows))
print("frames", sum(1 for r in rows if r["p_first"] and r["type"]=="영상 클립"), sum(1 for r in rows if r["p_last"]))
