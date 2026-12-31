extends SceneTree
# Exercise entrances, form changes, casts and exits without player progress.
# Render representative frames when a graphics device is available.
class Operator extends "res://chronicle.gd":
	var stick=Vector2.ZERO
	func direction(): return stick
	func guard_pressed(): return false
	func pause_flight(): pass
	func progress_path(): return "res://.godot/lighting_test.cfg"

var g=Operator.new()
var frames=0
var draw_frames=false
var chapter_name=""
var failures=0

func _initialize(): run.call_deferred()

func section(id):
	chapter_name=id

func take(duration,move=Vector2.ZERO):
	g.timers.inv=90.
	g.stick=move
	for i in roundi(duration*30.):
		for j in 2:
			g.cursor_at=g.boss
			g._process(1./60.)
		frames+=1
		if draw_frames and i%4==0:
			await RenderingServer.frame_post_draw
		if g.screen not in ["fight","win"] or not g.boss.is_finite() or not g.pos.is_finite():
			failures+=1
			push_error("Broken shot at "+chapter_name)
			return
	g.stick=Vector2.ZERO

func finish():
	g.boss_hp=0.
	g.finish_battle()
	await take(2.79 if g.chapter==6 else 1.16)

func story():
	section("approach")
	g.start_route(0,"story")
	await take(2.68,Vector2(.04,-.08))
	section("roze")
	g.start_route(0,"boss")
	await take(1.87)
	g.cue_move(g.pilot,"绯樱")
	await take(1.01)
	await take(1.28,Vector2(.44,.39))
	await finish()
	section("zeke")
	g.start_route(1,"boss")
	g.gate_time=0.
	g.strike(1e6,0,true)
	await take(2.65)
	g.start_move("scissor")
	await take(1.26,Vector2(.33,.34))
	section("hamp")
	g.start_route(2,"boss")
	await take(1.96)
	for id in [1,3,0]:
		g.next_mode=id
		g.shift_mode()
		await take(.92)
		if id==1:
			g.plating=390.
			await take(.21)
	g.next_mode=2
	g.shift_mode()
	await take(.87)
	g.hamp_last="rail"
	g.fire_control("rail")
	await take(1.95,Vector2(.11,-.23))
	section("azalea")
	g.start_route(3,"boss")
	g.gate_time=0.
	await take(.81)
	g.strike(1e6,0,true)
	await take(1.24)
	g.az_warn("lotus")
	await take(2.24,Vector2(.12,-.13))
	section("jade")
	g.start_route(4,"boss")
	await take(1.96)
	g.cue_move(g.pilot,"碧落")
	await take(1.94,Vector2(.22,.24))
	section("link")
	g.start_route(5,"boss")
	await take(1.97)
	for pilot in [g.pilot,g.partner]: g.cue_move(pilot,"合击")
	await take(1.58,Vector2(.6,.22))
	g.hit_unit(g.partner,1e6)
	await take(.91)
	section("orbit")
	g.start_route(6,"boss")
	g.gate_time=0.
	g.pilot.bag=["日冕"]
	await take(2.56,Vector2(.22,.14))
	for node in g.core_seals.duplicate(): g.hit_unit(node,1e6)
	await take(.57)
	g.strike(1e6,0,true)
	await take(1.96)
	for node in g.core_seals.duplicate(): g.hit_unit(node,1e6)
	await take(.57)
	g.strike(1e6,0,true)
	await take(1.96)
	await finish()

func wonderland():
	section("court")
	g.start_malice()
	var c=g.court
	c.king.unit=g.Court.RED
	c.king.combo=[2]
	await take(3.8)
	c.shift(g)
	await take(1.73)
	c.shift(g,true)
	await take(2.71)
	c.king.combo=[1]
	await take(2.07,Vector2(.1,.19))
	await finish()

func ocean():
	for i in [3,4]:
		section("pearl"+str(i))
		g.start_pearl(i)
		var s=g.sea
		s.main.deck=[g.Tide.DECK[i][0]]
		await take(3.38)
		s.deploy(g,i+3)
		s.main.deck=["八腕深渊" if i==3 else "圣剑降临"]
		await take(4.32,Vector2(.08,.05))
		if i==4: await finish()

func gallery():
	section("traps")
	g.start_castle()
	var c=g.castle
	c.next_enemy=8.
	c.next_trap=8.
	c.summon(g,g.Castle.LAMP)
	c.summon(g,g.Castle.CLOCK)
	await take(.84)
	c.summon(g,g.Castle.STOVE)
	c.corridor(g,999.,2)
	await take(2.77,Vector2(.3,.17))
	c.route=[-1,0,1,-1,3,4,2]
	for room in [1,2,4,5,6]:
		section("door"+str(room))
		c.enter_room(g,room)
		c.next_trap=9.
		c.next_enemy=9.
		c.main.deck=[{1:"碎石飞羽",2:"断头台",4:"逆时夜宴",5:"缎带绞剪",6:"镜庭四闪"}[room]]
		await take(3.19 if room!=6 else 4.24)
	await finish()

func interface_frame():
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	if not g.lab or not g.console_open: return
	var occupied=[]
	for item in g.buttons:
		if not Rect2(114,42,1212,727).encloses(item.rect) or occupied.any(func(r): return r.intersects(item.rect)):
			failures+=1
			push_error("Overlapping or off-panel training button "+str(item.id))
		occupied.append(item.rect)

func interface_checks():
	g.prepare()
	g.zero_selected=true
	g.start_lab()
	g.console_open=true
	for id in [101,102,51,100,122]:
		g.run_option(id)
		await interface_frame()
	g.prepare()
	g.zero_selected=false
	g.start_pearl(g.Tide.RUL)
	g.timers.clear()
	g.pos=Vector2(185.,151.)
	g.hurt(285.,true,0,null,Vector2.LEFT)
	g.apply_stagger(g.BREAK_LIMIT)
	for i in 22:
		g._process(1./60.)
		if not i%4: await interface_frame()
	g.screen="pause"
	for page in 2:
		g.guide_page=page
		await interface_frame()

func run():
	seed(661120)
	draw_frames=DisplayServer.get_name()!="headless"
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.prepare()
	g.audio.muted=true
	g.audio.music_off=true
	g.show_intros=false
	g.easy_mode=false
	g.secrets=7
	await story()
	await wonderland()
	await ocean()
	await gallery()
	if draw_frames: await interface_checks()
	g.free()
	print("LIGHTING ",frames," frames, failures ",failures)
	quit(int(failures>0))
