class_name Profile
## Player profile: the chosen avatar. Avatars are drawn in code (ui/avatar.gd).
## The choice is kept in settings ("avatar" + "avatar_at", a unix time) and,
## on the web build, in the Baniantree account cloud save; the newer choice wins.

const AVATARS := [
	["fox", "Fox"], ["cat", "Cat"], ["owl", "Owl"], ["panda", "Panda"],
	["bear", "Bear"], ["penguin", "Penguin"], ["frog", "Frog"], ["bunny", "Bunny"],
	["tiger", "Tiger"], ["elephant", "Elephant"], ["robot", "Robot"], ["koala", "Koala"],
]
const DEFAULT := "fox"


static func ids() -> Array:
	var out: Array = []
	for a in AVATARS:
		out.append(a[0])
	return out


static func is_valid(id: String) -> bool:
	return id in ids()


static func name_of(id: String) -> String:
	for a in AVATARS:
		if a[0] == id:
			return a[1]
	return ""


static func merge(local_id: String, local_at: int, remote_id, remote_at) -> Dictionary:
	## Picks the avatar to keep after loading a cloud save: the newer valid
	## choice. Returns {id, at, changed} (changed = local should be updated).
	var rid := String(remote_id) if remote_id != null else ""
	var rat := int(remote_at) if remote_at != null else 0
	if is_valid(rid) and rat > local_at:
		return {"id": rid, "at": rat, "changed": rid != local_id or rat != local_at}
	return {"id": local_id if is_valid(local_id) else DEFAULT, "at": local_at, "changed": false}
