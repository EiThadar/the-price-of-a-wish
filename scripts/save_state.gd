extends RefCounted
## Save paths are injectable so automated tests cannot overwrite a player save.
const VERSION=1

static func fresh(data: Dictionary) -> Dictionary:
	var inventory={}
	for id in data["ingredients"]:
		inventory[id]=7
	return {"version":VERSION,"visit":0,"phase":"reading","selected":[],"pending":{},
		"last_outcome":{},"inventory":inventory,"flags":{},"history":[],"upgrades":[],
		"coins":0,"score":0,"trust":0,"harm":0,"music":true,"sfx":true}

static func valid(s: Variant, data: Dictionary) -> bool:
	if not s is Dictionary:
		return false
	for key in ["version","visit","phase","selected","pending","last_outcome","inventory","flags","history","upgrades","coins","score","trust","harm","music","sfx"]:
		if not s.has(key):
			return false
	for key in ["version","visit","coins","score","trust","harm"]:
		if not s[key] is int and not s[key] is float:
			return false
		if float(s[key])!=float(int(s[key])):
			return false
	if not s["music"] is bool or not s["sfx"] is bool or not s["phase"] is String:
		return false
	if int(s["version"])!=VERSION or int(s["visit"])<0 or int(s["visit"])>data["visits"].size():
		return false
	if not s["phase"] in ["reading","crafting","ready","outcome","ending"]:
		return false
	if not s["inventory"] is Dictionary or not s["flags"] is Dictionary or not s["pending"] is Dictionary or not s["last_outcome"] is Dictionary:
		return false
	if not s["history"] is Array or not s["selected"] is Array or not s["upgrades"] is Array:
		return false
	if s["selected"].size()>2:
		return false
	var selected_ids=[]
	for id in s["selected"]:
		if not id is String or not data["ingredients"].has(id) or id in selected_ids:
			return false
		selected_ids.append(id)
	for id in s["upgrades"]:
		if not id in ["ledger","drawers","lamp"]:
			return false
	for record in s["history"]:
		if not record is Dictionary:
			return false
		for key in ["text","title","recipe_name","visit_title","customer"]:
			if not record.get(key) is String:
				return false
	if int(s["coins"])<0 or int(s["harm"])<0:
		return false
	for id in data["ingredients"]:
		if not s["inventory"].has(id) or not s["inventory"][id] is float and not s["inventory"][id] is int:
			return false
		if int(s["inventory"][id])<0 or int(s["inventory"][id])>999:
			return false
	if s["phase"]=="ending":
		return int(s["visit"])==data["visits"].size() and s["history"].size()==data["visits"].size()
	if int(s["visit"])>=data["visits"].size():
		return false
	var expected=int(s["visit"])+(1 if s["phase"]=="outcome" else 0)
	if s["history"].size()!=expected:
		return false
	if s["phase"]=="ready":
		for key in ["id","name","description"]:
			if not s["pending"].get(key) is String:
				return false
		var known=false
		for recipe in data["recipes"]:
			if recipe["id"]==s["pending"]["id"]: known=true
		if not known: return false
	if s["phase"]=="outcome" and (not s["last_outcome"].has("text") or not s["last_outcome"].has("title")):
		return false
	return true

static func write(s: Dictionary, path: String="user://wish_save.json") -> Error:
	var temp=path+".tmp"
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(s,"\t"))
	file.flush()
	file.close()
	# Keep the previous save as a recovery copy before replacing it.
	if FileAccess.file_exists(path):
		var backup_error=DirAccess.copy_absolute(path,path+".bak")
		if backup_error!=OK:
			return backup_error
	return DirAccess.rename_absolute(temp,path)

static func read(data: Dictionary, path: String="user://wish_save.json") -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok":false,"error":"No saved game yet. Start a new story."}
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK:
		return {"ok":false,"error":"This save contains invalid data. The original file has been kept; a previous save may be available as wish_save.json.bak."}
	var parsed=parser.data
	if not valid(parsed,data):
		return {"ok":false,"error":"This save cannot be read. Your original file has been kept. A previous save may be available as wish_save.json.bak."}
	return {"ok":true,"state":parsed}
