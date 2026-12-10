extends Node
## Autoload "Ads": the rewarded ad behind the investigation hint button, and
## one interstitial shown only after a case is solved (never mid-investigation).
## Players who bought 広告なし＋ヒント無制限 (Store.no_ads()) see neither.
##
## iOS only, through the poing-studios AdMob plugin (native singleton
## "PoingGodotAdMob") and our ATT plugin (singleton "ATT", ios/plugins/att).
## Start-up order: consent form if required (UMP) -> consent_finished ->
## MobileAds.initialize -> preload ads. The App Tracking Transparency prompt is
## NOT asked at launch: it comes right before the first ad is shown (a hint
## or the post-case interstitial), so the game opens without a system popup.
## The first screen waits for consent_finished so the prologue does not start
## under the consent form. Off iOS (or without the plugin) it is done at once.
## Debug builds use Google's test unit, release builds the real one.
##
## show_rewarded(done) always calls done(result) exactly once:
##   "rewarded"    the player watched to the end
##   "skipped"     the ad was closed before the reward
##   "unavailable" no ad (not loaded, failed to show); a new one starts loading
## The hint needs "rewarded". Debug builds without the native plugin (editor,
## desktop, smoke tests) stand in for the ad and reward at once; release builds
## without ads give no reward.

signal ready_changed
signal consent_finished

const REWARDED_UNIT := "ca-app-pub-6762072012517736/6178990299"
const TEST_REWARDED_UNIT := "ca-app-pub-3940256099942544/1712485313"  # Google iOS test unit
## Interstitial after a solved case (debug builds use Google's test unit).
const INTERSTITIAL_UNIT := "ca-app-pub-6762072012517736/4514535351"  # cctv301_interstitial_case_solved
const TEST_INTERSTITIAL_UNIT := "ca-app-pub-3940256099942544/4411468910"  # Google iOS test unit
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
		return
	# ATT must be asked while the app is active, so wait a moment after launch.
	get_tree().create_timer(0.8).timeout.connect(_request_consent)


func has_native() -> bool:
	return Engine.has_singleton(PLUGIN) and OS.get_name() == "iOS"


func unit_id() -> String:
	return TEST_REWARDED_UNIT if OS.is_debug_build() else REWARDED_UNIT


## Debug stand-in for the ad where there is no native plugin.
func is_debug_stand_in() -> bool:
	return not has_native() and OS.is_debug_build()


func is_ready() -> bool:
	return _ad != null or is_debug_stand_in()


## Start loading an ad now if none is loaded or loading (e.g. after a failure).
func preload_ad() -> void:
	_load()


func interstitial_unit() -> String:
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
	callbacks.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
		finish.call()
	ad.full_screen_content_callback = callbacks
	Analytics.log_event("interstitial_shown")
	ask_tracking_then(func() -> void: ad.show())


func show_rewarded(done: Callable) -> void:
	if is_debug_stand_in():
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
		done.call(result)
		_load()
	var callbacks := FullScreenContentCallback.new()
	callbacks.on_ad_dismissed_full_screen_content = func() -> void:
		finish.call("rewarded" if earned[0] else "skipped")
	callbacks.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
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
		_load()
		_load_interstitial()
	MobileAds.initialize(on_init)


func _load() -> void:
	if not _initialized or _loading or _ad != null:
		return
	_loading = true
	if _loader == null:
		_loader = RewardedAdLoader.new()
	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: RewardedAd) -> void:
		_loading = false
		_ad = ad
		ready_changed.emit()
	callback.on_ad_failed_to_load = func(_error: LoadAdError) -> void:
		_loading = false
		ready_changed.emit()
		get_tree().create_timer(RETRY_SEC).timeout.connect(_load)
	_loader.load(unit_id(), AdRequest.new(), callback)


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
	callback.on_ad_failed_to_load = func(_error: LoadAdError) -> void:
		_inter_loading = false
		get_tree().create_timer(RETRY_SEC).timeout.connect(_load_interstitial)
	_inter_loader.load(interstitial_unit(), AdRequest.new(), callback)
