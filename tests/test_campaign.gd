extends SceneTree
const Story=preload("res://scripts/story.gd")
const Saves=preload("res://scripts/save_state.gd")
const Craft=preload("res://scripts/crafting.gd")
const Campaign=preload("res://scripts/campaign.gd")
var checks=0
var failures=0

func check(condition: bool, message: String) -> void:
	checks+=1
	if not condition:
		failures+=1
		push_error("FAILED: "+message)

func _initialize() -> void:
	var data=Story.catalog()
	check(data["visits"].size()==9,"nine visits")
	check(data["recipes"].size()==15,"all fifteen unique pairs")
	var seen=[]
	for recipe in data["recipes"]:
		check(not recipe["id"] in seen,"unique recipe IDs")
		seen.append(recipe["id"])
		check(Craft.recipe_for(recipe["ingredients"],data["recipes"])["id"]==recipe["id"],"recipe lookup")
		var reverse=recipe["ingredients"].duplicate(); reverse.reverse()
		check(Craft.recipe_for(reverse,data["recipes"])["id"]==recipe["id"],"ingredient order independent")
	var s=Saves.fresh(data)
	check(Saves.valid(s,data),"fresh state valid")
	s["phase"]="crafting"
	var before=s["inventory"].duplicate(true)
	for pair in [["moonpetal"],["moonpetal","moonpetal"],["moonpetal","unknown"],["moonpetal","emberseed"]]:
		check(not Craft.create(pair,s,data)["ok"],"invalid or locked recipe refused")
		check(s["inventory"]==before,"invalid creation preserves inventory")
	s["inventory"]["moonpetal"]=0
	check(not Craft.create(["moonpetal","sunstone"],s,data)["ok"],"out of stock blocked")
	s["inventory"]["moonpetal"]=7
	check(Craft.create(["moonpetal","sunstone"],s,data)["ok"],"valid recipe creates item")
	check(s["inventory"]["moonpetal"]==6 and s["inventory"]["sunstone"]==6,"stock consumed exactly once")
	check(not Craft.create(["moonpetal","sunstone"],s,data)["ok"],"cannot brew a second item while pending")
	check(Saves.valid(s,data),"pending state valid")
	check(Campaign.resolve(s,data)["ok"],"delivery resolves")
	check(not Campaign.resolve(s,data)["ok"],"duplicate delivery refused")
	check(s["history"].size()==1,"one journal entry")
	check(Saves.valid(s,data),"outcome state valid")
	check(Campaign.advance(s,data),"continue advances")
	check(not Campaign.advance(s,data),"duplicate continue refused")
	check(s["visit"]==1,"one visit advanced")
	var malformed=s.duplicate(true); malformed["inventory"]=[]
	check(not Saves.valid(malformed,data),"malformed inventory rejected")
	malformed=s.duplicate(true); malformed["selected"]=["unknown"]
	check(not Saves.valid(malformed,data),"unknown saved selections rejected")
	malformed=s.duplicate(true); malformed["coins"]="not a number"
	check(not Saves.valid(malformed,data),"malformed coin data rejected without crashing")
	# Four complete routes cover every authored potion and advice outcome.
	var ending_ids=[]
	for path in range(4):
		s=Saves.fresh(data)
		for index in range(9):
			var visit=data["visits"][index]
			var keys=visit["outcomes"].keys()
			var recipe_id=keys[path]
			if recipe_id!="advice":
				var recipe={}
				for item in data["recipes"]:
					if item["id"]==recipe_id: recipe=item
				s["phase"]="crafting"
				check(Craft.create(recipe["ingredients"],s,data)["ok"],"authored recipe is available at correct chapter")
			check(Campaign.resolve(s,data,recipe_id=="advice")["ok"],"authored branch resolves")
			check(s["flags"][visit["flag"]]==visit["outcomes"][recipe_id]["flag"],"branch flag recorded")
			check(Saves.valid(s,data),"campaign remains valid after every outcome")
			check(Campaign.advance(s,data),"every visit can continue")
			check(Saves.valid(s,data),"next visit or ending is valid")
		check(s["phase"]=="ending" and s["history"].size()==9,"complete campaign reaches final page")
		ending_ids.append(Story.ending(s))
	check("open_doors" in ending_ids,"supportive ending reachable")
	check("gilded_cage" in ending_ids,"harmful ending reachable")
	check("unfinished_ledger" in ending_ids,"mixed ending reachable")
	var return_visit=data["visits"][3]
	check(Story.introduction(return_visit,{"mira_1":"fire"}).contains("accompanist"),"return visit remembers reckless first gift")
	check(Story.introduction(return_visit,{"mira_1":"gentle"}).contains("ticket"),"return visit remembers gentle first gift")
	s=Saves.fresh(data)
	s["coins"]=30
	check(Campaign.buy(s,"ledger",8),"upgrade purchase")
	check(s["coins"]==22,"upgrade price deducted")
	check(not Campaign.buy(s,"ledger",8),"duplicate purchase blocked")
	s["coins"]=0
	check(not Campaign.buy(s,"lamp",12),"unaffordable purchase blocked")
	# Dedicated filenames keep the user's campaign safe.
	var path="user://test_campaign_only.json"
	check(Saves.write(s,path)==OK,"save write")
	var loaded=Saves.read(data,path)
	check(loaded["ok"] and loaded["state"]["coins"]==0,"save round trip")
	check(Saves.write(s,path)==OK,"replacement save and backup")
	check(FileAccess.file_exists(path+".bak"),"previous save retained")
	var f=FileAccess.open(path,FileAccess.WRITE); f.store_string("{broken"); f.close()
	check(not Saves.read(data,path)["ok"],"corrupt save safely rejected")
	for file in [path,path+".bak",path+".tmp"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("CAMPAIGN_TESTS: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
