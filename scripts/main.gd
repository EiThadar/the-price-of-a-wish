extends Control
const Story=preload("res://scripts/story.gd")
const Saves=preload("res://scripts/save_state.gd")
const Craft=preload("res://scripts/crafting.gd")
const Campaign=preload("res://scripts/campaign.gd")
const Ambience=preload("res://scripts/ambience.gd")
const INK=Color("241b29")
const CREAM=Color("f3e3c8")
const GOLD=Color("d7b47b")
const SAGE=Color("b6c4a1")
var data: Dictionary
var state: Dictionary
var screen: Control
var modal: Control
var dialog: RichTextLabel
var action: Button
var status: Label
var selection_label: Label
var portrait: TextureRect
var cards={}
var music: AudioStreamPlayer
var effects: AudioStreamPlayer
var sound_on=true
var serif: Font
var sans: Font
var elapsed=0.0
var current_view="menu"
var toast: Label
var save_warning=""
var save_path="user://wish_save.json"
var preferences_path="user://preferences.json"
var best_path="user://best_score.json"

func _ready() -> void:
	data=Story.catalog()
	if data.is_empty():
		push_error("The story catalogue could not be loaded.")
		return
	state=Saves.fresh(data)
	_load_preferences()
	serif=load("res://assets/fonts/story.ttf")
	sans=load("res://assets/fonts/interface.ttf")
	var base_theme=Theme.new()
	base_theme.default_font=sans
	base_theme.default_font_size=19
	theme=base_theme
	music=AudioStreamPlayer.new()
	add_child(music)
	music.stream=load("res://assets/audio/lantern_rain.wav")
	music.volume_db=-19
	music.finished.connect(func():
		if state.get("music",true): music.play())
	effects=AudioStreamPlayer.new()
	add_child(effects)
	show_menu()
	if DisplayServer.get_name()!="headless": music.play()
	get_tree().auto_accept_quit=false
	if "--smoke" in OS.get_cmdline_user_args():
		_smoke_test.call_deferred()

func _process(delta: float) -> void:
	elapsed+=delta
	if is_instance_valid(portrait):
		portrait.position.y=118+sin(elapsed*1.3)*2.0
	if is_instance_valid(dialog) and dialog.visible_ratio<1.0:
		dialog.visible_ratio=minf(1.0,dialog.visible_ratio+delta*.42)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if current_view!="menu": _save()
		get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(modal): _close_modal()
		elif current_view!="menu": _save(); show_menu()
	elif event.is_action_pressed("ui_accept") and is_instance_valid(dialog):
		dialog.visible_ratio=1.0

func _style(fill: Color, border: Color=GOLD, radius: int=12) -> StyleBoxFlat:
	var s=StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left=18
	s.content_margin_right=18
	s.content_margin_top=10
	s.content_margin_bottom=10
	return s

func _place(n: Control, parent: Node, x: float,y: float,w: float,h: float) -> Control:
	parent.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	return n

func _panel(parent: Node,x: float,y: float,w: float,h: float,fill: Color=Color("261d2beF")) -> Panel:
	var n=Panel.new()
	n.add_theme_stylebox_override("panel",_style(fill))
	_place(n,parent,x,y,w,h)
	return n

func _text(parent: Node,text: String,x: float,y: float,w: float,h: float,font_size: int=20,color: Color=CREAM,book: bool=false) -> Label:
	var n=Label.new()
	n.text=text
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_color_override("font_color",color)
	n.add_theme_font_size_override("font_size",font_size)
	n.add_theme_font_override("font",serif if book else sans)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(n,parent,x,y,w,h)
	return n

func _rich(parent: Node,text: String,x: float,y: float,w: float,h: float,font_size: int=23) -> RichTextLabel:
	var n=RichTextLabel.new()
	n.text=text
	n.add_theme_font_override("normal_font",serif)
	n.add_theme_font_size_override("normal_font_size",font_size)
	n.add_theme_color_override("default_color",CREAM)
	n.scroll_active=true
	n.mouse_filter=Control.MOUSE_FILTER_PASS
	_place(n,parent,x,y,w,h)
	return n

