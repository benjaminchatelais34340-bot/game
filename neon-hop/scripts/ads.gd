extends Node

## Pont vers le SDK CrazyGames (export web) avec mode mock dans l'editeur.
## Formats : "rewarded" (video recompense), "midgame" (interstitiel), "banner".

signal reward_granted
signal reward_failed

var sdk_ready := false
var _js = null


func _ready() -> void:
	if OS.has_feature("web"):
		_js = Engine.get_singleton("JavaScriptBridge")
		if _js != null:
			_js.eval("if (window.CrazyGames && CrazyGames.SDK) { CrazyGames.SDK.init(); }")
			sdk_ready = _js.eval("!!(window.CrazyGames && CrazyGames.SDK)") == true
			if sdk_ready:
				print("[ADS] SDK CrazyGames pret")


func show_banner() -> void:
	if sdk_ready:
		_js.eval("CrazyGames.SDK.ad.requestAd('banner')")
	else:
		print("[ADS mock] banner")


func request_midgame() -> void:
	if sdk_ready:
		_js.eval("CrazyGames.SDK.ad.requestAd('midgame')")
	else:
		print("[ADS mock] midgame (interstitiel)")


func request_rewarded() -> void:
	if not sdk_ready:
		print("[ADS mock] rewarded -> granted")
		reward_granted.emit()
		return
	_js.eval("window.__cgReward = 0; CrazyGames.SDK.ad.requestAd('rewarded', { adStarted: function(){}, adFinished: function(){ window.__cgReward = 1; }, adError: function(){ window.__cgReward = -1; } })")
	_poll_reward()


func _poll_reward() -> void:
	while true:
		await get_tree().create_timer(0.5).timeout
		var r = _js.eval("window.__cgReward || 0")
		if r == 1:
			reward_granted.emit()
			return
		if r == -1:
			reward_failed.emit()
			return
