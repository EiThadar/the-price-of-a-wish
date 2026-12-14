extends RefCounted
const Story=preload("res://scripts/story.gd")

static func resolve(state: Dictionary, data: Dictionary, advice: bool=false) -> Dictionary:
	if advice and not state["phase"] in ["reading","crafting"]:
		return {"ok":false,"error":"An item is already waiting. Deliver it before serving another request."}
	if not advice and state["phase"]!="ready":
		return {"ok":false,"error":"There is no item ready to deliver."}
	var visit=data["visits"][int(state["visit"])]
	var id="advice" if advice else str(state["pending"]["id"])
	var result=Story.outcome(visit,id)
	result["recipe_name"]="A conversation, not a potion" if advice else state["pending"]["name"]
	result["visit_title"]=visit["title"]
	result["customer"]=visit["customer"]
	state["flags"][visit["flag"]]=result["flag"]
	state["score"]=int(state["score"])+int(result["score"])
	state["trust"]=int(state["trust"])+int(result["trust"])
	state["harm"]=int(state["harm"])+int(result["harm"])
	state["coins"]=int(state["coins"])+int(result["coins"])
	state["last_outcome"]=result
	state["history"].append(result.duplicate(true))
	state["phase"]="outcome"
	state["pending"]={}
	state["selected"]=[]
	return {"ok":true,"outcome":result}

static func advance(state: Dictionary, data: Dictionary) -> bool:
	if state["phase"]!="outcome":
		return false
	state["visit"]=int(state["visit"])+1
	state["phase"]="ending" if int(state["visit"])>=data["visits"].size() else "reading"
	state["last_outcome"]={}
	for id in state["inventory"]:
		state["inventory"][id]=mini(12,int(state["inventory"][id])+1)
	return true

static func buy(state: Dictionary, id: String, price: int) -> bool:
	if id in state["upgrades"] or int(state["coins"])<price:
		return false
	state["coins"]=int(state["coins"])-price
	state["upgrades"].append(id)
	if id=="drawers":
		for ingredient in state["inventory"]:
			state["inventory"][ingredient]=mini(12,int(state["inventory"][ingredient])+2)
	return true