func _button(parent: Node,text: String,x: float,y: float,w: float,h: float,fn: Callable,primary: bool=false) -> Button:
	var n=Button.new()
	n.text=text
	n.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	n.add_theme_font_size_override("font_size",18)
	n.add_theme_color_override("font_color",INK if primary else CREAM)
	n.add_theme_color_override("font_hover_color",INK)
	n.add_theme_color_override("font_pressed_color",INK)
	n.add_theme_color_override("font_disabled_color",Color("877c82"))
	n.add_theme_stylebox_override("normal",_style(Color("e6cca1") if primary else Color("342637")))
	n.add_theme_stylebox_override("hover",_style(Color("f6e5c7")))
	n.add_theme_stylebox_override("pressed",_style(Color("c4aa81")))
	n.add_theme_stylebox_override("disabled",_style(Color("2c2630"),Color("61515b")))
	n.add_theme_stylebox_override("focus",_style(Color(0,0,0,0),SAGE))
	n.pressed.connect(func(): _sound("click"); fn.call())
	_place(n,parent,x,y,w,h)
	return n

func _picture(parent: Node,path: String,x: float,y: float,w: float,h: float,cover: bool=false) -> TextureRect:
	var n=TextureRect.new()
	n.texture=load(path)
	n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(n,parent,x,y,w,h)
	return n

func _clear() -> void:
	_close_modal()
	portrait=null
	dialog=null
	cards.clear()
	if is_instance_valid(screen):
		remove_child(screen)
		screen.queue_free()
	screen=Control.new()
	_place(screen,self,0,0,1600,900)
	_picture(screen,"res://assets/art/shop.png",0,0,1600,900,true)
	var shade=ColorRect.new()
	shade.color=Color(0.07,0.035,0.08,.20)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(shade,screen,0,0,1600,900)
	var atmosphere=Ambience.new()
	atmosphere.extra_light="lamp" in state.get("upgrades",[])
	_place(atmosphere,screen,0,0,1600,900)

func show_menu() -> void:
	_clear()
	current_view="menu"
	_panel(screen,80,100,660,690,Color("221924f2"))
	_text(screen,"FOURMULA  /  AN INTERACTIVE TALE",122,131,575,30,16,GOLD)
	_text(screen,"The Price\nof a Wish",120,183,580,140,53,CREAM,true)
	_text(screen,"Every gift leaves something behind.",124,332,570,38,22,SAGE,true)
	_text(screen,"A singer. A clockmaker. A courier.\nNine visits, three chapters, and the things\nwe choose to keep.",124,384,570,90,21)
	_button(screen,"Begin a new story",124,502,572,52,_new_story,true)
	var resume=_button(screen,"Continue",124,566,280,48,_continue_story)
	resume.disabled=not FileAccess.file_exists(save_path)
	_button(screen,"Settings",416,566,280,48,_settings)
	_button(screen,"How to play",124,626,280,48,_help)
	_button(screen,"Credits",416,626,280,48,_credits)
	_text(screen,"COMPLETE FIRST CAMPAIGN  ·  v0.1",124,721,570,24,14,GOLD)
	_text(screen,"A small shop.\nA city full of unfinished stories.",885,750,640,85,28,CREAM,true)
	if not save_warning.is_empty(): _message(save_warning)

func _new_story() -> void:
	if FileAccess.file_exists(save_path):
		var v=_open_modal("Begin again?")
		_block(v,"Starting a new story replaces the current campaign save. Your best score and audio preferences will remain.")
		_modal_action(v,"Begin a new story",func(): _start_new())
	else: _start_new()

