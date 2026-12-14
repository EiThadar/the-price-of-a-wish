extends SceneTree
const MainScene=preload("res://scenes/main.tscn")
const Saves=preload("res://scripts/save_state.gd")
var count=0
var failures=0
var game
var capture_dir=""

func check(ok: bool,message: String) -> void:
	count+=1
	if not ok:
		failures+=1
		push_error("UI FAILED: "+message)

func _initialize() -> void:
	_run.call_deferred()

func _capture(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(capture_dir+"/"+name+".png")

func _find_button(node: Node,text: String) -> Button:
	if node is Button and node.text==text: return node
	for child in node.get_children():
		var found=_find_button(child,text)
		if found!=null: return found
	return null

func _run() -> void:
	capture_dir=ProjectSettings.globalize_path("res://docs/screenshots")
	if DisplayServer.get_name()!="headless": DirAccess.make_dir_recursive_absolute(capture_dir)
	game=MainScene.instantiate()
	game.save_path="user://ui_test_campaign_only.json"
	game.preferences_path="user://ui_test_preferences_only.json"
	game.best_path="user://ui_test_score_only.json"
	root.add_child(game)
	await process_frame
	await _capture("01_title")
	game.state=Saves.fresh(game.data)
	game.show_visit()
	await process_frame
	game.dialog.visible_ratio=1.0
	check(game.current_view=="game","game screen opens")
	check(game.cards.size()==6,"six ingredient cards")
	check(game.cards["emberseed"].disabled,"chapter II ingredient starts locked")
	check(game.cards["moonpetal"].position.y==game.cards["sunstone"].position.y,"ingredient cards align in a row")
	await _capture("02_first_wish")
	game.cards["moonpetal"].pressed.emit()
	check(game.state["selected"]==["moonpetal"],"first card selects its own ingredient")
	game.cards["sunstone"].pressed.emit()
	check(game.state["selected"]==["moonpetal","sunstone"],"second card selects its own ingredient")
	game.action.pressed.emit()
	check(game.state["phase"]=="ready","brew button creates the chosen item")
	check(game.state["pending"]["id"]=="bravecup","correct recipe from UI selection")
	game.show_menu()
	game._continue_story()
	check(game.state["phase"]=="ready","continue restores pending item")
	game.action.pressed.emit()
	check(game.state["phase"]=="outcome","delivery button resolves wish")
	check(game.state["flags"]["mira_1"]=="gentle","UI route records actual chosen consequence")
	game.dialog.visible_ratio=1.0
	await _capture("03_consequence")
	game.action.pressed.emit()
	check(game.state["visit"]==1,"continue button advances one level")
	game._recipe_book()
	check(is_instance_valid(game.modal),"recipe book opens")
	await _capture("04_recipes")
	game._close_modal()
	game._journal()
	check(is_instance_valid(game.modal),"journal opens")
	game._close_modal()
	game.state["coins"]=30
	game._shop()
	var buy=_find_button(game.modal,"Buy for 8 coins")
	check(buy!=null,"margin note upgrade has a purchase control")
	if buy!=null: buy.pressed.emit()
	check("ledger" in game.state["upgrades"],"shop callback buys correct upgrade")
	check(game.state["coins"]==22,"shop callback uses displayed price")
	game._close_modal()
	# Reach both later chapters through real action-button connections.
	for i in range(1,9):
		if i==1 or i==2:
			game.dialog.visible_ratio=1.0
			await _capture("0"+str(i+5)+"_customer")
		if i==3:
			check(not game.cards["emberseed"].disabled,"chapter II unlocks Emberseed")
			game.dialog.visible_ratio=1.0
			await _capture("08_second_chapter")
		game._resolve(true)
		check(game.state["phase"]=="outcome","advice route is playable")
		game.action.pressed.emit()
		game._close_modal()
	check(game.current_view=="ending","full UI campaign reaches ending")
	await _capture("05_ending")
	game._settings()
	var toggle=_find_button(game.modal,"Music: on")
	check(toggle!=null,"music control available")
	if toggle!=null: toggle.pressed.emit()
	check(game.state["music"]==false,"music preference toggles")
	game._close_modal()
	game._credits(); game._close_modal()
	game._help(); game._close_modal()
	game.music.stop(); game.effects.stop()
	for path in [game.save_path,game.save_path+".bak",game.preferences_path,game.best_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	game.queue_free()
	await process_frame
	print("UI_TESTS: ",count," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
