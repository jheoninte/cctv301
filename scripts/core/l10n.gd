class_name L10n
extends RefCounted
## Game language. Japanese is the source; translations come from
## localization/strings.csv (keys like "ui.start", "case.case01.title").
## The language follows the OS unless explicitly selected in Options.
## `-- --lang=ko` on the command line overrides it (for testing).

const SUPPORTED := ["ja", "ko", "en", "zh_CN", "zh_TW",
	"fr", "de", "th", "vi", "id", "ru", "es_419",
	"pt_BR", "pl", "it", "tr", "uk", "cs", "ar"]
const RTL_LANGUAGE := "ar"
const FALLBACK := "en"

static var lang := ""
static var _ltr_tokens: RegEx


## Maps an OS locale ("ko_KR", "zh-Hant-TW", "zh_HK", "fr_FR") to a game language.
static func pick(os_locale: String) -> String:
	var l := os_locale.replace("-", "_").to_lower()
	var base := l.get_slice("_", 0)
	if base == "es":
		return "es_419"
	if base == "pt":
		return "pt_BR"
	if base == "in":
		return "id"
	if base in SUPPORTED:
		return base
	if base == "zh":
		var parts := l.split("_")
		if parts.has("hans"):
			return "zh_CN"
		for p in ["hant", "tw", "hk", "mo"]:
			if parts.has(p):
				return "zh_TW"
		return "zh_CN"
	return FALLBACK


## Chooses the language once at startup (autoload Loc calls this).
static func setup() -> void:
	var chosen := pick(OS.get_locale())
	# A language picked in オプション wins over the OS (read before autoloads).
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		var saved := str(cfg.get_value("general", "language", ""))
		if saved in SUPPORTED:
			chosen = saved
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			chosen = a.trim_prefix("--lang=")
	set_lang(chosen)


static func set_lang(code: String) -> void:
	lang = code if code in SUPPORTED else FALLBACK
	TranslationServer.set_locale("es" if lang == "es_419" else lang)


static func current() -> String:
	if lang == "":
		setup()
	return lang


## Translated text for `key`, or `fallback` (the Japanese source) when there is none.
static func t(key: String, fallback: String) -> String:
	if current() == "ja":
		return fallback
	var s := String(TranslationServer.translate(StringName(key)))
	if s == "" or s == key:
		return fallback
	if lang == RTL_LANGUAGE:
		return _isolate_recording_tokens(s)
	return keep_words(s) if lang == "ko" else s


static func _isolate_recording_tokens(s: String) -> String:
	if _ltr_tokens == null:
		_ltr_tokens = RegEx.create_from_string("(CAM-[0-9]+|[0-9]{1,2}:[0-9]{2}(?::[0-9]{2})?(?:[ \\t]*[→–-][ \\t]*[0-9]{1,2}:[0-9]{2}(?::[0-9]{2})?)?|[0-9]{4}[-/][0-9]{2}[-/][0-9]{2})")
	return _ltr_tokens.sub(s, "\u2066$1\u2069", true)


## Japanese / Chinese can break between any two characters, so a long line
## may leave one or two characters alone on the last row (「調査/員。」).
## Glue the last few characters of each paragraph with WORD JOINER (U+2060)
## so the final row always carries a few characters.
const TAIL_KEEP := 6


## Characters that must not start a line (kinsoku): the long-vowel mark, small
## kana and closing punctuation. ICU's default rules allow a break before
## ー and small kana (「ショルダ/ーバッグ」), so they get glued to the character before.
const NO_LINE_START := "ー々ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮヵヶ、。，．・：；？！）」』】〕〉》”"


static func keep_tail(s: String) -> String:
	if not (current() in ["ja", "zh_CN", "zh_TW"]):
		return s
	s = s.replace("\u2060", "")  # idempotent: start from the plain text
	var out := PackedStringArray()
	for para in s.split("\n"):
		if para.length() < TAIL_KEEP * 2 or para.right(TAIL_KEEP).contains(" "):
			out.append(para)
			continue
		var head := para.left(para.length() - TAIL_KEEP)
		var tail := para.right(TAIL_KEEP)
		var glued := ""
		for i in tail.length():
			glued += tail[i]
			if i < tail.length() - 1:
				glued += "\u2060"
		out.append(head + glued)
	var glued_text := _glue_no_start("\n".join(out))
	return _glue_phrases(glued_text) if current() == "ja" else glued_text


static func _glue_no_start(s: String) -> String:
	var out := ""
	for i in s.length():
		var ch := s[i]
		if i > 0 and not (s[i - 1] in [" ", "\n", "\u2060"]):
			# Kinsoku characters, and katakana words (「ショルダーバッグ」) kept whole.
			if NO_LINE_START.contains(ch) or (_is_katakana(ch) and _is_katakana(s[i - 1])):
				out += "\u2060"
		out += ch
	return out


## Japanese has no spaces, and without a word dictionary the line breaker splits
## anywhere (「食い違ってい/る」). Keep phrases whole instead: a line may break only
## where a run of hiragana (okurigana, particles) ends and a new word begins, or
## after punctuation. A phrase longer than PHRASE_MAX may still break inside.
const PHRASE_MAX := 12
const PARTICLES := "がをにはでとのもへや"
const BREAK_AFTER := "、。，．！？）」』】 \n"


