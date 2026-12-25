extends "res://tests/lab.gd"

var launched=false

func click(x,y,button=MOUSE_BUTTON_LEFT):
	var event=InputEventMouseButton.new()
	event.position=Vector2(x,y)
	event.button_index=button
	event.pressed=true
	g._input(event)

func test_stage():
	launched=true
	g.start_lab()

func run():
	root.add_child(g)
	g.set_process(false)
	g.audio.muted=true
	var c=g.twins
	c.profile="res://.godot/twins-test.cfg"
	c.loaded=true
	var before=g.checkpoint
	var deck=g.kit.deck.duplicate()
	for p in [Vector2(90,402),Vector2(510,632),Vector2(300,505)]:
		click(p.x,p.y)
		check(g.screen=="twins" and c.page=="welcome" and not g.preview_form,"entire banner opens channel")
		key(KEY_ESCAPE)
		check(g.screen=="ready" and not g.drawer,"no menu behind channel")
	key(KEY_TAB)
	click(188,527)
	check(g.screen=="ready","drawer blocks banner")
	key(KEY_F3)
	check(c.page=="welcome" and g.screen=="twins","F3 opens welcome")
	for code in [KEY_F1,KEY_F2,KEY_1,KEY_J,KEY_B,KEY_H,KEY_T,KEY_TAB]:
		key(code)
		check(g.screen=="twins" and not g.lab and not g.preview_form and not g.preview,"lobby shortcut isolated")
	click(534,559)
	check(c.skip,"opt in to direct entry")
	click(900,560)
	check(c.page=="home","enter from pass")
	click(150,570)
	check(c.saved==["duel"],"player star")
	click(250,568)
	check(c.highlight==1,"next feature")
	key(KEY_LEFT)
	check(c.highlight==0,"previous feature")
	click(454,419)
	check(c.page=="duel" and c.recent==["duel"],"feature opens episode")
	click(950,473)
	key(KEY_ENTER)
	check(c.page=="duel" and g.screen=="twins","pending slot cannot start a battle")
	click(101,18)
	check(c.page=="home","browser back")
	click(146,17)
	check(c.page=="duel","browser forward")
	click(101,18)
	for i in 5:
		var rect=c.thumbnail_rect(i)
		var id=c.recommended()[i]
		click(rect.position.x+8,rect.position.y+10)
		check(c.page==id and c.recent.front()==id,"recommendation %d"%i)
		key(KEY_ESCAPE)
		check(c.page=="home","escape returns from program")
	click(1322,625)
	check(c.page=="shows" and c.listing().size()==10,"all shows")
	for i in c.PROGRAMS.size():
		var p=c.tile(i).get_center()
		click(p.x,p.y)
		check(c.page==c.PROGRAMS.keys()[i],"program tile %d"%i)
		click(0,0,MOUSE_BUTTON_RIGHT)
	check(c.recent.size()==10,"unique history")
	click(815,69)
	check(c.page=="saved" and c.listing()==["duel"],"favorites tab")
	click(39,455)
	check(c.page=="recent" and c.listing().front()=="blue","history shortcut")
	click(39,302)
	check(c.page=="mail","mail shortcut")
	click(750,560)
	check(c.page=="shows","invitation links to listing")
	click(1390,63)
	check(c.page=="search" and c.listing().size()==10,"open local search")
	c.search_box.text="鲨鱼"
	check(c.listing()==["shark"],"Chinese search")
	c.search_box.text_submitted.emit("鲨鱼")
	check(c.page=="shark" and not c.search_box.visible,"open search result")
	key(KEY_ESCAPE)
	check(c.page=="search" and c.search_box.visible,"search history")
	click(1362,20)
	check(g.screen=="ready" and not c.search_box.visible,"close hides editor")
	c.loaded=false
	c.saved.clear()
	c.recent.clear()
	c.skip=false
	key(KEY_F3)
	check(c.page=="home" and c.saved==["duel"] and c.recent.front()=="shark","local preferences restored")
	click(39,63)
	click(172,428)
	check(c.page=="welcome" and not c.active_menu,"visitor settings")
	click(535,560)
	key(KEY_ENTER)
	check(c.page=="home" and not c.skip,"disable direct entry")
	key(KEY_ESCAPE)
	key(KEY_F3)
	check(c.page=="welcome","welcome restored")
	key(KEY_ESCAPE)
	check(g.checkpoint==before and g.kit.deck==deck,"independent of academy and loadout")
	g.choose_home(3)
	check(g.lesson==0 and g.screen=="fight","fourth slot opens tutorial")
	g.prepare()
	key(KEY_2)
	check(g.preview_form==2,"number keys retain previews")
	key(KEY_ESCAPE)
	key(KEY_F3)
	key(KEY_ENTER)
	click(456,449)
	c.register_stage("duel",test_stage)
	click(909,472)
	check(launched and g.lab and g.screen=="fight","registered level dispatch")
	g.free()
	print("TWINS ",count," failures ",errors)
	quit(1 if errors else 0)
