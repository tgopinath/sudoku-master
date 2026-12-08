extends Node
## Hints wallet, ads and purchases.
##
## Ads and billing go through a provider. Out of the box the game uses the
## built-in DEMO provider (a local "sponsored" card and a no-charge purchase
## confirmation) so every flow is playable offline. To go live, replace
## `_show_rewarded_provider`, `_show_interstitial_provider` and
## `_purchase_provider` with calls into an AdMob / Google Play Billing
## Android plugin — the rest of the game only talks to the public API below.

signal wallet_changed
signal purchased(product_id: String)

const START_HINTS := 3
const INTERSTITIAL_EVERY := 3          # completed games between interstitials
const INTERSTITIAL_MIN_GAP_SEC := 180
const PRODUCTS := {
	"remove_ads": {"title": "Remove Ads", "price": "₹129", "desc": "No interstitial ads. Rewarded hints become free."},
	"premium": {"title": "Sudoku Master Premium", "price": "₹249", "desc": "Coral, Violet and Amber themes, advanced statistics, and no ads."},
}

var _last_interstitial_ms := -10_000_000
var _active_game := false   # set by the game screen — never show ads while true


func _w() -> Dictionary:
	var w := Store.section("wallet")
	if not w.has("hints"):
		w["hints"] = START_HINTS
	return w


func hints() -> int:
	return int(_w().get("hints", START_HINTS))


func add_hints(n: int) -> void:
	_w()["hints"] = hints() + n
	Store.mark_dirty()
	wallet_changed.emit()


func use_hint() -> bool:
	if hints() <= 0:
		return false
	_w()["hints"] = hints() - 1
	Store.mark_dirty()
	wallet_changed.emit()
	return true


func owns(product_id: String) -> bool:
	return bool(_w().get("own_" + product_id, false))


func is_premium() -> bool:
	return owns("premium")


func ads_removed() -> bool:
	return owns("remove_ads") or is_premium()


func set_game_active(active: bool) -> void:
	_active_game = active


# ---------- Rewarded ads ----------

func request_rewarded_hint(on_done: Callable) -> void:
	## Grants +1 hint after a rewarded ad (or instantly when ads are removed).
	if ads_removed():
		add_hints(1)
		on_done.call(true)
		return
	_show_rewarded_provider(func(rewarded: bool):
		if rewarded:
			add_hints(1)
		on_done.call(rewarded))


# ---------- Interstitials ----------

func note_game_finished() -> void:
	_w()["finished_since_ad"] = int(_w().get("finished_since_ad", 0)) + 1
	Store.mark_dirty()


func maybe_interstitial(on_done: Callable) -> void:
	## Called only on screen transitions after a finished game — never mid-puzzle.
	var due := int(_w().get("finished_since_ad", 0)) >= INTERSTITIAL_EVERY
	var gap_ok := Time.get_ticks_msec() - _last_interstitial_ms > INTERSTITIAL_MIN_GAP_SEC * 1000
	if _active_game or ads_removed() or not due or not gap_ok:
		on_done.call()
		return
	_w()["finished_since_ad"] = 0
	_last_interstitial_ms = Time.get_ticks_msec()
	Store.mark_dirty()
	_show_interstitial_provider(on_done)


# ---------- Purchases ----------

func purchase(product_id: String, on_done: Callable) -> void:
	if owns(product_id):
		on_done.call(true)
		return
	_purchase_provider(product_id, func(ok: bool):
		if ok:
			_w()["own_" + product_id] = true
			Store.mark_dirty()
			wallet_changed.emit()
			purchased.emit(product_id)
		on_done.call(ok))


func restore_purchases() -> void:
	# Demo provider keeps ownership locally; a Play Billing provider would
	# query owned products here.
	wallet_changed.emit()


# ---------- Demo provider ----------

func _show_rewarded_provider(cb: Callable) -> void:
	var ad := preload("res://ui/demo_ad.gd").new()
	ad.setup(true, cb)
	Router.show_overlay(ad)


func _show_interstitial_provider(cb: Callable) -> void:
	var ad := preload("res://ui/demo_ad.gd").new()
	ad.setup(false, func(_r): cb.call())
	Router.show_overlay(ad)


func _purchase_provider(product_id: String, cb: Callable) -> void:
	var p: Dictionary = PRODUCTS[product_id]
	Router.confirm(p.title + " · " + p.price,
		p.desc + "\n\nDemo store: no money is charged in this build.",
		"Buy", "Cancel", cb)