static func _glue_phrases(s: String) -> String:
	var out := ""
	var run := 0
	var hira_run := 0
	for i in s.length():
		var ch := s[i]
		if ch == "\u2060" or i == 0:
			out += ch
			continue
		var prev := s[i - 1]
		if prev == "\u2060" and i > 1:
			prev = s[i - 2]
		var cjk := _is_cjk(ch)
		# A lone hiragana after a kanji is okurigana inside a word (食い違う), unless
		# it is a particle (映像と / 住人が): only then does the phrase end there.
		var phrase_end: bool = _is_hiragana(prev) and not _is_hiragana(ch) \
			and (hira_run >= 2 or PARTICLES.contains(prev))
		var can_break: bool = BREAK_AFTER.contains(prev) or not cjk or not _is_cjk(prev) \
			or phrase_end or run >= PHRASE_MAX
		hira_run = hira_run + 1 if _is_hiragana(ch) else 0
		if can_break:
			run = 0
		elif s[i - 1] != "\u2060":
			out += "\u2060"
		run += 1
		out += ch
	return out


static func _is_hiragana(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return c >= 0x3041 and c <= 0x309F


static func _is_cjk(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return (c >= 0x3041 and c <= 0x30FF) or (c >= 0x4E00 and c <= 0x9FFF) or c == 0x3005


static func _is_katakana(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return c >= 0x30A1 and c <= 0x30FC and c != 0x30FB  # not the middle dot ・


## Korean wraps between words, not between syllables: put a WORD JOINER
## (U+2060) between neighbouring Hangul syllables so the line breaker keeps
## each word whole (like CSS word-break: keep-all).
static func keep_words(s: String) -> String:
	var out := ""
	var prev_hangul := false
	for ch in s:
		var hangul := ch.unicode_at(0) >= 0xAC00 and ch.unicode_at(0) <= 0xD7A3
		if hangul and prev_hangul:
			out += "\u2060"
		out += ch
		prev_hangul = hangul
	return out


## Replaces the player-facing text of a parsed case.json in place.
## Keys match tools/l10n_extract.py.
static func localize_case(d: Dictionary) -> void:
	if current() == "ja":
		return
	var k := "case.%s" % str(d.get("id", ""))
	d["title"] = t(k + ".title", str(d.get("title", "")))
	var brief: Array = d.get("briefing", [])
	for i in brief.size():
		brief[i] = t("%s.briefing.%d" % [k, i], str(brief[i]))
	for cam in d.get("cameras", []):
		cam["name"] = t("%s.camera.%s.name" % [k, cam.get("id", "")], str(cam.get("name", "")))
		if cam.get("archive", false):
			cam["label"] = t("%s.camera.%s.label" % [k, cam.get("id", "")], str(cam.get("label", "")))
	for clip in d.get("clips", []):
		clip["desc"] = t("%s.clip.%s.desc" % [k, clip.get("id", "")], str(clip.get("desc", "")))
	for clue in d.get("clues", []):
		var ck := "%s.clue.%s" % [k, clue.get("id", "")]
		clue["title"] = t(ck + ".title", str(clue.get("title", "")))
		clue["text"] = t(ck + ".text", str(clue.get("text", "")))
	for q in d.get("report", {}).get("questions", []):
		var qk := "%s.question.%s" % [k, q.get("id", "")]
		q["prompt"] = t(qk + ".prompt", str(q.get("prompt", "")))
		if q.has("topic"):
			q["topic"] = t(qk + ".topic", str(q["topic"]))
		for o in q.get("options", []):
			o["label"] = t("%s.option.%s" % [qk, o.get("id", "")], str(o.get("label", "")))
		if q.has("miss"):
			q["miss"] = t(qk + ".miss", str(q.get("miss", "")))
		if q.has("evidence_miss"):
			q["evidence_miss"] = t(qk + ".evidence_miss", str(q["evidence_miss"]))
	var recon: Array = d.get("reconstruction", [])
	for i in recon.size():
		if recon[i] is Dictionary:
			recon[i]["text"] = t("%s.recon.%d" % [k, i], str(recon[i].get("text", "")))
	var epi: Array = d.get("epilogue", [])
	for i in epi.size():
		epi[i] = t("%s.epilogue.%d" % [k, i], str(epi[i]))
	var verdicts: Dictionary = d.get("verdicts", {})
	for vk in verdicts:
		var v: Dictionary = verdicts[vk]
		v["title"] = t("%s.verdict.%s.title" % [k, vk], str(v.get("title", "")))
		v["text"] = t("%s.verdict.%s.text" % [k, vk], str(v.get("text", "")))


## Replaces the titles in data/cases/index.json in place.
static func localize_index(d: Dictionary) -> void:
	if current() == "ja":
		return
	for p in d.get("products", []):
		p["title"] = t("index.product.%s.title" % p.get("id", ""), str(p.get("title", "")))
	for c in d.get("cases", []):
		c["title"] = t("index.%s.title" % c.get("id", ""), str(c.get("title", "")))
		if c.has("teaser"):
			c["teaser"] = t("index.%s.teaser" % c.get("id", ""), str(c["teaser"]))
	for a in d.get("acts", []):
		a["label"] = t("index.act%d.label" % int(a.get("act", 0)), str(a.get("label", "")))
		a["name"] = t("index.act%d.name" % int(a.get("act", 0)), str(a.get("name", "")))
