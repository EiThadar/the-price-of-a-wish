extends RefCounted
## Pure recipe validation: invalid input never changes inventory.

static func recipe_for(selection: Array, recipes: Array) -> Dictionary:
	if selection.size()!=2 or selection[0]==selection[1]:
		return {}
	var wanted=selection.duplicate()
	wanted.sort()
	for recipe in recipes:
		var pair=recipe["ingredients"].duplicate()
		pair.sort()
		if pair==wanted:
			return recipe.duplicate(true)
	return {}

static func create(selection: Array, state: Dictionary, data: Dictionary) -> Dictionary:
	if state["phase"]!="crafting":
		return {"ok":false,"error":"Read the wish and open the ingredient cabinet first."}
	if selection.size()!=2:
		return {"ok":false,"error":"Choose exactly two different ingredients."}
	var chapter=int(data["visits"][int(state["visit"])] ["chapter"])
	for id in selection:
		if not data["ingredients"].has(id):
			return {"ok":false,"error":"That ingredient does not exist."}
		if int(data["ingredients"][id]["chapter"])>chapter:
			return {"ok":false,"error":"This ingredient arrives in Chapter II."}
		if int(state["inventory"].get(id,0))<1:
			return {"ok":false,"error":"Not enough ingredients. Try another combination."}
	var recipe=recipe_for(selection,data["recipes"])
	if recipe.is_empty():
		return {"ok":false,"error":"Choose two different ingredients to form a recipe."}
	for id in selection:
		state["inventory"][id]=int(state["inventory"][id])-1
	state["pending"]=recipe
	state["phase"]="ready"
	state["selected"]=[]
	return {"ok":true,"recipe":recipe}