func _start_new() -> void:
	var keep_music=state.get("music",true)
	var keep_sfx=state.get("sfx",true)
	state=Saves.fresh(data)
	state["music"]=keep_music
	state["sfx"]=keep_sfx
	_save()
	show_visit()
	_chapter_letter()

func _continue_story() -> void:
	var result=Saves.read(data,save_path)
	if not result["ok"]:
		_message(result["error"])
		return
	state=result["state"]
	_load_preferences()
	_apply_audio()
	if state["phase"]=="ending": show_ending()
	else: show_visit()

func show_visit() -> void:
	if state["phase"]=="ending": show_ending(); return
	_clear()
	current_view="game"
	var visit=data["visits"][int(state["visit"])]
	var chapter=data["chapters"][int(visit["chapter"])-1]
	_panel(screen,30,20,1540,72,Color("241b29ef"))
	_text(screen,"THE PRICE OF A WISH",52,37,480,34,25,CREAM,true)
	_text(screen,"CHAPTER "+chapter["roman"]+"  /  "+str(int(state["visit"])+1)+" OF "+str(data["visits"].size()),545,43,350,24,15,GOLD)
	_text(screen,"Coins "+str(int(state["coins"]))+"    Trust "+str(int(state["trust"])),900,43,280,24,16,SAGE)
	_button(screen,"Journal",1184,34,110,42,_journal)
	_button(screen,"Shop",1304,34,90,42,_shop)
	_button(screen,"Menu",1404,34,145,42,func(): _save(); show_menu())
	_text(screen,chapter["title"].to_upper(),52,107,1020,26,15,GOLD)
	portrait=_picture(screen,"res://assets/art/"+str(visit["customer"])+".png",60,118,490,475)
	_panel(screen,590,179,480,200,Color("241b29df"))
	_text(screen,"VISIT "+str(int(state["visit"])+1),615,196,420,24,14,SAGE)
	_text(screen,visit["title"],615,234,420,76,30,CREAM,true)
	_text(screen,"Ask. Listen. Choose what a wish will cost.",615,323,420,40,17,GOLD)
	_panel(screen,34,568,1085,303,Color("241b29f7"))
	_text(screen,str(visit["customer"]).capitalize(),62,584,1025,35,26,GOLD,true)
	dialog=_rich(screen,"",62,633,1024,135,23)
	dialog.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed: dialog.visible_ratio=1.0)
	_draw_cabinet(visit)
	if state["phase"]=="outcome": _display_outcome()
	elif state["phase"]=="ready": _display_item()
	else:
		_set_dialog(Story.introduction(visit,state["flags"]))
		var questions=visit["questions"]
		for i in range(questions.size()):
			var q=questions[i]
			_button(screen,"Ask: "+str(q["ask"]).replace("“","").replace("”",""),62+i*517,791,505,52,func(): _set_dialog(q["answer"]))
	_refresh_cabinet()

func _draw_cabinet(visit: Dictionary) -> void:
	_panel(screen,1140,110,430,761,Color("ede0c6fa"))
	_text(screen,"THE INGREDIENT CABINET",1164,129,382,34,18,INK)
	_text(screen,"Two ingredients. One consequence.",1164,168,382,28,16,Color("6b5265"),true)
	var i=0
	for id in data["ingredients"]:
		var ingredient=data["ingredients"][id]
		var unlocked=int(ingredient["chapter"])<=int(visit["chapter"])
		var x=1162+(i%2)*194
		var y=211+(i/2)*102
		var card=_button(screen,"",x,y,184,91,func(): _select_ingredient(id))
		card.disabled=not unlocked or not state["phase"] in ["reading","crafting"]
		_picture(card,"res://assets/"+id+".svg",10,11,35,35)
		_text(card,ingredient["name"],51,10,126,29,16,CREAM)
		_text(card,("Stock "+str(int(state["inventory"][id]))) if unlocked else "Chapter II",12,55,160,24,14,SAGE)
		card.tooltip_text=ingredient["benefit"]+"\nPrice: "+ingredient["cost"]
		cards[id]=card
		i+=1
	selection_label=_text(screen,"",1165,528,380,72,17,INK)
	status=_text(screen,"",1165,595,380,58,15,Color("744c5c"))
	action=_button(screen,"Choose ingredients",1163,663,384,53,_main_action,true)
	var advice=_button(screen,"Offer conversation instead",1163,728,384,44,_confirm_advice)
	advice.disabled=not state["phase"] in ["reading","crafting"]
	_button(screen,"Recipe book",1163,783,185,46,_recipe_book)
	_button(screen,"Ingredient notes",1360,783,187,46,_ingredient_notes)

