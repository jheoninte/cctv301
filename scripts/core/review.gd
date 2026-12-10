class_name Review
extends RefCounted
## App Store reviews: the system review prompt once after Case 1 and once after
## Case 2 are solved, and the 応援する button in Options (the store's review page).
## The prompt itself is iOS's SKStoreReviewController (via the "Share" plugin);
## iOS decides whether it actually shows (at most 3 times a year).

const ASK_AFTER := ["case01", "case02"]
const PLUGIN := "Share"
## ASC app id of 防犯カメラ 301号室 (jp.interest.cctv301).
const APP_ID := "6845007772"
const WRITE_URL := "https://apps.apple.com/app/id" + APP_ID + "?action=write-review"


## True when solving this case should bring up the review prompt (not asked yet).
static func should_ask(case_id: String, asked: Array) -> bool:
	return ASK_AFTER.has(case_id) and not asked.has(case_id)


## The system prompt (iOS only; elsewhere nothing happens). Returns whether it was requested.
static func request() -> bool:
	if Engine.has_singleton(PLUGIN) and Engine.get_singleton(PLUGIN).has_method("request_review"):
		Engine.get_singleton(PLUGIN).request_review()
		return true
	return false


## 応援する: the App Store page with the review sheet open.
static func open_store_page() -> void:
	OS.shell_open(WRITE_URL)
