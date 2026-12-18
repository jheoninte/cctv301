extends Node
## Autoload "Ads": the rewarded ad behind the investigation hint button, and
## one interstitial shown only after a case is solved (never mid-investigation).
## Paid players skip the interstitial and can use hints without requesting an ad.
##
## Mobile ads use the PoingGodotAdMob singleton. iOS also uses the ATT plugin.
## Start-up order: consent form if required (UMP) -> consent_finished ->
## MobileAds.initialize -> preload ads. The App Tracking Transparency prompt is
## NOT asked at launch: it comes right before the first ad is shown (a hint
## or the post-case interstitial), so the game opens without a system popup.
## The first screen waits for consent_finished so the prologue does not start
## under the consent form. Without the native plugin it is done at once.
## Debug builds use Google's test unit, release builds the real one.
##
## show_rewarded(done) always calls done(result) exactly once:
##   "rewarded"    the player watched to the end
##   "skipped"     the ad was closed before the reward
##   "unavailable" no ad (not loaded, failed to show); a new one starts loading
## Only automated smoke tests may simulate a reward without a native ad.

signal ready_changed
signal consent_finished

const REWARDED_UNIT := "ca-app-pub-6762072012517736/6178990299"
const TEST_REWARDED_UNIT := "ca-app-pub-3940256099942544/1712485313"  # Google iOS test unit
## Interstitial after a solved case (debug builds use Google's test unit).
const INTERSTITIAL_UNIT := "ca-app-pub-6762072012517736/4514535351"  # cctv301_interstitial_case_solved
const TEST_INTERSTITIAL_UNIT := "ca-app-pub-3940256099942544/4411468910"  # Google iOS test unit
const ANDROID_REWARDED_UNIT := "ca-app-pub-6762072012517736/3417796288"
const ANDROID_INTERSTITIAL_UNIT := "ca-app-pub-6762072012517736/1511807349"
const ANDROID_TEST_REWARDED_UNIT := "ca-app-pub-3940256099942544/5224354917"
const ANDROID_TEST_INTERSTITIAL_UNIT := "ca-app-pub-3940256099942544/1033173712"
const PLUGIN := "PoingGodotAdMob"
const RETRY_SEC := 30.0
const CONSENT_TIMEOUT_SEC := 8.0  # give up on a slow consent check (not on a visible form)

var consent_done := false
var _tracking_started := false
var _form_showing := false

var _initialized := false
var _loading := false
var _ad: RewardedAd = null
var _loader: RewardedAdLoader = null
var _inter: InterstitialAd = null
var _inter_loader: InterstitialAdLoader = null
var _inter_loading := false


func _ready() -> void:
	if not has_native():
		consent_done = true
		if OS.get_name() in ["iOS", "Android"]:
			# A store build without the AdMob plugin shows no ads at all: make
			# that visible in Analytics instead of failing silently.
			push_warning("Ads: AdMob plugin missing in this mobile build")
			Analytics.log_event("ads_plugin_missing", {"debug": OS.is_debug_build()})
		return
	# ATT must be asked while the app is active, so wait a moment after launch.
	get_tree().create_timer(0.8).timeout.connect(_request_consent)


func has_native() -> bool:
	return Engine.has_singleton(PLUGIN) and OS.get_name() in ["iOS", "Android"]


func unit_id() -> String:
	if OS.get_name() == "Android":
		return ANDROID_TEST_REWARDED_UNIT if OS.is_debug_build() else ANDROID_REWARDED_UNIT
	return TEST_REWARDED_UNIT if OS.is_debug_build() else REWARDED_UNIT


func _simulates_reward() -> bool:
	return not has_native() and OS.is_debug_build() and "--smoke" in OS.get_cmdline_user_args()


func is_ready() -> bool:
	return _ad != null or _simulates_reward()


## Start loading an ad now if none is loaded or loading (e.g. after a failure).
func preload_ad() -> void:
	_load()


func interstitial_unit() -> String:
	if OS.get_name() == "Android":
		return ANDROID_TEST_INTERSTITIAL_UNIT if OS.is_debug_build() else ANDROID_INTERSTITIAL_UNIT
	return TEST_INTERSTITIAL_UNIT if OS.is_debug_build() else INTERSTITIAL_UNIT


## After a solved case: show one interstitial, then done(). Calls done() at
## once when there is nothing to show (bought no-ads, no ad loaded, no unit).
func show_after_case(done: Callable) -> void:
	if Store.no_ads() or _inter == null:
		Analytics.log_event("interstitial_skipped", {"reason": "no_ads" if Store.no_ads() else "not_loaded"})
		done.call()
		_load_interstitial()
		return
	var ad := _inter
	_inter = null
	var finished := [false]
	var finish := func() -> void:
		if finished[0]:
			return
		finished[0] = true
		ad.destroy()
		done.call()
		_load_interstitial()
	var callbacks := FullScreenContentCallback.new()
	callbacks.on_ad_dismissed_full_screen_content = finish
	callbacks.on_ad_failed_to_show_full_screen_content = func(error: AdError) -> void:
		_log_show_error("interstitial", error)
		finish.call()
	ad.full_screen_content_callback = callbacks
	Analytics.log_event("interstitial_shown")
	ask_tracking_then(func() -> void: ad.show())