func _select_ingredient(id: String) -> void:
	if not state["phase"] in ["reading","crafting"]: return
	state["phase"]="crafting"
	if id in state["selected"]:
		state["selected"].erase(id)
	elif state["selected"].size()<2:
		state["selected"].append(id)
	else:
		status.text="Choose at most two. Click a selected jar to remove it."
		return
	var ingredient=data["ingredients"][id]
	status.text=ingredient["benefit"]+". Price: "+ingredient["cost"]+"."
	_refresh_cabinet()
	_save()

func _refresh_cabinet() -> void:
	var names=[]
	for id in state["selected"]: names.append(data["ingredients"][id]["name"])
	selection_label.text="Selected: "+(" + ".join(names) if not names.is_empty() else "none")
	if state["phase"]=="ready":
		selection_label.text=state["pending"]["name"]+"\nReady to deliver"
	elif state["phase"]=="outcome":
		selection_label.text="The ledger remembers.\nScore: "+str(int(state["score"]))
	for id in cards:
		var card=cards[id]
		card.add_theme_stylebox_override("normal",_style(Color("637454") if id in state["selected"] else Color("342637")))
	action.text={"reading":"Choose ingredients","crafting":"Brew the selected recipe","ready":"Deliver the item","outcome":"Continue the story"}.get(state["phase"],"Continue")
	if "ledger" in state["upgrades"] and state["phase"] in ["reading","crafting"]:
		status.text=data["visits"][int(state["visit"])] ["hint"]

func _main_action() -> void:
	match state["phase"]:
		"reading":
			state["phase"]="crafting"
			status.text="Click two jars. The notes explain each ingredient’s price."
			_refresh_cabinet()
			_save()
		"crafting":
			var result=Craft.create(state["selected"],state,data)
			if not result["ok"]: status.text=result["error"]; return
			_sound("brew")
			_save()
			show_visit()
		"ready": _resolve(false)
		"outcome":
			Campaign.advance(state,data)
			_save()
			if state["phase"]=="ending": show_ending()
			else:
				show_visit()
				if int(state["visit"])%3==0: _chapter_letter()

func _display_item() -> void:
	_set_dialog("You have made "+state["pending"]["name"]+".\n\n"+state["pending"]["description"]+"\n\nThe customer waits for your decision.")

func _resolve(advice: bool) -> void:
	var result=Campaign.resolve(state,data,advice)
	if not result["ok"]: _message(result["error"]); return
	_sound("resolve")
	_save()
	show_visit()

func _display_outcome() -> void:
	var result=state["last_outcome"]
	_set_dialog(result["title"]+"\n\n"+result["text"])
	dialog.visible_ratio=1.0
	_text(screen,"Recorded in the journal  ·  +"+str(int(result["coins"]))+" coins  ·  +"+str(int(result["score"]))+" score",62,791,1020,44,17,SAGE)
	status.text="You can read this outcome again in your journal."

func _confirm_advice() -> void:
	var v=_open_modal("Sometimes, leave the cauldron cold")
	_block(v,"Offer an ordinary conversation instead of a magical item? This is a real story choice. It uses no ingredients and cannot promise a quick solution.")
	_modal_action(v,"Listen without brewing",func(): _close_modal(); _resolve(true))

