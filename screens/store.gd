extends Control
## Store: Remove Ads, Premium, free hints via rewarded ad.


func _ready() -> void:
	var col := UI.screen_root(self)
	col.add_child(UI.app_bar("Store", func(): Router.back()))
	var content := UI.vbox(22)
	col.add_child(UI.scroll(UI.margin(content, 32, 8, 32, 40)))
	Monetization.wallet_changed.connect(Router.rebuild_current, CONNECT_ONE_SHOT)

	# Hints wallet
	var hw := UI.hbox(20)
	hw.add_child(UI.tex("bulb", 64, "accent"))
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.label(UI.plural(Monetization.hints(), "hint"), 34, "text", true))
	t.add_child(UI.wrap_label("Earn more from achievements, daily streaks and the win-screen bonus.", 22, "muted"))
	hw.add_child(t)
	content.add_child(UI.card(hw, 28, 24))
	var free_txt := "Get a free hint" if Monetization.ads_removed() else "Watch an ad · +1 hint"
	var watch := UI.button(free_txt, "outline", 28, "video" if not Monetization.ads_removed() else "gift")
	watch.pressed.connect(func():
		Monetization.request_rewarded_hint(func(ok):
			if ok:
				Sfx.play("reward")
				Router.toast("+1 hint")))
	content.add_child(watch)

	content.add_child(UI.section_title("Upgrades"))
	content.add_child(_product("premium", "crown", ["Coral, Violet & Amber colour themes", "Advanced statistics", "Rewards without watching ads"]))
	content.add_child(_product("remove_ads", "shield", ["Hints and lives without watching ads", "Hide all ad buttons"]))

	var restore := UI.button("Restore purchases", "ghost", 26)
	restore.pressed.connect(func():
		Monetization.restore_purchases()
		Router.toast("Purchases restored"))
	content.add_child(restore)
	content.add_child(UI.wrap_label("Demo build: purchases are simulated locally and no payment is taken. Ads only play when you tap Watch ad.",
		21, "faint", HORIZONTAL_ALIGNMENT_CENTER))


func _product(id: String, icon_name: String, perks: Array) -> Control:
	var p: Dictionary = Monetization.PRODUCTS[id]
	var owned := Monetization.owns(id) or (id == "remove_ads" and Monetization.is_premium())
	var col := UI.vbox(14)
	var head := UI.hbox(18)
	head.add_child(UI.tex(icon_name, 52, "gold" if id == "premium" else "accent"))
	var tl := UI.label(p.title, 30, "text", true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(tl)
	col.add_child(head)
	for perk in perks:
		var r := UI.hbox(12)
		r.add_child(UI.tex("check", 30, "success"))
		r.add_child(UI.wrap_label(perk, 24, "text"))
		col.add_child(r)
	var b := UI.button("Owned ✓" if owned else "Buy · " + p.price, "secondary" if owned else "primary", 28)
	b.disabled = owned
	b.pressed.connect(func():
		Monetization.purchase(id, func(ok):
			if ok:
				Sfx.play("reward")
				Router.toast(p.title + " unlocked")))
	col.add_child(b)
	var card := UI.card(col, 28, 26)
	if id == "premium":
		var sb: StyleBoxFlat = card.get_theme_stylebox("panel")
		sb.border_color = Th.c.gold
		sb.set_border_width_all(3)
	return card
