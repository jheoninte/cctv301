class_name UiText
extends RefCounted
## All fixed UI strings (Japanese). Case-specific text lives in case.json.
## Later: move to Godot translation CSV if we add more languages.

const JA := {
	"app_title": "CCTV 301",
	"app_subtitle": "防犯カメラ映像から、真相を見つけ出せ。",
	"start": "調査を始める",
	"briefing_header": "依頼",
	"go_footage": "映像を確認する",
	"evidence_count": "証拠 %d",
	"to_report": "報告書",
	"mark": "● 異常をマーク",
	"mark_new": "証拠を発見：%s",
	"mark_already": "記録済みの異常です",
	"mark_none": "異常は見つからなかった",
	"play": "▶",
	"pause": "❚❚",
	"replay": "↺",
	"board": "証拠ボード",
	"board_empty": "まだ証拠がありません。気になる場面で「異常をマーク」を押そう。",
	"hint_label": "ヒント：★の映像を見直そう",
	"report_header": "調査報告書",
	"choose_answer": "回答を選択",
	"choose_evidence": "根拠となる証拠を選択",
	"evidence_label": "根拠",
	"need_evidence": "証拠がまだありません。映像に戻って証拠を集めよう。",
	"submit": "報告書を提出",
	"back": "戻る",
	"attempts": "提出 %d 回目",
	"reinvestigate": "再調査する",
	"case_closed": "事件解決",
	"to_title": "タイトルへ",
	"placeholder": "仮映像",
}


static func t(key: String) -> String:
	return str(JA.get(key, key))