func _set_dialog(text: String) -> void:
	dialog.text=text
	dialog.visible_ratio=0.0
	dialog.scroll_to_line(0)

func _chapter_letter(chapter_index: int=-1) -> void:
	var ch=chapter_index
	if ch<0: ch=int(data["visits"][mini(int(state["visit"]),data["visits"].size()-1)] ["chapter"])-1
	var chapter=data["chapters"][ch]
	var v=_open_modal("Chapter "+chapter["roman"]+"  —  "+chapter["title"])
	_block(v,chapter["letter"],25)
	_block(v,"Read the full wish and ask questions before choosing. Scroll dialogue with your mouse wheel; click the text or press Enter to reveal it immediately.",18,SAGE)

func _open_modal(title: String) -> VBoxContainer:
	_close_modal()
	modal=Control.new()
	modal.z_index=50
	_place(modal,self,0,0,1600,900)
	var curtain=ColorRect.new()
	curtain.color=Color(0.04,0.025,0.05,.8)
	_place(curtain,modal,0,0,1600,900)
	_panel(modal,260,85,1080,730,Color("241b29fc"))
	_text(modal,title,300,110,890,70,29,GOLD,true)
	_button(modal,"Close",1210,105,100,45,_close_modal)
	var scroll=ScrollContainer.new()
	_place(scroll,modal,298,198,1000,565)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var content=VBoxContainer.new()
	content.custom_minimum_size=Vector2(965,0)
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",20)
	scroll.add_child(content)
	return content

func _block(parent: Node,text: String,font_size: int=21,color: Color=CREAM) -> void:
	var n=RichTextLabel.new()
	n.text=text
	n.fit_content=true
	n.scroll_active=false
	n.custom_minimum_size=Vector2(945,0)
	n.add_theme_font_override("normal_font",serif)
	n.add_theme_font_size_override("normal_font_size",font_size)
	n.add_theme_color_override("default_color",color)
	parent.add_child(n)

func _modal_action(parent: Node,text: String,fn: Callable) -> void:
	var b=Button.new()
	b.text=text
	b.custom_minimum_size=Vector2(945,50)
	b.add_theme_color_override("font_color",INK)
	b.add_theme_stylebox_override("normal",_style(Color("e6cca1")))
	b.pressed.connect(func(): _sound("click"); fn.call())
	parent.add_child(b)

func _close_modal() -> void:
	if is_instance_valid(modal):
		remove_child(modal)
		modal.queue_free()
	modal=null

func _journal() -> void:
	var v=_open_modal("The consequence journal")
	var unlocked=int(data["visits"][mini(int(state["visit"]),data["visits"].size()-1)] ["chapter"])
	_block(v,"Letters from Liora",25,GOLD)
	for i in range(unlocked):
		var chapter_index=i
		_modal_action(v,"Read Chapter "+data["chapters"][i]["roman"]+" — "+data["chapters"][i]["title"],func(): _chapter_letter(chapter_index))
	_block(v,"Your customers",25,GOLD)
	if state["history"].is_empty(): _block(v,"The pages are still blank. They will remember each gift and its price.")
	for i in range(state["history"].size()):
		var record=state["history"][i]
		_block(v,str(i+1)+". "+record["visit_title"]+"  /  "+str(record["customer"]).capitalize(),25,GOLD)
		_block(v,record["recipe_name"]+"\n"+record["title"]+"\n\n"+record["text"])

func _recipe_book() -> void:
	var v=_open_modal("Liora’s recipe book")
	_block(v,"Each pair makes one consistent item. Whether it helps depends on the person and the wish. Reading a recipe does not consume stock.",20,SAGE)
	var chapter=int(data["visits"][mini(int(state["visit"]),data["visits"].size()-1)] ["chapter"])
	for recipe in data["recipes"]:
		var a=data["ingredients"][recipe["ingredients"][0]]
		var b=data["ingredients"][recipe["ingredients"][1]]
		if int(a["chapter"])>chapter or int(b["chapter"])>chapter: continue
		_block(v,recipe["name"]+"  —  "+a["name"]+" + "+b["name"],23,GOLD)
		_block(v,recipe["description"],20)

