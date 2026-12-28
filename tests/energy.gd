extends "res://tests/lab.gd"

func hand_energy():
	setup(1)
	g.kit.hand=[4,7,9]
	g.energy=149
	key(KEY_1)
	check(g.kit.hand[0]==4 and not g.shots and not g.summary.hands and g.energy==149,"insufficient EN leaves card intact")
	g.energy=150
	key(KEY_1)
	check(g.kit.hand[0]==-1 and g.summary.hands==1 and g.energy==0,"hand slot costs 150 even for a mountable card")
	g.energy=449
	key(KEY_4)
	check(not g.summary.mounts and g.energy==449,"mounted skill still requires 450")
	g.energy=450
	key(KEY_4)
	check(g.summary.mounts==1 and g.energy==0,"mounted cost")
	g.energy=300
	g.shield=1
	key(KEY_2)
	check(g.energy==300 and g.kit.hand[1]==7,"invalid cast spends nothing")
	g.energy=0
	g.change_form(4)
	check(g.energy==750 and g.kit.lock[1]==13,"switch reward and outgoing cooldown")

func early_dash():
	for form in [0,1,2,3,4]:
		setup(form)
		key(KEY_SPACE)
		var full=.9 if form==1 else 1.5
		check(g.cd("dash_cd")==full and g.energy==0,"ready dodge is free")
		check(g.dash_price()==(540 if form==1 else 900),"full cooldown price")
		g.timers.dash_cd=.5
		g.timers.dash=0.
		g.energy=299.
		key(KEY_SPACE)
		check(g.energy==299 and not g.cd("dash") and g.cd("dash_cd")==.5,"insufficient energy cannot reset cooldown")
		g.energy=300
		key(KEY_SPACE)
		check(g.energy==0 and g.cd("dash") and g.cd("dash_cd")==full,"paid dodge restarts cooldown")
		g.hurt(150)
		g.hurt(150)
		check(g.energy==25,"dodge reward only once")
		g.timers.stun=.5
		g.energy=1500
		g.evade(Vector2.DOWN)
		check(g.energy==1500,"stun blocks the charge")

func protection():
	setup(2)
	g.hp=150
	g.energy=1200
	var original=g.pos
	g.hurt(150,false)
	check(g.hp==150 and g.energy==0 and g.kit.form==2 and not g.revived,"protect before damage drain and ejection")
	check(g.cd("barrier_cd")==50 and g.pos==original and not g.cd("stun"),"stops lethal knockback and begins cooldown")
	g.hurt(150)
	check(g.hp==150,"brief protection from simultaneous shots")
	step(51)
	g.energy=1500
	g.hurt(150)
	check(g.revived and not g.kit.form and g.hp==1500 and g.cd("barrier_cd")>49,"cooldown survives emergency ejection")
	setup(0)
	g.hp=1
	g.energy=1199
	g.hurt(150)
	check(g.hp==0 and not g.cd("barrier_cd"),"insufficient energy falls through to defeat")
	setup(0)
	g.hp=120
	g.energy=1500
	g.hurt(150)
	check(g.hp==120 and g.energy==300,"Raye can use lethal protection")
	step(2999)
	check(g.cd("barrier_cd")>0,"not ready before 50 seconds")
	step(2)
	g.hurt(150)
	check(g.hp==120 and g.cd("barrier_cd")==50,"ready again after 50 seconds")
	setup(3,true)
	g.hp=1
	g.energy=1500
	g.hurt(400)
	check(g.hp==1 and g.energy==750 and not g.cd("barrier_cd"),"Shizuku absorption precedes barrier")
	setup(4)
	g.hp=150
	g.energy=1400
	g.guarding=true
	g.guard_time=1.5
	g.hurt(150)
	check(g.hp==25 and g.energy==1275 and not g.cd("barrier_cd"),"guard that prevents death saves energy")
	g.timers.inv=0.
	g.hurt(150)
	check(g.hp==25 and g.energy==75 and g.cd("barrier_cd")==50,"lethal guard chip triggers barrier")

func shizuku():
	setup(3,true)
	g.energy=500
	g.lose_health(155,false)
	check(not g.cd("water_guard") and g.hp==1345 and g.energy==500,"reserve doesn't consume the passive")
	g.energy=1100
	g.lose_health(200,true)
	check(g.energy==800 and g.hp==1345 and g.cd("water_guard")==15,"charged only for absorbed damage")
	g.lose_health(140,false)
	check(g.energy==800 and g.hp==1205,"no second guard")
	g.fit(2)
	g.fit(3)
	g.melee=true
	step(898)
	check(g.cd("water_guard")>0.,"15 second cooldown persists between suits")
	step(4)
	g.energy=650
	var before=g.hp
	g.lose_health(160,false)
	check(g.energy==500 and g.hp==before-60 and g.cd("water_guard")==15,"guard returns and respects floor")
	setup(3,true)
	g.hp=100
	g.energy=1200
	g.lose_health(800,false)
	check(g.energy==0 and g.cd("barrier_cd") and not g.cd("water_guard"),"lethal barrier pays once")

func boss_tuning():
	for kind in [1,2]:
		g.start_lab(kind)
		g.fit(0)
		g.timers.clear()
		check(g.boss_hp==(65100 if kind==1 else 71400),"boss health")
		g.hurt(150,true,220,{"role":"fan"})
		check(g.hp==1250,"boss escorts use drone damage")
		g.timers.clear()
		g.hurt(150)
		check(g.hp==942,"boss projectile gains 150 after scaling")
	g.launch()
	g.energy=0
	g.hp=1000
	g.enter_zeke()
	check(g.hp==1260,"full pre-boss health supply")
	check(g.energy==375,"pre-boss supply halved")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	hand_energy()
	early_dash()
	protection()
	shizuku()
	boss_tuning()
	print("ENERGY ",count," failures ",errors)
	g.free()
	quit(int(errors>0))
