extends SceneTree
class Pilot extends "res://training.gd":
	func progress_path(): return "res://.godot/lab-test.cfg"
	func guard_pressed(): return false
	func direction(): return Vector2.ZERO

var g=Pilot.new()
var errors=0
var count=0
func _initialize(): run.call_deferred()

func check(ok,msg):
	count+=1
	if not ok:
		push_error(msg)
		errors+=1

func snap(id):
	g.queue_redraw()
	if DisplayServer.get_name()=="headless":
		await process_frame
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/lab-"+id+".png")

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func tap(button,pressed=true):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.position=Vector2(1190,410)
	e.pressed=pressed
	g._input(e)

func setup(f,b=false):
	g.start_lab()
	g.fit(f)
	g.melee=b
	g.cursor_at=Vector2(1200,411)
	g.energy=0
	g.immortal=false
	g.timers.clear()

func step(n):
	for i in n: g.simulate(1./60.)

func water_waves():
	setup(3,true)
	g.pos=Vector2(720,408)
	g.mobs.clear()
	g.attack(true,false)
	step(22)
	check(g.shots.is_empty(),"uncharged spin stays local")
	setup(3,true)
	g.pos=Vector2(720,408)
	g.mobs.clear()
	g.attack(true,true)
	step(16)
	check(g.shots.size()==6,"first spin launches six waves even on a miss")
	step(13)
	check(g.shots.size()==12,"mid-spin second fan")
	var emitted=g.shots.duplicate()
	step(11)
	emitted.append_array(g.shots.filter(func(s): return s.age<.14))
	check(emitted.size()==18,"third fan on final turn")
	var angles=[]
	for s in emitted:
		check(s.kind=="tide" and s.form==3 and not s.hostile and s.damage==220,"wave belongs to Shizuku")
		angles.append(s.v.angle())
	check(angles.size()==18 and not is_equal_approx(angles[1]-angles[0],angles[2]-angles[1]),"independent angular jitter")
	step(50)
	check(g.shots.is_empty() and is_equal_approx(g.energy,37.5),"empty waves expire without a refund")
	setup(3,true)
	g.mobs.clear()
	g.place(g.pos+Vector2.RIGHT*410)
	g.place(g.pos+Vector2.RIGHT*540)
	g.attack(true,true)
	step(15)
	if not g.shots: return
	var wave=g.shots[0]
	g.shots=[wave]
	wave.p=g.pos+Vector2.RIGHT*155.
	wave.v=Vector2.RIGHT*wave.v.length()
	g.update_shots(.55)
	check(g.mobs[0].hp==g.DUMMY_HP-220 and g.mobs[0].marks.has(3),"water hits outside spin range and applies its water mark")
	check(g.mobs[1].hp==g.DUMMY_HP and g.shots.is_empty(),"waves stop at the first hit")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	await snap("home")
	key(KEY_F1)
	await snap("menu")
	check(g.lab and g.console_open and g.lab_page==0,"loadout first")
	var loadout=g.buttons.map(func(b): return b.id)
	check(loadout.has(102) and loadout.has(5) and loadout.has(21),"equipment and field tab")
	g.run_option(102)
	await snap("field")
	var field_buttons=g.buttons.map(func(b): return b.id)
	check(field_buttons.has(101) and field_buttons.has(49) and field_buttons.has(40),"switch back, regen, boss")
	check(loadout.size()+field_buttons.size()>50,"both pages accessible")
	g.run_option(101)
	g.run_option(1)
	g.run_option(8)
	g.run_option(12)
	check(g.kit.mounts[1]==3,"loadout")
	g.run_option(40)
	check(g.console_open and g.arena==g.Arena.ZEKE,"boss config stays open")
	g.run_option(34)
	check(g.console_open and g.arena==g.Arena.SWARM,"target config stays open")
	key(KEY_F1)
	tap(3)
	check(g.mobs.size()==2,"placing")
	key(KEY_P)
	g._process(.04)
	check(g.t==0,"freeze")
	key(KEY_PERIOD)
	g._process(.04)
	check(is_equal_approx(g.t,1./60.),"step")
	key(KEY_P)
	g.run_option(26)
	g.cast(0)
	check(g.kit.hand[0]==2,"pinned")
	g.run_option(26)
	setup(1)
	step(60)
	check(is_equal_approx(g.energy,25.),"passive")
	g.run_option(49)
	step(30)
	check(is_equal_approx(g.energy,25.),"disable regen")
	g.run_option(49)
	g.energy=450
	g.cast(3)
	check(g.energy==0,"mount")
	g.kit.hand[0]=9
	g.energy=300
	g.cast(0)
	check(g.energy==150,"hand")
	g.hurt(150)
	check(g.hp==1250 and g.energy==0,"damage")
	g.timers.clear()
	g.guarding=true
	g.timers.parry=.12
	g.hurt(400)
	check(g.energy==125 and g.hp==1250,"perfect block")
	g.guarding=false
	g.timers.clear()
	g.evade(Vector2.UP)
	g.hurt(150)
	g.hurt(150)
	check(g.energy==150,"one dash")
	g.change_form(4)
	check(g.energy==900,"half swap")
	for b in [true,false]:
		setup(3,b)
		g.energy=620
		g.hurt(250)
		check(g.hp==(1230 if b else 1150) and g.energy==(500 if b else 620),"water threshold")
	setup(3,true)
	g.energy=1500
	g.hurt(400)
	check(g.energy==750 and g.hp==1500,"EN absorbs entire hit")
	setup(3,true)
	g.energy=300
	g.hurt(150)
	check(g.energy==300 and g.hp==1250,"below floor")
	setup(2)
	g.run_option(35)
	g.energy=1500
	tap(2)
	step(60)
	check(g.energy==900 and g.total==3*10*402,"flame cone")
	await snap("jet")
	step(90)
	check(g.energy==0 and not g.spraying,"depletion")
	tap(2,false)
	step(6)
	check(is_equal_approx(g.energy,2.5),"regen after jet")
	g.energy=450
	tap(2)
	key(KEY_X)
	check(not g.spraying and g.melee,"stop on mode switch")
	setup(2)
	tap(1)
	step(16)
	check(g.total==220 and g.energy>9.5,"A wave")
	setup(2,true)
	g.mobs.clear()
	tap(2)
	step(35)
	tap(2,false)
	step(26)
	check(not g.effects.any(func(e):return e.kind=="cleave") and g.burns.is_empty(),"empty cut")
	setup(2,true)
	g.attack(true,true)
	step(25)
	await snap("fire")
	check(g.burns.size()==1 and g.total>900 and g.energy>51.5,"charged ignition")
	step(130)
	check(not g.burns,"burn expires")
	setup(1)
	g.mobs[0].goal=Vector2(1190,411)
	g.mobs[0].p=g.mobs[0].goal
	tap(2)
	tap(2,false)
	step(45)
	check(g.shots.size()==5,"cluster split")
	step(29)
	check(g.total>0 and is_equal_approx(g.energy,20./6.+1850./60.),"split one payout")
	setup(1,true)
	g.cursor_at=Vector2(830,180)
	tap(1)
	check(is_equal_approx(g.energy,20./6.) and g.mobs[0].hp==g.DUMMY_HP-200 and g.cd("attack")==.345,"autolock")
	step(21)
	g.cursor_at=Vector2(1200,411)
	tap(2)
	step(67)
	tap(2,false)
	check(is_equal_approx(g.energy,70./6.+2200./60.) and g.mobs[0].hp==g.DUMMY_HP-2100,"charged laser")
	check(g.effects.any(func(e):return e.kind=="ray" and e.r==2.8),"maximum width")
	await snap("laser")
	setup(3,true)
	g.place(g.pos-Vector2(228,0))
	g.place(g.pos-Vector2(281,0))
	g.attack(true,true)
	var first=0.
	# Isolate blade reach and refund from the independently tested random waves.
	for frame in 48:
		step(1)
		g.shots=g.shots.filter(func(s):return s.kind!="tide")
		if frame==17:
			first=g.total
			await snap("water")
	check(first>400 and first<500 and is_equal_approx(g.total,2*first) and is_equal_approx(g.energy,250./6.+20.),"two turns one refund")
	setup(4)
	tap(2)
	tap(2,false)
	check(g.shots.size()==4 and g.shots[0].v.angle()<-.5,"scatter")
	step(8)
	await snap("fists")
	setup(4,true)
	tap(1)
	step(12)
	check(g.swing_reach>240 and g.energy>=24.5 and g.total>0,"extended punch")
	for f in [0,2,3,4]:
		setup(f,true)
		g.mobs.clear()
		g.attack(true,true)
		step(26)
		check(not g.effects.any(func(e):return e.kind=="cleave"),"empty heavy %d"%f)
	setup(4,true)
	g.attack(true,true)
	step(25)
	check(is_equal_approx(g.energy,250./6.+625./60.),"charged melee")
	setup(3,true)
	g.mobs[0].p=g.pos-Vector2(173,0)
	g.mobs[0].goal=g.mobs[0].p
	g.attack(true,false)
	step(30)
	check(g.total>200 and g.total<240,"single rear hit")
	setup(1)
	g.attack(true,false)
	step(25)
	check(g.total==820 and g.shots.is_empty(),"direct explosive")
	for hold in [.55,.825,1.1,1.6]:
		setup(1,true)
		tap(2)
		g.hold_time=hold
		tap(2,false)
		check(is_equal_approx(g.DUMMY_HP-g.mobs[0].hp,1180.+920.*clampf((hold-.55)/.55,0.,1.)),"laser strength")
	setup(4)
	g.attack(false,false)
	g.fit(1)
	g.melee=true
	g.attack(false,false)
	step(21)
	check(g.mobs[0].marks.keys()==[1] and g.total==670,"old flying fist cannot detonate new stamp")
	setup(1,true)
	g.attack(false,false)
	step(22)
	g.attack(false,false)
	check(g.mobs[0].hp==g.DUMMY_HP-200 and g.mobs[0].marks.keys()==[1],"same color does not stack")
	g.fit(4)
	g.hit_unit(g.mobs[0],50)
	check(is_equal_approx(g.DUMMY_HP-g.mobs[0].hp,265.) and g.mobs[0].marks.keys()==[1,4],"different marks coexist and wind amplifies")
	g.hit_unit(g.mobs[0],10,1)
	check(g.mobs[0].marks.keys()==[1,4],"late round does not overwrite")
	g.t+=15.
	g.fit(2)
	g.hit_unit(g.mobs[0],50)
	check(is_equal_approx(g.DUMMY_HP-g.mobs[0].hp,325.) and g.mobs[0].marks.keys()==[2],"stamp expires")
	g.start_lab(1)
	g.fit(1)
	g.strike(1,0)
	g.fit(3)
	var before=g.boss_hp
	g.strike(1,0)
	check(is_equal_approx(before-g.boss_hp,1.3) and g.boss_mark.marks.keys()==[1,3],"boss also receives wind bonus")
	g.run_option(48)
	step(25)
	await snap("zeke")
	step(36)
	check(g.hp==930,"delayed cross")
	g.start_lab(2)
	g.run_option(48)
	step(41)
	await snap("hamp")
	step(22)
	check(g.hp==1087,"shell warning")
	water_waves()
	g.console_open=true
	g.run_option(51)
	check(g.lab and g.console_open and g.arena==g.Arena.AZALEA and g.phase==1,"lab Azalea")
	g.run_option(48)
	check(g.az_state=="equip" and g.boss_hp==84000,"replay docking")
	g.run_option(52)
	check(g.phase==2 and g.az_state=="rest","start in Temperance without docking")
	g.run_option(51)
	g.run_option(53+g.AZ_MOVES.keys().find("lotus"))
	check(g.phase==1 and g.az_practice,"rehearse the light version in first phase")
	step(95)
	check(not g.mobs and not g.az_inbound,"no escorts during single-move practice")
	for j in g.AZ_MOVES.size():
		g.run_option(53+j)
		check(g.az_state=="wind" and g.az_move==g.AZ_MOVES.keys()[j] and g.phase==(1 if j<3 else 2),"single move rehearsal")
	g.console_open=false
	key(KEY_R)
	check(g.lab and g.phase==2 and g.boss_hp==84000,"R retains second phase")
	g.strike(100000,0)
	step(1)
	check(g.lab and g.phase==2 and g.console_open and g.boss_hp==84000,"lab resets to the practiced form")
	g.prepare()
	check(not g.lab and g.kit.mounts==g.Kit.MOUNT,"isolated")
	print("LAB ",count," failures ",errors)
	g.free()
	quit(1 if errors else 0)