func _ingredient_notes() -> void:
	var v=_open_modal("Gifts and prices")
	for id in data["ingredients"]:
		var item=data["ingredients"][id]
		_block(v,item["name"],25,Color(item["color"]))
		_block(v,"Gift: "+item["benefit"]+".\nPrice: "+item["cost"]+".\nAvailable from Chapter "+str(item["chapter"])+".",21)

func _shop() -> void:
	var v=_open_modal("Care for the shop  /  "+str(int(state["coins"]))+" coins")
	_block(v,"Coins are earned by serving requests. Every story route remains available without upgrades. Each improvement can be bought once.",20,SAGE)
	for item in [{"id":"ledger","title":"Liora’s margin notes","price":8,"description":"Reveal a contextual question to consider beside each wish."},
		{"id":"drawers","title":"Refill the herb drawers","price":10,"description":"Add two units of every ingredient, up to a maximum of twelve."},
		{"id":"lamp","title":"The moth lantern","price":12,"description":"Invite more golden motes into the shop. A purely atmospheric improvement."}]:
		_block(v,item["title"],25,GOLD)
		_block(v,item["description"],20)
		if item["id"] in state["upgrades"]: _block(v,"Already owned",18,SAGE)
		else:
			_modal_action(v,"Buy for "+str(item["price"])+" coins",func():
				if Campaign.buy(state,item["id"],item["price"]):
					_save(); show_visit(); _shop()
				else: _message("You need "+str(item["price"])+" coins for that improvement."))

func _settings() -> void:
	var v=_open_modal("Settings")
	_block(v,"Audio preferences are saved with your campaign. These recordings are original synthesized ambience and sounds.",21)
	_modal_action(v,"Music: "+("on" if state["music"] else "off"),func():
		state["music"]=not state["music"]; _apply_audio(); _save_preferences(); _settings())
	_modal_action(v,"Sound effects: "+("on" if state["sfx"] else "off"),func():
		state["sfx"]=not state["sfx"]; _save_preferences(); _settings())
	_block(v,"Controls\nMouse: select, inspect and brew\nMouse wheel: scroll dialogue and books\nEnter: reveal dialogue\nEscape: close a book or return to the menu",21,SAGE)

func _help() -> void:
	var v=_open_modal("How to play")
	_block(v,"1. Read the wish and ask the customer questions.\n\n2. Inspect the ingredient notes and recipe book. Each ingredient has a gift and a price.\n\n3. Select two different jars. Click a selected jar to remove it.\n\n4. Brew once, then deliver the item. You can also offer an ordinary conversation before brewing.\n\n5. Read the consequence, then continue. Customers return in later chapters and remember your choices.\n\nProgress saves automatically. The journal preserves every outcome. There are nine visits and three possible campaign endings. There is no timer.")

func _credits() -> void:
	var v=_open_modal("Fourmula  /  Credits")
	_block(v,"The Price of a Wish\nAn original interactive apothecary story",29,GOLD)
	_block(v,"Project team\nEi Thadar Aung\nMay Myat Mon\nYoon Ei Phyu\nYoon Nadi Naing")
	_block(v,"This first campaign’s story, code and synthesized audio were prepared with AI assistance. Background and character artwork were generated with OpenAI image generation from the team’s visual reference. The characters, dialogue and setting are original fiction.",19)
	_block(v,"Built with Godot Engine (MIT licence). Godot copyright and licence are included in GODOT_LICENSE.txt. Fonts: DejaVu, with licence in assets/fonts/LICENSE.txt. No external accounts, servers or paid APIs are needed to play.",19)