func show_rewarded(done: Callable) -> void:
	if _simulates_reward():
		done.call("rewarded")
		return
	if _ad == null:
		done.call("unavailable")
		_load()
		return
	var ad := _ad
	_ad = null
	var earned := [false]
	var finished := [false]
	var finish := func(result: String) -> void:
		if finished[0]:
			return
		finished[0] = true
		ad.destroy()
		if done.is_valid():
			done.call(result)
		_load()
	var callbacks := FullScreenContentCallback.new()
	callbacks.on_ad_dismissed_full_screen_content = func() -> void:
		finish.call("rewarded" if earned[0] else "skipped")
	callbacks.on_ad_failed_to_show_full_screen_content = func(error: AdError) -> void:
		_log_show_error("rewarded", error)
		finish.call("unavailable")
	ad.full_screen_content_callback = callbacks
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void:
		earned[0] = true
	ready_changed.emit()
	ask_tracking_then(func() -> void: ad.show(listener))


# --- start-up --------------------------------------------------------------

func _request_consent() -> void:
	get_tree().create_timer(CONSENT_TIMEOUT_SEC).timeout.connect(func() -> void:
		if not _form_showing:
			_start_ads())
	var info := UserMessagingPlatform.consent_information
	info.update(ConsentRequestParameters.new(),
		func() -> void:
			if info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED \
					and info.get_is_consent_form_available():
				UserMessagingPlatform.load_consent_form(
					func(form: ConsentForm) -> void:
						_form_showing = true
						form.show(func(_error: FormError) -> void: _start_ads()),
					func(_error: FormError) -> void: _start_ads())
			else:
				_start_ads(),
		func(_error: FormError) -> void: _start_ads())


func _start_ads() -> void:
	if _tracking_started:
		return
	_tracking_started = true
	_finish_consent()
	_initialize()


## App Tracking Transparency prompt, asked once (iOS remembers the answer)
## right before the first ad, then next() runs. Without the ATT plugin, or
## when already answered, next() runs at once.
func ask_tracking_then(next: Callable) -> void:
	if not Engine.has_singleton("ATT"):
		next.call()
		return
	var att := Engine.get_singleton("ATT")
	# iOS ignores the request while the app is not active yet: then the
	# status stays "not determined" and we ask again a moment later.
	for attempt in 3:
		if int(att.get_status()) != 0:
			break
		att.request()
		var waited := 0.0
		while att.is_requesting() and waited < 300.0:
			await get_tree().create_timer(0.25).timeout
			waited += 0.25
		if int(att.get_status()) == 0:
			await get_tree().create_timer(1.0).timeout
	Analytics.set_ad_personalization(int(att.get_status()) == 3)
	next.call()


func _finish_consent() -> void:
	if consent_done:
		return
	consent_done = true
	consent_finished.emit()


func _initialize() -> void:
	if _initialized:
		return
	_initialized = true
	MobileAds.set_request_configuration(RequestConfiguration.new())
	var on_init := OnInitializationCompleteListener.new()
	on_init.on_initialization_complete = func(_status: InitializationStatus) -> void:
		print("Ads: initialized (%s units)" % ("test" if OS.is_debug_build() else "real"))
		# att: -1 no plugin, 0 not asked yet, 1 restricted, 2 denied, 3 allowed
		var att := int(Engine.get_singleton("ATT").get_status()) if Engine.has_singleton("ATT") else -1
		Analytics.log_event("ads_initialized", {"debug": OS.is_debug_build(), "att": att})
		_load()
		_load_interstitial()
	MobileAds.initialize(on_init)


func _load() -> void:
	var unit := unit_id()
	if not _initialized or _loading or _ad != null or unit.is_empty():
		return
	_loading = true
	if _loader == null:
		_loader = RewardedAdLoader.new()
	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: RewardedAd) -> void:
		_loading = false
		_ad = ad
		ready_changed.emit()
	callback.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		_loading = false
		_log_load_error("rewarded", error)
		ready_changed.emit()
		get_tree().create_timer(RETRY_SEC).timeout.connect(_load)
	_loader.load(unit, AdRequest.new(), callback)


func _load_interstitial() -> void:
	if not _initialized or _inter_loading or _inter != null or Store.no_ads() or interstitial_unit() == "":
		return
	_inter_loading = true
	if _inter_loader == null:
		_inter_loader = InterstitialAdLoader.new()
	var callback := InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: InterstitialAd) -> void:
		_inter_loading = false
		_inter = ad
	callback.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		_inter_loading = false
		_log_load_error("interstitial", error)
		get_tree().create_timer(RETRY_SEC).timeout.connect(_load_interstitial)
	_inter_loader.load(interstitial_unit(), AdRequest.new(), callback)


# --- diagnostics -------------------------------------------------------------
# Why an ad did not load shows up in the Xcode console and in Firebase
# Analytics (event ad_load_failed). Common iOS codes: 1 invalid request (bad
# unit / app ID), 3 no fill (new or unreviewed AdMob app, low demand),
# 0 internal error, 2 network error.

## Load failures repeat every RETRY_SEC; send the same code once per run.
var _logged_codes := {}


func _log_load_error(kind: String, error: LoadAdError) -> void:
	var code := error.code if error != null else -1
	var message := error.message if error != null else ""
	print("Ads: %s load failed, code %d: %s" % [kind, code, message])
	var key := "%s:%d" % [kind, code]
	if _logged_codes.has(key):
		return
	_logged_codes[key] = true
	Analytics.log_event("ad_load_failed", {"format": kind, "code": code, "message": message.left(90)})


func _log_show_error(kind: String, error: AdError) -> void:
	var code := error.code if error != null else -1
	var message := error.message if error != null else ""
	print("Ads: %s show failed, code %d: %s" % [kind, code, message])
	Analytics.log_event("ad_show_failed", {"format": kind, "code": code, "message": message.left(90)})
