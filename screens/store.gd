extends Control
## Store: Remove Ads, Premium, free hints via rewarded ad.


func _ready() -> void:
	var col := UI.screen_root(self)
	col.add_child(UI.app_bar("Store", func(): Router.back()))
	var content := UI.vbox(22)
	col.add_child(UI.scroll(UI.margin(content, 32, 8, 32, 40)))
	Monetization.wallet_changed.connect(Router.rebuild_current, CONNECT_ONE_SHOT)

	# Hints wallet: the whole card gives a hint.
	var free: bool = Monetization.ads_removed()
	var w := UI.hero(Color("b45309"), Color("8a3a06"), 260, func():
		Monetization.request_rewarded_hint(func(ok):
			if ok:
				Sfx.play("reward")
				Router.toast("+1 hint")), UI.art("bulb", 230), 230)
	w[1].add_child(UI.white(str(Monetization.hints()), 76))
	w[1].add_child(UI.white("hint" if Monetization.hints() == 1 else "hints", 26, false))
	w[1].add_child(UI.pill("Free hint" if free else "Watch ad · +1", Color.WHITE, Color("8a3a06"), 25, "gift" if free else "video"))
	content.add_child(w[0])

	content.add_child(_product("premium", "crown", Color("4a3192"), [["palette", "Themes"], ["chart", "Stats"], ["video", "No ads"]]))
	content.add_child(_product("remove_ads", "shield", Color("0b7a55"), [["bulb", "Hints"], ["heart", "Lives"], ["video", "No ads"]]))

	var restore := UI.button("Restore purchases", "ghost", 26)
	restore.pressed.connect(func():
		Monetization.restore_purchases()
		Router.toast("Purchases restored"))
	content.add_child(restore)
	content.add_child(UI.wrap_label("Demo build: no payment is taken.",
		21, "faint", HORIZONTAL_ALIGNMENT_CENTER))


func _product(id: String, art_name: String, color: Color, perks: Array) -> Control:
	var p: Dictionary = Monetization.PRODUCTS[id]
	var owned := Monetization.owns(id) or (id == "remove_ads" and Monetization.is_premium())
	var h := UI.hero(color, color.darkened(0.4), 316, func():
		if not owned:
			Monetization.purchase(id, func(ok):
				if ok:
					Sfx.play("reward")
					Router.toast(p.title + " unlocked")), UI.art(art_name, 220), 220)
	h[1].add_child(UI.fit(UI.white("Premium" if id == "premium" else p.title, 42)))
	var row := UI.hbox(18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for perk in perks:
		var c := UI.vbox(4)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip := UI.icon_chip(perk[0], Color(1, 1, 1, 0.2), 68)
		chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(chip)
		var l := UI.white(perk[1], 20, false)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
		row.add_child(c)
	h[1].add_child(row)
	h[1].add_child(UI.spacer(2))
	h[1].add_child(UI.pill("Owned ✓" if owned else p.price, Color.WHITE, color.darkened(0.3), 30))
	return h[0]
