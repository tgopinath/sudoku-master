extends Node
## Dev check: report Controls wider than the viewport (horizontal overflow).
static func scan(root: Node, vw: float) -> Array:
	var out := []
	for c in root.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and c.get_global_rect().end.x > vw + 2 and not (c.get_parent() is ScrollContainer and c.get_parent().horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED):
			out.append("%s %s w=%d" % [c.get_class(), c.name, c.get_global_rect().end.x])
	return out
