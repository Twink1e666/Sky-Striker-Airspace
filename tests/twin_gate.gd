extends "res://tests/lab.gd"

func click(x,y):
	for down in [true,false]:
		var m=InputEventMouseButton.new()
		m.position=Vector2(x,y)
		m.pressed=down
		m.button_index=MOUSE_BUTTON_LEFT
		root.push_input(m,true)

func send_key(code,ch=0):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.unicode=ch
		e.pressed=down
		root.push_input(e,true)

func settle():
	for i in 20: g._process(.04)

func run():
	root.add_child(g)
	g.set_process(false)
	var channel=g.twins
	channel.loaded=true
	channel.profile="res://.godot/twin-gate-test.cfg"
	var audio=g.audio
	settle()
	var lobby=audio.menus[0]
	var twins=audio.menus[1]
	check(lobby.playing and not twins.playing and lobby.stream.loop,"lobby music")
	check(absf(lobby.stream.get_length()-168.64)<.2,"main menu source")
	check(absf(twins.stream.get_length()-164.63)<.2,"channel source")
	send_key(KEY_F3)
	settle()
	check(twins.playing and not lobby.playing and twins.stream.loop,"channel loop")
	var playback=twins.get_stream_playback()
	click(905,558)
	check(channel.page=="home","enter channel")
	for y in [521,565]:
		click(27,y)
		await process_frame
		check(channel.page=="secret","both secret hotspots")
		var field=channel.gate.field
		if field==null: break
		check(field.visible and field.secret and field.has_focus(),"passphrase focus")
		send_key(KEY_M,109)
		send_key(KEY_N,110)
		send_key(KEY_1,49)
		check(field.text=="mn1" and not audio.music_off and not audio.muted,"typing isolated")
		send_key(KEY_BACKSPACE)
		check(field.text=="mn" and channel.page=="secret","backspace edits only")
		send_key(KEY_ENTER)
		await process_frame
		check(field.text.is_empty() and field.has_focus() and channel.gate.rejected>=0 and channel.page=="secret","no valid phrase")
		field.text="dummy"
		click(801,531)
		await process_frame
		check(field.text.is_empty() and field.has_focus(),"button submit and retry")
		field.text="sample"
		if y==521: send_key(KEY_ESCAPE)
		else: click(40,44)
		check(not field.visible and field.text=="" and channel.page=="home" and not channel.recent,"no history or retained text")
	click(150,570)
	click(250,566)
	click(610,60)
	settle()
	check(playback==twins.get_stream_playback(),"no restart between pages")
	send_key(KEY_N)
	settle()
	check(twins.volume_db<=-79,"music mute")
	send_key(KEY_N)
	settle()
	check(twins.volume_db>-79,"music unmute")
	click(1346,20)
	settle()
	check(g.screen=="ready" and not twins.playing and lobby.playing,"resume lobby")
	check(audio.cursor==0,"no UI sounds")
	g.begin()
	settle()
	check(not lobby.playing and not twins.playing and audio.channels[0].playing,"battle music takes over")
	g.audio.reset_score()
	g.free()
	print("TWIN GATE ",count," failures ",errors)
	await create_timer(.15).timeout
	quit(1 if errors else 0)
