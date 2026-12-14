extends RefCounted
## Content is data, so new visits and branches do not require UI rewrites.

static func catalog() -> Dictionary:
	var raw=JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	return raw if raw is Dictionary else {}

static func introduction(visit: Dictionary, flags: Dictionary) -> String:
	var text=str(visit["intro"])
	for branch in visit.get("returns", []):
		if flags.get(branch["flag"], "")==branch["value"]:
			return str(branch["text"])+"\n\n"+text
	return text

static func outcome(visit: Dictionary, recipe_id: String) -> Dictionary:
	if visit["outcomes"].has(recipe_id):
		return visit["outcomes"][recipe_id].duplicate(true)
	return visit["fallback"].duplicate(true)

static func ending(state: Dictionary) -> String:
	if int(state["trust"])>=10 and int(state["harm"])<=2:
		return "open_doors"
	if int(state["harm"])>=4:
		return "gilded_cage"
	return "unfinished_ledger"
