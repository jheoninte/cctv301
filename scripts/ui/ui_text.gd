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
	"to_clip": "この映像を見る",
	"close": "閉じる",
	"sound_on": "サウンド：オン",
	"sound_off": "サウンド：オフ",
	"next": "次へ",
	"tut_start": "調査開始",
	"tut_1_title": "カメラと時間を切り替える",
	"tut_1_text": "3台の防犯カメラに、6つの時間帯の映像が残っている。下のボタンでカメラと時刻を切り替えよう。",
	"tut_2_title": "異常をマークする",
	"tut_2_text": "気になる瞬間で「異常をマーク」。シークバーで巻き戻してもいい。正しい場面なら証拠になる。",
	"tut_3_title": "報告書で真相を答える",
	"tut_3_text": "証拠がそろったら右上の「報告書」へ。答えと、その根拠になる証拠を選んで提出しよう。",
}


static func t(key: String) -> String:
	return str(JA.get(key, key))
