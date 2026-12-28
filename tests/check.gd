extends SceneTree
class CheckPilot extends "res://chronicle.gd":
	func progress_path(): return "res://.godot/check-pilot.cfg"

class ArtTest extends "res://flight.gd":
	func art_path(id):
		return "res://.godot/card-test-%d.png"%id
	func drop_position():
		return build_rect(0).get_center()
var g
var n=0
var failures=0

func _initialize():
	run.call_deferred()

func check(ok,desc):
	n+=1
	if not ok:
		push_error(desc)
		failures+=1

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func put_card(id):
	var k=g.kit
	if k.hand.has(id): return k.hand.find(id)
	var j=k.deck.find(id)
	if j<0: return -1
	var old=k.hand[0]
	k.hand[0]=id
	if old==-1: k.deck.remove_at(j)
	else: k.deck[j]=old
	return 0

func run():
	seed(37)
	var example=ArtTest.new()
	root.add_child(example)
	example.artwork.clear()
	example.screen="build"
	example.drop_art(PackedStringArray(["res://README.md"]))
	check(example.artwork.is_empty(),"reject non-image")
	var sample=Image.create(840,420,false,Image.FORMAT_RGB8)
	sample.fill(Color(0.9,0.5,0.1))
	sample.save_png("res://.godot/sample-art.png")
	example.drop_art(PackedStringArray(["res://.godot/sample-art.png"]))
	check(example.artwork.has(0) and example.artwork[0].get_width()==768,"import thumbnail")
	example.free()
	var restored=ArtTest.new()
	root.add_child(restored)
	check(restored.artwork.has(0) and restored.artwork[0].get_height()==384,"restore artwork")
	restored.free()
	g=load("res://battle.tscn").instantiate()
	g.set_script(CheckPilot)
	root.add_child(g)
	g.set_process(false)
	# Emergency ejection is mutually exclusive with both supports.
	g.set_zero(false)
	g.roze_selected=false
	g.audio.muted=true
	check(g.artwork.size()==14 and g.Kit.DESC.size()==14 and g.FORMS_ART.size()==5,"all built-in illustrations available")
	check(g.HAMP.get_size()==Vector2(1254,1254),"Hamp artwork anchor resolution")
	for atlas in [g.ACE_SHEET,g.MOVES]:
		var pixels=Image.new()
		var decoded=pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(atlas.resource_path))
		check(decoded==OK and atlas.get_size()==Vector2(1536,1024) and pixels.get_pixel(1,1).a==0,"transparent sprite sheet")
		for cell in (g.FLIGHT_CELLS if atlas==g.ACE_SHEET else g.ATTACK_CELLS):
			var region=pixels.get_region(Rect2i(cell))
			var solid=0
			for y in range(0,region.get_height(),12):
				for x in range(0,region.get_width(),12):
					if region.get_pixel(x,y).a>0.9: solid+=1
			check(solid>100,"visible sprite in each atlas cell")
	g.checkpoint=g.LESSONS.size()
	var opening=g.kit.hand.duplicate()
	key(KEY_J)
	check(g.ignition==0 and g.screen=="ready","obsolete preview removed")
	key(KEY_ENTER)
	check(g.screen=="route" and g.kit.hand==opening,"select chapter without spending cards")
	key(KEY_ENTER)
	check(g.screen=="fight" and g.arena==g.Arena.SWARM,"campaign starts with drones")
	key(KEY_CAPSLOCK)
	check(g.close_combat(),"weapon toggle")
	key(KEY_Q)
	key(KEY_2)
	check(g.kit.form==2 and g.menu=="","wheel fire")
	check(g.cutin_left>0,"first equip cut-in")
	g._process(0.03)
	check(g.t==0,"cut-in freezes combat")
	key(KEY_4)
	check(g.cd("blaze")>0,"fixed activation")
	check(g.cutin_left==0,"keyboard skips cut-in without losing action")
	check(g.ignition>0 and g.pierce,"trigger afterburners cut-in")
	for i in 20: g._process(0.02)
	check(g.t>0.1 and g.t<0.2 and g.cd("blaze")>4.8,"local slow motion")
	key(KEY_TAB)
	check(g.screen=="pause","tactical pause")
	var remaining=g.ignition
	g._process(0.04)
	check(g.ignition==remaining,"pause during cut-in")
	key(KEY_TAB)
	for j in 100: g._process(0.02)
	check(g.ignition==0 and g.t>1.7 and g.t<2.1,"slow exit")
	key(KEY_TAB)
	key(KEY_BACKSPACE)
	check(g.screen=="ready" and g.kit.form==0 and g.cd("blaze")==0,"reset after pause")
	key(KEY_B)
	key(KEY_ENTER)
	check(g.screen=="ready","return from card builder")
	g.begin()
	key(KEY_V)
	key(KEY_Q)
	key(KEY_2)
	key(KEY_4)
	check(g.ignition>0 and g.pierce and g.kit.mount_cd[2]>0,"disable cut-ins, keep gameplay")
	key(KEY_V)
	g.begin()
	g.cast(put_card(2))
	check(g.ignition>0 and g.kit.grave.has(2),"hand spell cut-in")
	key(KEY_ENTER)
	check(g.ignition>0 and g.cd("blaze")==5,"buff is local")
	g.begin()
	g.change_form(4)
	g.attack(false,false)
	g.kit.unlock()
	g.change_form(1)
	g.update_shots(0.02)
	check(g.shots[0].form==4 and g.shots[0].trail.size()>1,"projectiles keep launch form")
	g.melee=true
	g.attack(true,true)
	check(g.effects.any(func(e):return e.kind=="ray") and g.shots.size()==1,"charged beam")
	g.begin()
	g.change_form(1)
	g.kit.unlock()
	g.change_form(3)
	for id in [2,4,5]:
		g.kit.consume(put_card(id))
		g.kit.tick(8.5)
	g.cast(put_card(6))
	g.select_item(2,true)
	g.select_item(1)
	check(g.kit.form==3 and not g.kit.blocked(1) and g.kit.valid(g.counts),"enhanced recovery unlocks the wheel")
	g.begin()
	g.boss_hp=3300
	g.update_mode(0.01,false)
	g.turn=4
	g.pattern()
	check(g.beam_lanes.size()==3 and g.cd("windup")>0,"late laser lanes")
	g.cast(put_card(3))
	check(g.cd("windup")==0 and g.cd("beam")==0,"interrupt charge")
	g.begin()
	g.timers.beam=0.4
	g.projectile("orb",g.pos+Vector2(30,0),Vector2.RIGHT,10)
	g.projectile("orb",g.pos+Vector2(345,0),Vector2.RIGHT,10)
	g.projectile("shot",g.pos,Vector2.RIGHT,10)
	g.mobs.append({"ally":0,"stun":0.0,"p":g.pos})
	g.cast(put_card(3))
	check(g.cd("beam")==0.4,"beam already fired")
	check(g.shots.size()==2 and g.shots[0].hostile and not g.shots[1].hostile,"jam radius")
	check(g.mobs[0].stun==2.0,"jam stun duration")
	g.strike(100,0)
	check(g.boss_hp==g.BOSS_HP-85,"jam grants no damage")
	for id in [2,5]:
		g.kit.consume(put_card(id))
		g.kit.tick(10)
	g.kit.equip(3)
	g.timers.windup=1
	g.cast(3)
	check(g.stagger==180 and g.shots.size()==1 and not g.shots[0].hostile,"enhanced jam")
	g.begin()
	g.strike(100,0,false,g.boss.y+90)
	check(absf(g.boss_hp-(g.BOSS_HP-38.25))<0.01,"hull hit")
	g.timers.armor=2
	g.strike(100,0,false,g.boss.y)
	check(absf(g.boss_hp-(g.BOSS_HP-96.05))<0.01,"guarded core")
	g.timers.windup=1
	g.strike(100,0,false,g.boss.y)
	check(absf(g.boss_hp-(g.BOSS_HP-198.05))<0.01,"charging core")
	g.begin()
	g.pos=Vector2(963,420)
	g.next_attack=15
	for i in 269: g.simulate(1.0/60)
	check(g.cd("pulse")>1 and g.hp==g.MAX_HP,"close warning")
	g.cast(put_card(3))
	check(g.cd("pulse")>0,"jam cannot stop overload")
	g.timers.pulse=0.01
	g.simulate(0.02)
	check(g.hp==g.MAX_HP-350 and g.pos.x<750 and g.cd("stun")>0,"pulse stuns and pushes")
	g.begin()
	g.pos=Vector2(980,416)
	g.melee=true
	g.projectile("orb",g.pos+Vector2(90,0),Vector2.ZERO,10)
	g.attack(false,false)
	check(g.queued_cut and g.stagger==0,"melee windup")
	g.cut_contact()
	check(g.shots[0].age==0 and g.stagger==24,"light has no free clear")
	g.timers.attack=0
	g.attack(true,false)
	g.cut_contact()
	check(g.shots[0].age>6 and g.stagger==82,"heavy clears and breaks")
	g.begin()
	g.change_form(1)
	check(g.cd("relay")==0,"first launch has no relay")
	g.energy=45
	g.kit.tick(3)
	g.change_form(3)
	check(g.cd("relay")==4 and g.energy==795,"swap reward")
	g.mode=0
	g.plating=0
	var prev=g.boss_hp
	var before=g.stagger
	g.strike(100,100)
	check(g.boss_hp==prev-120 and g.stagger==before+140,"swap boosts")
	g.kit.tick(28)
	g.cutin_left=0
	g.change_form(1)
	check(g.cutin_left==0,"repeat deployment without intro")
	g.begin()
	var k=g.kit
	check(k.deck.size()==17 and k.valid(g.counts),"draw three")
	g.change_form(1)
	g.change_form(3)
	check(k.form==1 and k.stock[1]==1,"global CD")
	k.tick(3.1)
	g.change_form(3)
	check(k.used[1]==1 and k.lock[1]==27,"independent CD")
	g.cast(put_card(1))
	check(k.lock[1]==0 and k.swap_cd==0,"reset swap cooldowns")
	g.change_form(2)
	check(g.close_combat() and g.cd("power")>0 and g.menu=="recover_card","fire and swap buff")
	g.select_item(1)
	g.select_item(1)
	check(k.used[1]==0 and k.stock[1]==2 and k.grave.is_empty() and k.valid(g.counts),"salvage")
	k.tick(10)
	g.timers.link=0
	for id in [2,4,5]:
		g.energy=g.MAX_EN
		g.cast(put_card(id))
		k.tick(10)
		g.timers.link=0
	check(k.grave.size()==3 and g.charm==false,"enhancement is checked before consumption")
	g.energy=g.MAX_EN
	g.cast(put_card(0))
	check(g.searches==2 and not g.choices.has(0),"double search")
	g.select_item(g.choices[0])
	g.select_item(g.choices[0])
	check(k.reserve.size()==1 and k.valid(g.counts),"deferred slot")
	k.consume(0)
	check(k.reserve.is_empty() and k.valid(g.counts),"next slot filled")
	g.cast(3)
	check(k.mount_cd[2]>0 and k.valid(g.counts),"mounted skill is not a card")
	g.hp=5
	g.energy=0
	g.timers.clear()
	g.hurt(80)
	check(g.hp==1500 and k.form==0 and g.revived,"revive")
	k.tick(4)
	g.change_form(4)
	g.timers.clear()
	g.boss_mark.clear() # Isolate emergency ejection from the previous form’s damage debuff.
	g.energy=0
	g.hurt(g.MAX_HP)
	check(g.hp==0,"second death")
	for id in g.Kit.CARDS.size():
		g.begin()
		g.change_form(1)
		g.change_form(2)
		var slot=put_card(id)
		for j in 3:
			g.kit.grave.append(g.kit.deck.pop_front())
		g.cast(slot)
		for j in 4:
			if g.menu=="": break
			g.select_item(g.choices[0])
		g.update_shots(0.02)
		check(g.kit.valid(g.counts),"cast %d"%id)
	for id in range(1,5):
		g.begin()
		g.change_form(id)
		g.cast(3)
		g.attack(false,false)
		check(g.kit.valid(g.counts) and g.kit.mount_cd[id]>0,"mounted %d"%id)
	g.begin()
	for f in [1,2,1,3]:
		g.kit.unlock()
		g.change_form(f)
		while g.menu!="": g.cancel_menu()
	g.kit.unlock()
	g.change_form(1)
	check(g.kit.form==3 and g.kit.stock[1]==0,"spent frames stay unavailable")
	g.begin()
	for j in 20:
		g.kit.consume(g.kit.hand.find_custom(func(id):return id>=0))
		g.kit.tick(10)
	check(g.kit.grave.size()==20 and g.kit.valid(g.counts),"no auto reshuffle")
	g.begin()
	for j in 7200:
		if g.screen!="fight": break
		g.simulate(1.0/60)
	check(g.screen=="lose","loss")
	g.begin()
	g.change_form(2)
	for j in 18000:
		if g.screen!="fight": break
		g.pos=Vector2(970,g.boss.y)
		if not g.ignition: g.cast(3)
		g.timers.inv=0.1
		g.attack(false,false)
		g.simulate(1.0/30)
	check(g.screen=="win" and g.phase==3,"full three phase battle")
	g.begin()
	g.change_form(1)
	g.change_form(0,true)
	check(g.kit.form==1,"never manually unequip to zero")
	g.energy=150
	g.cast(put_card(4))
	check(g.kit.grave.size()==1 and g.energy==0,"hand spells cost 150 EN")
	g.cast(3)
	check(g.kit.mount_cd[1]==0,"mounted still costs energy")
	g.begin()
	var seen=[]
	for i in 12:
		if i%4==0: seen=[]
		check(not seen.has(g.mode) and g.mode!=g.next_mode,"shuffle bag")
		seen.append(g.mode)
		g.shift_mode()
	g.begin()
	g.cast(put_card(11))
	g.cast(put_card(4))
	g.facilities(13)
	check(g.kit.ephemeral.has(true),"work returns temporary")
	var slot2=g.kit.ephemeral.find(true)
	if slot2!=-1: g.kit.consume(slot2)
	check(g.kit.exiled.size()==1 and g.kit.valid(g.counts),"exile and ledger")
	g.begin()
	g.kit.equip(1)
	g.kit.equip(3)
	g.supply=100
	g.kit.consume(0)
	g.resupply()
	g.select_item(1)
	check(g.kit.stock[1]==2 and g.kit.grave.is_empty() and g.kit.valid(g.counts),"supply recovery")
	g.begin()
	g.next_attack=99
	g.cast(put_card(10))
	g.cast(put_card(12))
	g.simulate(0.01)
	g.facilities(16)
	check(g.menu=="base","base offers grave choices")
	while g.menu: g.select_item(g.choices.front())
	check(g.kit.grave.is_empty() and g.kit.valid(g.counts),"base recovers")
	g.begin()
	g.mode=0
	g.plating=0
	g.timers.broken=3
	g.strike(100,0,false,null,false,"melee")
	check(g.boss_hp==g.BOSS_HP-200,"broken melee double")
	g.begin()
	g.projectile("rocket",g.pos+Vector2(80,0),Vector2.LEFT,10)
	g.projectile("orb",g.pos-Vector2(80,0),Vector2.LEFT,10)
	g.cast(put_card(3))
	check(g.shots.size()==2,"jam leaves rockets and rear bullets")
	g.begin()
	g.mode=1
	g.plating=1300
	g.strike(100,1,false,null,false,"gun")
	check(g.plating==1300,"fortress shield blocks ranged")
	g.strike(660,1,false,null,false,"melee",2)
	check(g.plating==0,"fire breaks plating")
	g.begin()
	g.kit.equip(2)
	g.pos=Vector2(990,400)
	g.attack(false,false)
	g.simulate(0.04)
	check(g.boss_hp==g.BOSS_HP,"no premature melee hit")
	for j in 12: g.simulate(0.016)
	check(g.boss_hp<g.BOSS_HP and not g.queued_cut,"contact resolves once")
	g.begin()
	g.kit.consume(0)
	g.energy=0
	for i in 3: g.spell_chain()
	check(g.energy==0 and g.extra_charge,"chain empowers without duplicate EN")
	g.spell_chain()
	check(g.kit.slots[0]==0,"fourth link primes refill")
	g.spell_chain()
	check(g.kit.grave.is_empty() and g.kit.valid(g.counts),"fifth link returns card")
	g.begin()
	g.guarding=true
	g.guard_time=4
	g.hurt(90)
	check(g.guarding and g.hp==g.MAX_HP-171,"late guard retains 10 percent")
	g.begin()
	g.change_form(1)
	g.mode=1
	g.plating=1300
	g.stagger=1490
	g.cast(put_card(1))
	g.change_form(2)
	while g.menu: g.select_item(g.choices.front())
	check(g.cd("broken") and g.cd("power") and not g.plating,"linked swap breaks tower")
	g.cast(3)
	g.pos=Vector2(965,g.boss.y)
	g.cutin_left=0
	for frame in 57: g._process(1.0/60)
	var button=InputEventMouseButton.new()
	button.button_index=MOUSE_BUTTON_RIGHT
	button.pressed=true
	g._input(button)
	for frame in 35: g._process(1.0/60)
	button.pressed=false
	g._input(button)
	for frame in 27: g._process(1.0/60)
	check(g.burst_damage>g.BOSS_HP*0.1 and absf(g.BOSS_HP-g.boss_hp-g.burst_damage)<0.01 and g.kit.valid(g.counts),"charged burst removes over a tenth")
	print("Linked swap + charged strike: ",snappedf(100*g.burst_damage/g.BOSS_HP,0.1),"%")
	print("CHECKS: ",n," failures: ",failures)
	g.audio.reset_score()
	g.free()
	await create_timer(.15).timeout
	quit(1 if failures else 0)