func show_ending() -> void:
	_clear()
	current_view="ending"
	var end=data["endings"][Story.ending(state)]
	_panel(screen,110,90,1380,730,Color("241b29f5"))
	_text(screen,"THE FINAL PAGE",155,120,1290,35,17,GOLD)
	_text(screen,end["title"],155,171,1280,70,43,CREAM,true)
	_rich(screen,end["text"],155,265,1250,245,26)
	var summary=[]
	for customer in ["mira","elias","sable"]:
		var last_title="A story still being written"
		for record in state["history"]:
			if record["customer"]==customer: last_title=record["title"]
		summary.append(str(customer).capitalize()+" — "+last_title)
	_text(screen,"\n".join(summary),155,520,1250,83,18,SAGE)
	var best=_best_score(int(state["score"]))
	_text(screen,"Final score "+str(int(state["score"]))+"    Best score "+str(best)+"    Trust "+str(int(state["trust"])),155,610,1250,40,23,GOLD)
	_button(screen,"Read the full journal",155,705,380,55,_journal,true)
	_button(screen,"Begin another story",555,705,380,55,_new_story)
	_button(screen,"Main menu",955,705,380,55,show_menu)

func _message(text: String) -> void:
	var v=_open_modal("A note from the shop")
	_block(v,text)

func _save() -> void:
	var err=Saves.write(state,save_path)
	if err!=OK:
		save_warning="Progress could not be saved ("+error_string(err)+"). The current session is still available. Check that your user data folder can be written."
		if is_instance_valid(status): status.text=save_warning
	else: save_warning=""

func _sound(id: String) -> void:
	if not state.get("sfx",true) or DisplayServer.get_name()=="headless": return
	effects.stream=load("res://assets/audio/"+id+".wav")
	effects.volume_db=-18
	effects.play()

func _apply_audio() -> void:
	if DisplayServer.get_name()=="headless": return
	if state["music"]:
		if not music.playing: music.play()
	else: music.stop()

func _save_preferences() -> void:
	var preferences={"music":state["music"],"sfx":state["sfx"]}
	var f=FileAccess.open(preferences_path,FileAccess.WRITE)
	if f!=null: f.store_string(JSON.stringify(preferences)); f.close()
	# Never replace an existing campaign with a fresh menu state.
	if current_view!="menu": _save()

func _best_score(score: int) -> int:
	var best=0
	if FileAccess.file_exists(best_path):
		var old=JSON.parse_string(FileAccess.get_file_as_string(best_path))
		if old is Dictionary: best=int(old.get("score",0))
	best=maxi(best,score)
	var f=FileAccess.open(best_path,FileAccess.WRITE)
	if f!=null: f.store_string(JSON.stringify({"score":best})); f.close()
	return best

func _smoke_test() -> void:
	# Uses in-memory state only and visits every UI screen for error detection.
	state=Saves.fresh(data)
	show_visit()
	_recipe_book(); _close_modal()
	_ingredient_notes(); _close_modal()
	_journal(); _close_modal()
	_shop(); _close_modal()
	_settings(); _close_modal()
	_help(); _close_modal()
	_credits(); _close_modal()
	state["phase"]="crafting"
	Craft.create(["moonpetal","sunstone"],state,data)
	show_visit()
	Campaign.resolve(state,data)
	show_visit()
	state["phase"]="ending"
	state["visit"]=data["visits"].size()
	show_ending()
	await get_tree().process_frame
	state["music"]=false
	music.stop()
	effects.stop()
	await get_tree().create_timer(0.1).timeout
	print("UI_SMOKE_OK")
	get_tree().quit()

func _load_preferences() -> void:
	if not FileAccess.file_exists(preferences_path): return
	var prefs=JSON.parse_string(FileAccess.get_file_as_string(preferences_path))
	if prefs is Dictionary:
		for key in ["music","sfx"]:
			if prefs.get(key) is bool: state[key]=prefs[key]
