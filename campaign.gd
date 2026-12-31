extends "res://training.gd"

enum Stage { ROZE, ZEKE, HAMP, AZALEA, CAMELLIA, PAIR, SPECTRA }
const TARGETS=["露世","泽克","汉普","阿泽莉亚","卡米丽娅","阿泽莉亚 & 卡米丽娅","斯佩克特拉"]
const TITLES=["越境的红刃","失控的钢翼","归途的巨影","节制的代价","掌心的绿光","同调作战","最后的闪刀"]
const CALLSIGNS=["ROZE","ZEKE","H.A.M.P.","AZALEA","CAMELLIA","TWIN LINK","SPECTRA"]
const TONES=[Color("ff628f"),Color("ff84da"),Color("ff6652"),Color("cf94ff"),Color("54ffbc"),Color("bba4ff"),Color("ff50cd")]
const SECTORS=[
	["城外警戒线","云廊追击","无人机前锋"],
	["废墟上空","两翼狙击","回旋护卫","装甲输送队"],
	["封锁空域","穿越雷网","舰炮射界","拦截增援"],
	["夜幕突入","螺旋走廊","交错航迹","节制卫队"],
	["地下入口","棱镜回廊","维修中枢","翠色防线"],
	["分头迎击","钳形包围","双星环流","切断增援"],
	["突破天穹","卫星阵列","镜面轨道","最后防线","核心禁区"]]
# First line sets the scene, second is the pilots' exchange at contact. The last
# two lines run only after victory, so retrying cannot advance the narrative.
const STORY=[
	["机器替人类打了几百年的仗。十三岁生日这天，零衣接过三贤者托付的闪刀。",
	"阿卡丝　「零衣，卡玛的防线破了！拦住机群，别让它们靠近避难所。」",
	"零衣　「等等……那张面罩下面，难道是人？」",
	"露世收起红刃，借着机群的掩护撤离。零衣第一次见到了另一个人类。",
	"她追着那个背影，想问问对方的名字。"],
	["西埃拉失踪两年了。寻找她的途中，零衣再次捕捉到那道红色的刀光。",
	"希默尔　「她和那台黑色机体的神经连在一起。先切断外面的控制信号。」",
	"露世　「别过来……泽克不听我的了！」",
	"零衣劈开驾驶舱，救下了一名昏迷的人类少女。",
	"她抱着少女飞离残骸，身后的警报却没有停下。"],
	["少女醒来。零衣把苹果切成两半，递过去一半。对方沉默很久，才说自己叫露世。",
	"零衣　「我还想知道你喜欢吃什么。等回去，我们慢慢聊吧。」",
	"露世　「是汉普！它会把这片空域和我们一起抹掉。」",
	"汉普坠落。露世望着手里的半个苹果，第一次没有服从撤退指令。",
	"她告诉零衣，敌方设施里还有和她一样、为战斗而生的孩子。"],
	["通往地下设施的航线被封锁了。送来通行密钥的人，自称卡米丽娅。",
	"露世　「阿泽莉亚和她都和我有一样的脸。我们是从同一份样本中诞生的。」",
	"阿泽莉亚　「谁也别想再用一道指令决定我的生死！」",
	"节制的白甲在空中解体。阿泽莉亚抛下盾牌，退入地下设施。",
	"零衣从碎片里找到了操纵驾驶员的纳米机器。露世认出了它们。"],
	["卡米丽娅曾救下困在废墟里的零衣。现在，她在设施深处守着昏迷的西埃拉。",
	"卡米丽娅　「他们说我们生来就是兵器。要是我不肯呢？」",
	"零衣　「那就和我们走。为什么还要举剑？」",
	"重剑落地。零衣刚伸出手，一道紫光便切断了她们之间的通路。",
	"阿泽莉亚接住了卡米丽娅。两架机体同时转向空中，重新启动。"],
	["阿泽莉亚夺走了控制中枢。失去指挥的无人机分成两群，挡在发射井前。",
	"卡米丽娅　「你说过，等这场仗结束，我们就能自己选想去的地方。」",
	"阿泽莉亚　「一起上，别给她们接近西埃拉的机会！」",
	"两把剑相继熄灭。阿泽莉亚却强行接通了两人的神经回路。",
	"发射井敞开，终极闪术兵器升空。两道微弱的心跳还藏在它的装甲之下。"],
	["微波卫星开始向地面传能。阿泽莉亚和卡米丽娅共同驾驶的斯佩克特拉正在充能。",
	"露世　「我去打开卫星的防线。零衣，等我发信号，我们一起切断供能！」",
	"零衣　「我看见她们了。两个人，我都要带回来。」",
	"两道刀光交汇，最后一颗微波卫星熄灭。零衣与露世从坠落的机体中救出了两名驾驶员。",
	"安顿好西埃拉和同伴后，她们飞向地平线，去寻找战火之外的幸存者。"]]
const WING_HP=35500.
const ACE_HP={Stage.ROZE:36500.,Stage.CAMELLIA:62600.,Stage.PAIR:41500.,Stage.SPECTRA:142000.}
var run_kind=""
var chapter=0
var unlocked_stage=0
const EMPTY_BOOK={"clears":0,"flawless":0,"rush":0,"wins":0,"drones":0,"time":0.,"losses":0,"breaks":0,"swaps":0,"spells":0,"best":{}}
# "records" is the original HARD section. Keep it intact on migration.
const BOOK_SECTIONS=["records","records_easy"]
var records=[EMPTY_BOOK.duplicate(true),EMPTY_BOOK.duplicate(true)]
var logbook: Dictionary:
	get: return records[int(easy_mode)]
var log_error=false
var took_hit=false
var incoming_hp=MAX_HP
var gate_time=0.
var gate_length=0.
var gate_text=""
var enraged=false
var pulse_delay=0.
var formation_clock=0.
var wave_size=0
const RADIO=[
	["西埃拉　「生日蛋糕还在桌上。平安回来，零衣。」","零衣　「刚才那一剑，她明明可以躲开。她在保护什么？」"],
	["零衣　「如果只有打倒她才能保护大家……我该怎么办？」","阿卡丝　「这个答案，我们这些机器给不了你。」"],
	["露世　「我在工厂里睁开眼睛时，他们给我的第一件东西就是剑。」","零衣　「那这块苹果，就算你收到的第一份礼物吧。」"],
	["露世　「扎德只要下达指令，纳米机器就会让她痛得站不起来。」","阿泽莉亚　「我受够了。卡玛也好，帝国也好，都给我消失！」"],
	["零衣　「坍塌把我们困在地下时，我还以为再也听不到他们的声音了。」","艾乐隆　「阿卡丝和希默尔已经不在了……西埃拉的信号还在！」"],
	["零衣　「停火！她把西埃拉挡在前面了。」","露世　「我从背后绕过去。等西埃拉脱离射界，你再出剑。」"],
	["卡米丽娅　「阿泽莉亚，断开连接！再这样下去，你也会……」","露世　「找到卫星了。她们的心跳还在，零衣，瞄准核心！」"]]
var radio_line=""
var counted_drones=0
var pilot={}
var partner={}
var hazards=[]
var echoes=[]
var resonance=0.
var assist=0.
var reinforcement_in=0.
var reinforcement_wave=0
var arrivals=[]
var breach=0.
var engine_velocity=Vector2.ZERO
var engine_facing=1.
var engine_turn=0.

var secrets=0

func log_path():
	return progress_path().get_basename()+"_story.cfg"

func _ready():
	super()
	# Keep the original project name in project.godot to preserve the user:// directory.
	get_window().title="闪刀姬 · 空域"
	var file=ConfigFile.new()
	if file.load(log_path())==OK:
		easy_mode=file.get_value("options","easy",false)
		secrets=int(file.get_value("options","secrets",0))
		for index in BOOK_SECTIONS.size():
			for k in EMPTY_BOOK:
				records[index][k]=file.get_value(BOOK_SECTIONS[index],k,records[index][k])
	# Unlocks are shared. Medals, times and match totals stay independent.
	var clears=records[0].clears | records[1].clears
	roze_selected=roze_available() and file.get_value("options","roze",false)
	set_zero(file.get_value("options","zero",false))
	while unlocked_stage<Stage.SPECTRA and clears & (1<<unlocked_stage):
		unlocked_stage+=1

func roze_available():
	return bool((records[0].clears | records[1].clears) & (1<<Stage.ZEKE))

func save_log():
	var file=ConfigFile.new()
	file.set_value("options","easy",easy_mode)
	file.set_value("options","roze",roze_selected)
	file.set_value("options","zero",zero_selected)
	file.set_value("options","secrets",secrets)
	for index in BOOK_SECTIONS.size():
		for k in EMPTY_BOOK: file.set_value(BOOK_SECTIONS[index],k,records[index][k])
	log_error=file.save(log_path())!=OK

func switch_difficulty():
	easy_mode=not easy_mode
	save_log()
	audio.cue("select")

func easy_boss():
	return easy_mode and run_kind!="" and not lab and chapter!=Stage.ROZE and arena in [Arena.ZEKE,Arena.HAMP,Arena.AZALEA,Arena.ACE]

func start_route(id,kind):
	pilot={}
	partner={}
	hazards.clear()
	echoes.clear()
	gate_time=0.
	enraged=false
	chapter=id
	run_kind=kind
	counted_drones=0
	incoming_hp=MAX_HP
	if kind=="story":
		begin()
		kit.sortie=true
		arena=Arena.SWARM
		mode=0
		plating=0
		wave_index=0
		reserve=0
		epilogue=0.
		z_intro=0.
		capture=0.
		wave_pause=0.
		spawn_wave()
	else: start_target()

func prepare():
	run_kind=""
	gate_time=0.
	pilot={}
	partner={}
	hazards.clear()
	echoes.clear()
	enraged=false
	super()

func launch(preview_hand=false):
	# The last flight lesson calls launch directly.
	if lesson>=0 or screen=="ready":
		prepare()
		screen="route"
	else: super(preview_hand)

func start_target():
	pilot={}
	partner={}
	hazards.clear()
	echoes.clear()
	z_intro=0.
	capture=0.
	epilogue=0.
	enraged=false
	resonance=5.8
	reinforcement_wave=0
	reinforcement_in=1.8 if chapter==Stage.SPECTRA else 2.45
	arrivals.clear()
	engine_velocity=Vector2.ZERO
	engine_facing=1.
	engine_turn=0.
	breach=0.
	assist=0.
	gate_time=0.
	took_hit=false
	if chapter==Stage.HAMP: launch_hamp()
	elif chapter==Stage.AZALEA: launch_azalea()
	else:
		begin()
		mode=0
		plating=0
		kit.sortie=true
		timers.note=0.
		if chapter==Stage.ZEKE:
			enter_zeke()
			timers.note=0.
			z_intro=0.
		else:
			arena=Arena.ACE
			boss_hp=ACE_HP[chapter]
			old_health=boss_hp
			pilot=actor(chapter,boss)
			if chapter==Stage.SPECTRA: deploy_seals()
			if chapter==Stage.PAIR:
				boss.y=508
				pilot=actor(Stage.CAMELLIA,boss)
				var at=Vector2(964,232)
				spawn_drone(at,at,"fan",WING_HP,0,INF)
				partner=mobs.back()
				partner.merge(actor(Stage.AZALEA,at),true)
				partner.wing=true
				partner.radius=50.
				partner.left=1.65
	hp=incoming_hp
	show_gate(STORY[chapter][2] if run_kind=="story" else TARGETS[chapter],3.25 if chapter==Stage.SPECTRA else 1.85)

func show_gate(line,span):
	cancel_trigger()
	pending_attack.clear()
	guarding=false
	close_select()
	gate_text=line
	gate_length=span
	gate_time=span
	for node in core_seals:
		node.launch=boss+fin_socket(node.slot,t+span)
		node.p=node.launch
	audio.cue("alert")

func simulate(dt):
	if run_kind and gate_time>0:
		gate_time=maxf(0.,gate_time-dt)
		return
	super(dt)

func hit_unit(m,amount,f=-1,limit=INF):
	var old_hp=m.hp
	super(m,amount,f,limit)
	if run_kind and arena!=Arena.SWARM and old_hp>0 and m.hp<=0 and not m.get("wing",false) and m.get("role")!="pod":
		counted_drones+=1
	if amount>0 and (m.get("wing",false) or m.get("module",false)):
		m.flash=.073
		if m.get("wing",false): check_fury(m,m.hp,WING_HP)

func lose_health(damage,blocked):
	var awaiting_rescue=support and not support.called
	super(damage,blocked)
	# A lethal hit still counts even if the rescue immediately refills HP.
	if run_kind and arena!=Arena.SWARM and (last_loss>0 or (awaiting_rescue and support.called)):
		took_hit=true

func log_segment():
	logbook.time+=t
	logbook.drones+=counted_drones
	counted_drones=0
	logbook.swaps+=summary.swaps
	logbook.breaks+=summary.breaks
	logbook.spells+=summary.hands+summary.mounts

func finish_battle():
	if not run_kind:
		super()
		return
	if screen!="fight": return
	if not partner.is_empty() and (partner.hp<=0 or boss_hp<=0):
		resolve_pair()
	if hp>0 and boss_hp>0: return
	super()
	log_segment()
	epilogue=0.
	if screen=="win":
		logbook.wins+=1
		if not took_hit: logbook.flawless|=1<<chapter
		if run_kind=="story":
			logbook.clears|=1<<chapter
			unlocked_stage=maxi(unlocked_stage,mini(chapter+1,Stage.SPECTRA))
		if run_kind=="rush" and chapter==Stage.SPECTRA: logbook.rush+=1
		var key=str(chapter)
		logbook.best[key]=minf(t,logbook.best.get(key,INF))
		if chapter==Stage.SPECTRA: finale=2.85
	else: logbook.losses+=1
	save_log()

func resolve_pair():
	if boss_hp<=0 and partner.hp>0:
		pilot=partner
		boss_hp=partner.hp
		old_health=boss_hp
		boss=partner.p
		boss_mark=partner
		stagger=0.
		timers.broken=0.
		burns=burns.filter(func(b): return b.target==partner)
		for b in burns: b.target=null
	mobs.erase(partner)
	partner={}
	hazards.clear()
	if boss_hp>0:
		pilot.next=""
		set_action(pilot,"idle",.56)
		phase=2
		clear_hostile()
		say("同步中断  /  "+TARGETS[pilot.id]+"  单机超限",1.8)
		fx("nova",boss,TONES[pilot.id],207,.46)

func vulnerable_hp():
	if core_seals or (run_kind and gate_time>0): return 0.
	if run_kind and arena==Arena.ZEKE and not enraged: return maxf(0.,boss_hp-ZEKE_HP*.6)
	if arena==Arena.ACE and chapter==Stage.SPECTRA and phase<3:
		return maxf(0.,boss_hp-ACE_HP[chapter]*(.69 if phase==1 else .32))
	return super()

func strike(dmg,poise,ignore=false,hit_y=null,fire_hit=false,source="spell",shooter=-1):
	if core_seals or (run_kind and gate_time>0): return
	super(dmg,poise,ignore,hit_y,fire_hit,source,shooter)
	if arena==Arena.ACE and chapter==Stage.PAIR:
		check_fury(pilot,boss_hp,WING_HP if pilot.id==Stage.AZALEA else ACE_HP[Stage.PAIR])
	if run_kind and arena==Arena.ZEKE and not enraged and boss_hp<=ZEKE_HP*.6+.001:
		enraged=true
		for s in shots: s.age=10.
		effects.clear()
		enter_zeke(false)
		burst_damage=0.
		timers.note=0.
		z_intro=0.
		phase=2
		z_move=1.15
		support_time=2.8
		pulse_delay=1.55
		for k in ["broken","flash","big_hit","fragile","memory","immune","silenced","beam","windup","z_cut","z_dash","execution","backstep","armor","snare","commandeer","tether","transforming"]:
			timers[k]=0.
		timers.inv=1.
		beam_lanes.clear()
		shake=0.
		show_gate("露世　「我的手……动不了！快躲开，零衣！」",2.6)

func zeke_phase():
	if not run_kind: return super()
	return 2 if enraged else 1

func zeke_step(dt,firing):
	if run_kind and enraged and special=="scissor" and stage_time<=dt*1.24 and not cd("broken") and boss_hp<ZEKE_HP*.45:
		for side in [-1,1]:
			var axis=Vector2.from_angle(side*.68)
			for dir in [-1,1]:
				var edge=scissor_point+axis*dir*313.
				bouquet(edge,-axis*dir,3,.22,281,1)
				fx("impact",edge,TONES[1],80,.24)
	if not run_kind or not enraged:
		super(dt,firing)
		return
	super(dt*1.24,firing)
	if cd("broken") or capture>0 or special: return
	pulse_delay-=dt*boss_tempo()
	if pulse_delay<=0:
		pulse_delay=3.9 if close_combat() else 2.85
		var axis=boss.direction_to(pos)
		if boss_hp<ZEKE_HP*.45:
			for side in [-1,1]:
				for j in 7:
					pellet(boss,axis.rotated(side*(.21+j*.196)),382.-22.*j,LOW,1)
			if not cd("snare"): timers.scissor_cd=0.
		else:
			for j in range(2,20):
				pellet(boss,axis.rotated(TAU*j/21.),242.+45.*sin(j*2.),LOW,1)
		fx("nova",boss,TONES[1],154,.33)

# Successive formations enter from alternating edges. Shooter, healer and
# ramming logic remain shared with boss escorts, including control and jam.
const GROUPS=[
	["fan","fan","bloom","fan","spiral"],
	["sniper","fan","ram","sniper","bloom","fan"],
	["spiral","spiral","fan","bloom","fan","ram"],
	["medic","fan","ram","fan","spiral","sniper","bloom"],
	["ram","ram","fan","sniper","fan","bloom"],
	["bloom","fan","spiral","sniper","spiral","fan","bloom"],
	["sniper","spiral","ram","medic","fan","sniper","fan","ram"]]
const FORMATIONS=[[0,2,1],[1,4,2,3],[4,1,5,3],[2,5,1,6],[3,2,6,5],[4,6,5,3],[1,5,6,4,6]]

func spawn_wave():
	if run_kind!="story":
		super()
		return
	wave_pause=0.
	formation_clock=0.
	var shape=FORMATIONS[chapter][wave_index]
	var group=GROUPS[shape]
	wave_size=group.size()
	for i in wave_size:
		var dir=-1 if i%2 and shape in [1,4,6] else 1
		var start=Vector2(720+dir*(770+41*i),155+i*67)
		if shape in [2,5]: start=Vector2(694+90*i,-80-35*i)
		var role=group[i]
		if chapter>0 and i==wave_index%wave_size and wave_index>0:
			role="lance" if (chapter+wave_index)%2 else "relay"
		elif chapter>=3 and i==wave_size-1 and wave_index>=2:
			role="relay" if (chapter+wave_index)%2 else "lance"
		var hull=275+chapter*37+wave_index*19+(140 if role=="medic" else 0)
		spawn_drone(start,formation(i),role,hull,i,1.75+.23*i)
	wave_alive=wave_size
	timers.radio=0.
	if wave_index in [1,2]:
		radio_line=RADIO[chapter][wave_index-1]
		timers.radio=4.
	else: say(SECTORS[chapter][wave_index]+"    /    %02d"%wave_size,1.5)
	audio.cue("rush")

func formation(i):
	var dir=1 if i%2==0 else -1
	var u=formation_clock
	var a=TAU*i/wave_size
	var q=Vector2(720,405)
	match FORMATIONS[chapter][wave_index]:
		0: return Vector2(810+absf(i-2)*142,193+i*103)
		1: return q+Vector2(dir*(445+85*sin(u)),(floori(i/2.)-1)*166)
		2: return Vector2(845,404)+Vector2.from_angle(a+u*.65)*Vector2(343,186)
		3: return Vector2(1080,400) if not i else Vector2(876,408)+Vector2.from_angle(a+u*.48)*Vector2(285,217)
		4: return Vector2(720+dir*385*cos(u*.45),187+i*88)
		5: return q+Vector2(479*sin(a+.64*u),205*sin(a*2+1.28*u))
	return q+Vector2(dir*(278+129*sin(.67*u)),191*sin(a+dir*u*.82))

func split_fan_angle(m,j):
	var spread=.095+j*.14
	if chapter==3: spread+=.16*sin(t*2.+m.slot)
	return spread

func fire_pattern(m):
	# Distinct chapter volleys reuse the usual ownership, graze and jam rules.
	if run_kind!="story" or arena!=Arena.SWARM:
		super(m)
		return
	var axis=m.p.direction_to(pos)
	if m.role=="fan" and chapter in [1,3,5]:
		m.warn=false
		m.fire=3.25
		for side in [-1,1]:
			for j in 4:
				var spread=split_fan_angle(m,j)
				pellet(m.p,axis.rotated(spread*side),204+27*j,LOW,1 if side<0 else 0,m)
		return
	if m.role=="bloom" and chapter in [2,4,6]:
		m.warn=false
		m.fire=4.
		var lobes=4 if chapter==2 else (5 if chapter==4 else 6)
		for j in lobes:
			var ray=Vector2.from_angle(m.angle+j*TAU/lobes)
			for k in range(-2,3):
				pellet(m.p,ray.rotated(k*.117),299-48*abs(k),LOW,(j+chapter)%3,m)
		m.angle+=PI/lobes
		return
	super(m)

func swarm_step(dt):
	if run_kind!="story":
		super(dt)
		return
	formation_clock+=dt
	for m in mobs: m.goal=formation(m.slot)
	squad_step(dt)
	var nearest=closest_enemy(pos)
	if nearest!=null: boss=nearest
	update_shots(dt)
	wave_alive=0
	for m in mobs:
		if m.hp<=0:
			wreck(m,Color("ff9950"),78,.34)
			gain_supply(3)
			counted_drones+=1
		elif m.ally<=0: wave_alive+=1
	mobs=mobs.filter(func(m):return m.hp>0)
	if wave_alive or hp<=0: return
	if wave_pause<=0:
		clear_hostile()
		mobs.clear()
		wave_pause=1.2
		if wave_index+1==SECTORS[chapter].size(): say("机群肃清   /   检测到高能反应",1.2)
	wave_pause-=dt
	if wave_pause>0: return
	wave_index+=1
	if wave_index<SECTORS[chapter].size():
		hp=minf(MAX_HP,hp+100)
		spawn_wave()
	else:
		log_segment()
		save_log()
		var rig=support
		var deployed=roze!=null
		var prior=kit.form
		var was_b=melee
		var cds=kit.mount_cd.duplicate()
		start_target()
		if rig:
			support=rig
			if deployed:
				roze=rig
				roze.dash_attack={}
				roze.bees.fill(pos)
				kit.equip_support(prior)
			else:
				kit.equip(prior)
				kit.unlock()
			melee=was_b
			kit.mount_cd=cds

func actor(id,at):
	return {"p":at,"id":id,"axis":Vector2.LEFT,"state":"idle","move":"","step":0,"origin":at,
		"end":at,"left":.83,"span":.83,"stun":0.,"hit":false,"bag":[],"next":"","flash":0.,"fury":false,"last":"","drift":Vector2.ZERO}

func fighter_radius():
	if arena==Arena.ACE: return 137. if chapter==Stage.SPECTRA else 51.
	return super()

func mode_multiplier(f,source):
	if arena!=Arena.ACE: return super(f,source)
	if source=="melee" and pilot.state=="recover": return 1.52
	return 1.

func laser_charging():
	if arena!=Arena.ACE: return super()
	return hazards.any(func(h): return h.kind in ["beam","eclipse"] and h.wait>0.)

func disrupt():
	if arena!=Arena.ACE:
		super()
		return
	hazards.clear()
	rest(pilot,1.15)
	if partner: rest(partner,.9)

func set_action(a,state,span):
	a.state=state
	a.span=span
	a.left=span
	a.hit=false

func rest(a,span):
	a.next=""
	set_action(a,"recover",span)

func line_attack(origin,end,delay,width,damage,tint,life=.22,kind="beam"):
	hazards.append({"kind":kind,"from":origin,"to":end,"wait":delay,"delay":delay,
		"r":width,"damage":damage,"hue":tint,"life":life,"duration":life,"hit":false})

func hazard_step(dt):
	for h in hazards.duplicate():
		if h.wait>0:
			h.wait=maxf(0,h.wait-dt)
			if h.wait>0: continue
			if h.kind=="aid":
				clear_hostile()
				ray_flash(h.from,boss,TONES[0])
				strike(3500,300,true)
				assist=1.
			elif h.kind=="seed":
				fx("nova",h.from,h.hue,h.r*1.4,.36)
				for i in 8:
					var dir=Vector2.from_angle(i*PI/4.+t)
					pellet(h.from+dir*21.,dir,218,LOW,2)
			else:
				shake=maxf(3.,minf(9.,h.r*.14))
				fx("impact",h.from,h.hue,90,.2)
			if not cd("ace_sound"):
				timers.ace_sound=.14
				audio.cue("boom" if h.r>38 else "impact")
		h.life-=dt
		if h.hit or h.kind=="aid": continue
		var point=h.from if h.kind=="seed" else Geometry2D.get_closest_point_to_segment(pos,h.from,h.to)
		if pos.distance_to(point)<h.r:
			h.hit=true
			hurt(h.damage,true,130,null,h.from-pos)
	hazards=hazards.filter(func(h):return h.life>0)

func bouquet(at,axis,count,spacing,speed,style):
	for i in count:
		var k=i-(count-1)*.5
		pellet(at,axis.rotated(k*spacing),speed-absf(k)*7,LOW,style)

func check_fury(a,life,maximum):
	if a.fury or life<=0 or life>maximum*.5: return
	a.fury=true
	a.bag=["森罗" if a.id==Stage.CAMELLIA else "断月"]
	fx("nova",a.p,TONES[a.id],173,.43)
	fx("burst",a.p,Color("ff5376"),85,.34)
	audio.cue("alert")
	resonance=maxf(resonance,3.2)

func cue_move(a,move):
	a.move=move
	a.origin=a.p
	var target=pos+style_drift*64.
	a.axis=a.p.direction_to(target)
	if a.axis==Vector2.ZERO: a.axis=Vector2.LEFT
	var wind=.72
	var gap=a.p.distance_to(target)
	var c=TONES[a.id]
	match move:
		"绯樱":
			# A remembered point of aim. The escape lane rotates as each sword falls.
			wind=.92
			for j in 3:
				var axis=Vector2.from_angle(PI*j/3.+.34)
				line_attack(target-axis*301,target+axis*301,wind+.21*j,17,MID,c,.15,"petal")
			a.next="刺突" if boss_hp<ACE_HP[0]*.3 else "追刃"
		"棘冠":
			wind=.92
			var opening=target.direction_to(Vector2(720,405)).angle()
			for j in range(1,6):
				var d=Vector2.from_angle(opening+TAU*j/6.)
				var start=target+d*257.
				line_attack(start,start-d*233.,wind+.11*abs(j-3),21,MID,c,.24,"thorn")
			a.next="翠羽" if chapter==Stage.PAIR else "逆袈裟"
		"断月","回锋":
			wind=.61 if move=="断月" else .49
			a.end=(target+a.axis*184.).clamp(Vector2(90,148),Vector2(1350,668))
			if move=="断月":
				a.next="回锋"
				for side in [-1,1]:
					var start=a.p+a.axis.orthogonal()*side*152.
					line_attack(start,start+a.axis*1640,wind+.34,15,MID,c)
		"森罗":
			wind=.78
			for j in 5:
				var knot=(target+Vector2.from_angle(TAU*j/5.+a.axis.angle())*186.).clamp(Vector2(45,113),Vector2(1395,709))
				line_attack(knot,knot,wind+j*.125,65,MID,c,.13,"seed")
			a.next="折光"
		"剑雨":
			wind=.75
			var axis=Vector2(.45 if a.p.x>720 else -.45,1.)
			for j in range(-2,3):
				var spot=target+Vector2(j*165,0)
				line_attack(spot-axis*752,spot+axis*752,wind+abs(j)*.15,16,MID,c)
		"刺突","追刃","合击","逆袈裟":
			wind=.54 if move=="追刃" else (.97 if move=="合击" else .7)
			a.end=(a.p+a.axis*minf(gap+142,930)).clamp(Vector2(96,160),Vector2(1340,657))
			if move=="合击":
				a.end=(target+a.axis*67.).clamp(Vector2(96,160),Vector2(1340,657))
				if a.fury:
					wind+=.23 if a.id==Stage.AZALEA else 0.
					a.next="回锋" if a.id==Stage.AZALEA else "断空"
			if move=="刺突": a.next="追刃"
			if move=="逆袈裟": a.next="断空"
			if move=="追刃" and a.fury: a.next="紫电"
		"红莲":
			wind=.6
		"残光":
			if a.get("band",0)==2: a.next="追刃"
			wind=.96
			for j in range(-1,2):
				var start=a.p+a.axis.orthogonal()*j*128
				line_attack(start,start+a.axis*1660,wind+abs(j)*.25,13,MID,c)
		"断空":
			wind=.68
		"碧落":
			if a.get("band",0)==2: a.next="剑雨"
			wind=.86
			for i in range(-1,2):
				var knot=(target+Vector2(i*225,-i*108)).clamp(Vector2(80,141),Vector2(1360,694))
				line_attack(knot,knot,wind+.22*abs(i),90,MID,c,.16,"seed")
		"折光":
			wind=1.06
			for i in range(-1,2):
				var start=a.p+a.axis.orthogonal()*i*154
				line_attack(start,start+start.direction_to(target)*1690,wind+.15*abs(i),17,HIGH,c)
		"紫电":
			wind=.82
			for i in 3:
				var x=clampf(pos.x+(i-1)*139,45,1395)
				line_attack(Vector2(x,76),Vector2(x,785),wind+.17*i,18,MID,c)
	set_action(a,"wind",wind)
	audio.cue("lock")

func next_move(a):
	if chapter in [Stage.ROZE,Stage.CAMELLIA]:
		var frac=boss_hp/ACE_HP[chapter]
		var band=2 if frac<=.30 else (1 if frac<=.65 else 0)
		if band>a.get("band",0):
			a.band=band
			a.bag.clear()
			cue_move(a,"绯樱" if a.id==Stage.ROZE else "棘冠")
			return
	if a.bag.is_empty():
		match a.id:
			Stage.ROZE: a.bag=["刺突","残光","红莲","刺突","红莲"]
			Stage.CAMELLIA: a.bag=["碧落","逆袈裟","折光","翠羽"]
			Stage.AZALEA: a.bag=["紫电","刺突","绞轮"]
		if a.get("band",0)>0: a.bag.append("绯樱" if a.id==Stage.ROZE else "棘冠")
		if a.fury:
			a.bag+=["森罗","剑雨"] if a.id==Stage.CAMELLIA else ["断月","幽狱"]
			if a.id==Stage.CAMELLIA: a.bag.append("棘冠")
		elif a.id==Stage.CAMELLIA and chapter!=Stage.PAIR: a.bag.append("剑雨")
		a.bag.shuffle()
		if a.bag.back()==a.move: a.bag.push_front(a.bag.pop_back())
	var action=a.bag.pop_back()
	if a.id==Stage.CAMELLIA and a.p.distance_to(pos)<207 and a.move!="断空" and action not in ["森罗","剑雨"]:
		a.bag.push_front(action)
		action="断空"
	cue_move(a,action)

func release_move(a):
	var move=a.move
	if move in ["刺突","追刃","合击","逆袈裟","断月","回锋"]:
		set_action(a,"rush",.29 if move=="逆袈裟" else .2)
		audio.cue("rush")
		return
	var c=TONES[a.id]
	match move:
		"断空":
			var axis=a.p.direction_to(pos)
			if a.p.distance_to(pos)<=242 and axis.dot(a.axis)>.05: hurt(HIGH)
			for j in [-1,0,1]: projectile("crescent",a.p,a.axis.rotated(j*.55)*523,MID)
			shake=5
		"剑雨":
			for side in [-1,1]:
				projectile("crescent",a.p,a.axis.rotated(side*.21)*605,MID)
		"红莲","翠羽","绞轮","幽狱":
			a.step=0
			a.tick=0.
			set_action(a,"volley",1.06)
			return
	fx("impact",a.p+a.axis*61,c,114,.2)
	audio.cue("impact")
	set_action(a,"strike",.31)

func pilot_step(a,dt):
	a.flash=maxf(0,a.flash-dt)
	if a.stun>0:
		a.stun=maxf(0,a.stun-dt)
		rest(a,.42)
		return
	# Keep warnings and collision clocks aligned. Increase tempo between telegraphs.
	var pace=1.17 if a.fury and a.state in ["idle","recover","strike"] else 1.
	if a.state in ["idle","recover"]: pace*=boss_tempo()
	a.left=maxf(0,a.left-dt*pace)
	var k=1.-a.left/a.span
	var fast=phase==2 or not partner.is_empty()
	match a.state:
		"idle":
			a.axis=a.p.direction_to(pos)
			var side=1 if a.p.x>=pos.x else -1
			var goal=pos+Vector2(side*(426 if a.id==Stage.ROZE else 337),177*sin(t*2.+a.id))
			if not partner.is_empty():
				goal.y=235 if a.id==Stage.AZALEA else 559
				if a.id==Stage.AZALEA: goal.x=1430.-pilot.p.x
			if a!=pilot or not cd("snare"):
				a.p=a.p.move_toward(goal.clamp(Vector2(121,174),Vector2(1314,642)),dt*(574 if a.fury else 442))
			if a.left<=0: next_move(a)
		"wind":
			if a.left<=0: release_move(a)
		"rush":
			var past=a.p
			a.p=a.origin.lerp(a.end,smoothstep(0.,1.,k))
			echoes.append({"id":a.id,"p":past,"axis":a.axis,"life":.18})
			if not a.hit and Geometry2D.get_closest_point_to_segment(pos,past,a.p).distance_to(pos)<54:
				a.hit=true
				hurt(HIGH if a.move=="逆袈裟" else MID)
			if a.left<=0:
				if a.move in ["回锋","追刃"] and (a.fury or a.id==Stage.ROZE):
					bouquet(a.p,-a.axis,7,.28,363,1 if a.fury else 0)
				if a.move=="合击":
					for j in 12: pellet(a.p,Vector2.from_angle(j*TAU/12.+a.id*.24),248,LOW,1 if a.id==Stage.AZALEA else 2)
					shake=6
				set_action(a,"strike",.21)
		"volley":
			a.tick-=dt
			if a.tick<=0:
				a.tick=.21 if a.fury else .26
				var at=a.p+a.axis*58
				if a.move=="红莲":
					bouquet(at,a.axis.rotated(.105*(a.step%2)),7,.215,376,0)
				elif a.move=="幽狱":
					for j in 5:
						var ray=a.axis.rotated(TAU*j/5.)
						for side in [-1,1]: pellet(at,ray.rotated(side*(.51-.083*a.step)),305+a.step*14,LOW,1)
				elif a.move=="翠羽":
					for j in 13:
						pellet(at,Vector2.from_angle(j*TAU/13.+.21*a.step),234.+a.step*24.,LOW,2)
				else:
					bouquet(at,a.p.direction_to(pos),5,.25,410,1)
				a.step+=1
				fx("impact",at,TONES[a.id],52,.15)
			if not a.left: rest(a,.63)
		"strike":
			if not a.left:
				if a.next:
					var move=a.next
					a.next=""
					cue_move(a,move)
				else: rest(a,.49 if fast else .55)
		"recover":
			if not a.left: set_action(a,"idle",.45 if fast else .5)

func select_salvo(a):
	if a.bag: return a.bag.pop_back()
	var gap=a.p.distance_to(pos)
	var options={"日冕":4.+style_gun*3.,"星轨":4.,"棱光炮":4.+style_guard*5.,
		"贯星":8. if gap>450 else 2.,"围猎":6. if gap<300 else 3.,"扇扫":5.}
	if phase>1:
		options["双极"]=5.
		if not core_seals: options["天坠"]=3.+phase
	if phase==3:
		options["裂界"]=7.
		options["食甚"]=7.
		if boss_hp<ACE_HP[6]*.16 and not a.get("eclipse",false):
			a.eclipse=true
			a.bag=["贯星"]
			return "食甚"
	if cd("snare"): options.erase("贯星")
	options.erase(a.move)
	options.erase(a.last)
	return draw_move(options,a.move)

func drift_engine(a,dt):
	if cd("snare") or breach>0: return
	var speed=755.+phase*117.
	a.p=a.p.move_toward(a.end,dt*speed)

func engine_destination(a):
	# Alternating attack vectors instead of always retreating to the right edge.
	var wide=a.p.x>720.
	var x=randf_range(317.,563.) if wide else randf_range(927.,1165.)
	var y=randf_range(488.,571.) if a.p.y<405 else randf_range(221.,331.)
	if randf()<.34: x=clampf(pos.x+(424 if pos.x<720 else -424),290.,1150.)
	a.end=Vector2(x,y)

func spectra_step(dt):
	var a=pilot
	engine_turn=maxf(0.,engine_turn-dt)
	if a.state in ["idle","recover"] and engine_turn<=0. and (pos.x-a.p.x)*engine_facing>105.:
		engine_turn=.24
		engine_facing=-engine_facing
	var ratio=boss_hp/ACE_HP[Stage.SPECTRA]
	var upcoming=3 if ratio<=.320001 else (2 if ratio<=.690001 else 1)
	if upcoming>phase:
		phase+=1
		hazards.clear()
		clear_hostile()
		pending_attack.clear()
		a.bag=["日冕","裂界"] if phase==3 else ["星轨","双极"]
		a.move=""
		engine_turn=0.
		a.next=""
		a.end=a.p
		set_action(a,"idle",.68)
		stagger=0
		timers.broken=0.
		shake=7
		deploy_seals()
		reinforcement_in=minf(reinforcement_in,2.6)
		show_gate("双重神经连接  /  浮游刃全展开" if phase==2 else "露世　「能听见吗？我来切断卫星的供能！」",1.65)
		return
	# Keep rush, beam and mine telegraphs in real time.
	var pace=boss_tempo() if a.state in ["idle","recover"] and not breach else 1.
	a.left=maxf(0,a.left-dt*pace)
	if a.state=="idle":
		drift_engine(a,dt)
		if a.left>0: return
		var move=select_salvo(a)
		a.last=a.move
		a.move=move
		a.origin=a.p
		a.axis=a.p.direction_to(pos)
		if a.axis==Vector2.ZERO: a.axis=Vector2.LEFT
		var c=TONES[6]
		var delay=.92
		match a.move:
			"贯星":
				var predicted=pos+style_drift*78.
				a.axis=a.p.direction_to(predicted)
				if a.axis==Vector2.ZERO: a.axis=Vector2.LEFT
				a.end=(predicted+a.axis*295).clamp(Vector2(177,181),Vector2(1253,621))
				delay=.89-.04*phase
			"扇扫":
				delay=.79
				var sign_dir=1 if pos.y>405 else -1
				for i in 7:
					var dir=a.axis.rotated((i-3)*.216*sign_dir)
					line_attack(a.p,a.p+dir*1750,delay+i*.118,14,MID,c,.15)
			"围猎":
				delay=.73
				var bearing=style_drift.angle() if style_drift.length()>.18 else a.axis.angle()
				for j in range(1,6):
					var at=(pos+Vector2.from_angle(bearing+j*TAU/6.)*209.).clamp(Vector2(70,114),Vector2(1370,696))
					line_attack(at,at,delay+.104*j,64,MID,TONES[3],.14,"seed")
			"食甚":
				# Dual pilots close a ring around a fixed target, one open sector.
				delay=1.12
				var escape=pos.direction_to(Vector2(720,405)).angle()
				for j in range(1,8):
					var d=Vector2.from_angle(escape+TAU*j/8.)
					line_attack(pos+d*493.,pos+d*76.,delay+.12*abs(j-4),24,HIGH,TONES[3+j%2],.25,"eclipse")
				line_attack(pos,pos,delay+.74,88.,MID,c,.18,"seed")
				hazards.back().binary=true
			"裂界":
				var safe=clampi(roundi((pos.y-134.)/112.),1,4)
				for j in 6:
					if j==safe: continue
					var start=Vector2(10,134+j*112)
					line_attack(start,start+Vector2.RIGHT*1420,delay+abs(j-safe)*.092,43,HIGH,c,.22)
				for side in [-1,1]:
					var x=clampf(pos.x+side*149,30,1410)
					line_attack(Vector2(x,57),Vector2(x,763),delay+.53,34,HIGH,TONES[4])
			"棱光炮":
				delay=1.12
				var ray=a.axis
				line_attack(a.p,a.p+ray*1780,delay,58,HIGH,c,.44)
				for side in [-1,1]:
					var beam=ray.rotated(side*.42)
					line_attack(a.p,a.p+beam*1800,delay+.31,18,MID,TONES[3],.29)
			"星轨":
				for j in 6:
					var start=Vector2(50+260*j,99)
					line_attack(start,start+Vector2(-191 if j%2 else 191,698),delay+.106*j,18,MID,c)
			"双极":
				for side in [-1,1]:
					var start=Vector2(720+700*side,405-261*side)
					for j in [-1,0,1]:
						var axis=start.direction_to(pos).rotated(.28*j)
						line_attack(start,start+axis*1660,delay+.22*abs(j)+side*.14,13,MID,TONES[4 if side==1 else 3])
			"天坠":
				delay=1.21
				var safe=clampi(roundi((pos.x-85.)/179.)+(1 if pos.x<720 else -1),0,7)
				for j in 8:
					if j==safe: continue
					var start=Vector2(86+179*j,47)
					line_attack(start,start+Vector2.DOWN*738,delay+.062*abs(j-safe),79,HIGH,c,.34)
				line_attack(Vector2(-30,644),a.p,delay+.89,0,0,TONES[0],.29,"aid")
			"日冕": delay=.62
		set_action(a,"wind",delay)
		audio.cue("lock")
	elif a.state=="wind" and a.left<=0:
		a.step=0
		a.tick=0.
		if a.move=="贯星":
			set_action(a,"rush",.38)
			audio.cue("rush")
		else:
			set_action(a,"volley",1.24 if a.move in ["日冕","天坠"] else .84)
			if a.move=="日冕": engine_destination(a)
	elif a.state=="rush":
		var past=a.p
		a.p=a.origin.lerp(a.end,smoothstep(0.,1.,1.-a.left/a.span))
		if not a.hit and Geometry2D.get_closest_point_to_segment(pos,past,a.p).distance_to(pos)<89:
			a.hit=true
			hurt(HIGH,true,134)
		a.tick-=dt
		if a.tick<=0:
			a.tick=.069
			for side in [-1,1]: pellet(a.p,a.axis.orthogonal()*side,258,LOW,1)
		if a.left<=0:
			shake=7
			fx("nova",a.p,TONES[6],211,.32)
			engine_destination(a)
			rest(a,.44)
	elif a.state=="volley":
		if a.move=="日冕": drift_engine(a,dt*.58)
		a.tick-=dt
		if a.tick<=0 and a.move in ["日冕","星轨","双极","围猎"]:
			a.tick=.196 if a.move=="日冕" else .38
			if a.move=="围猎": bouquet(a.p,a.p.direction_to(pos),5,.197,433,1)
			else:
				var count=14+phase*3
				for j in range(2,count):
					var ray=Vector2.from_angle(TAU*j/count+a.axis.angle()+.156*a.step)
					pellet(a.p+ray*100,ray,213+phase*27+30*sin(3.*j),LOW,(a.step+j)%2)
			a.step+=1
		if a.left<=0:
			engine_destination(a)
			rest(a,.67-.087*phase)
	elif a.state=="recover":
		drift_engine(a,dt)
		if not a.left: set_action(a,"idle",.48-.053*phase)

func encounter(dt,rushing,firing,pulsing,returning_fire):
	if arena!=Arena.ACE:
		super(dt,rushing,firing,pulsing,returning_fire)
		return
	tactics_step(dt)
	assist=maxf(0,assist-dt)
	for e in echoes: e.life-=dt
	echoes=echoes.filter(func(e):return e.life>0)
	breach=maxf(0.,breach-dt)
	if chapter==Stage.PAIR:
		check_fury(pilot,boss_hp,WING_HP if pilot.id==Stage.AZALEA else ACE_HP[chapter])
		if partner: check_fury(partner,partner.hp,WING_HP)
	var shifting=chapter==Stage.SPECTRA and phase<3 and not core_seals and vulnerable_hp()<=.001
	var before=boss
	if (not cd("broken") or shifting) and boss_hp>0:
		if chapter==Stage.SPECTRA: spectra_step(dt)
		else:
			pilot_step(pilot,dt)
			pilot.drift=pilot.drift.lerp((pilot.p-before)/maxf(.001,dt),1.-exp(-dt*10.))
		boss=pilot.p
	if gate_time>0: return
	engine_velocity=engine_velocity.lerp((boss-before)/maxf(dt,.001),1.-exp(-dt*12.))
	if partner and partner.hp>0:
		var prior=partner.p
		pilot_step(partner,dt)
		partner.drift=partner.drift.lerp((partner.p-prior)/maxf(.001,dt),1.-exp(-dt*10.))
		resonance-=dt*boss_tempo()
		if resonance<=0 and not cd("broken") and not partner.stun and pilot.state in ["recover","idle"] and partner.state!="rush":
			resonance=7.2 if pilot.fury or partner.fury else 9.
			hazards.clear()
			for a in [pilot,partner]:
				a.next=""
				cue_move(a,"合击")
			say("交叉合击",.94)
	call_escorts(dt)
	squad_step(dt)
	node_step(dt)
	hazard_step(dt)
	update_shots(dt)
	retire_units()
	finish_battle()


func drone_goal(m):
	var goal=super(m)
	if arena!=Arena.ACE or chapter!=Stage.SPECTRA: return goal
	# Keep the core readable. Aiming drones are anchored by squad_step until
	# their telegraphed attack is complete.
	var offset=goal-boss
	if offset.length_squared()<205.*205.:
		var side=1. if m.slot%2 else -1.
		var outward=(offset+Vector2(side*39.,0.)).normalized()
		goal=boss+outward*205.
		if goal.y<168. or goal.y>660.:
			goal.x=boss.x+side*207.
	return goal.clamp(Vector2(104,162),Vector2(1336,662))

# Slots stay reserved through the approach warning. Captured drones count against
# the cap until they leave, so waves cannot multiply when control changes hands.
func call_escorts(dt):
	reinforcement_in-=dt*(1. if arrivals else boss_tempo())
	if reinforcement_in>0 or cd("broken") or breach>0: return
	if arrivals:
		for order in arrivals:
			spawn_drone(order.p,order.goal,order.role,order.hull,order.slot,1.52+order.delay)
			fx("nova",order.p,TONES[chapter],68,.22)
		arrivals.clear()
		reinforcement_wave+=1
		reinforcement_in=randf_range(9.,11.)+(2.5 if chapter==Stage.ROZE else .0)-phase*.53
		return
	var cap={Stage.ROZE:3,Stage.CAMELLIA:4,Stage.PAIR:4,Stage.SPECTRA:4+phase}[chapter]
	var free=range(cap)
	for m in mobs:
		if not m.get("wing",false) and m.role!="pod": free.erase(m.slot)
	if free.is_empty():
		reinforcement_in=1.
		return
	var squad={
		Stage.ROZE:["fan","ram","spiral","sniper"],
		Stage.CAMELLIA:["spiral","sniper","relay","bloom","ram"],
		Stage.PAIR:["ram","fan","lance","spiral","bloom"],
		Stage.SPECTRA:["bloom","sniper","spiral","ram","relay","spiral","lance"]
	}[chapter]
	var amount=mini(free.size(),(phase+2 if chapter==Stage.SPECTRA else 2+int(chapter==Stage.CAMELLIA or pilot.fury)))
	free.shuffle()
	for j in amount:
		var slot=free[j]
		var side=1 if (slot+reinforcement_wave)%2 else -1
		var lane=176.+(slot*3%7)*76.
		if side<0 and (lane<256 or lane>533):
			lane=267.+slot*38.
		var goal=Vector2(720+side*(306+slot%3*67),lane)
		var role=squad[(j+reinforcement_wave*2)%squad.size()]
		if j==0 and reinforcement_wave>0:
			role="ram" if style_gun>.65 else "fan"
		arrivals.append({"p":Vector2(720+side*702,lane),"goal":goal,"role":role,"slot":slot,
			"hull":365+chapter*25+phase*32,"delay":j*.31})
	reinforcement_in=.94
	audio.cue("alert")

func fin_socket(slot,now):
	var theta=now*.57+slot*TAU/6.
	return Vector2((65.+221.*cos(theta)-(73. if phase>1 else 0.))*engine_facing,213.*sin(theta))

func deploy_seals():
	# Each phase has one finite barrier. Nodes travel from the hull to distinct
	# firing positions, and keep their own HP, marks, stun and burn effects.
	var sites=[
		[Vector2(697,221),Vector2(779,591)],
		[Vector2(403,337),Vector2(916,178),Vector2(776,595)],
		[Vector2(294,335),Vector2(727,186),Vector2(689,609),Vector2(1092,561)]
	][phase-1]
	for j in sites.size():
		spawn_drone(pilot.p,sites[j],"pod",2450.+phase*480.,j,1.72+.71*j)
		var node=mobs.back()
		node.merge({"module":true,"radius":47.,"launch":pilot.p,"age":0.,"flash":0.,"salvos":0})
		node.vector=Vector2.LEFT
		core_seals.append(node)
	burns=burns.filter(func(b): return b.target!=null)
	boss_mark={}
	breach=0.
	engine_velocity=Vector2.ZERO

func node_step(dt):
	for node in core_seals:
		if node.hp<=0: continue
		node.flash=maxf(0.,node.flash-dt)
		node.stun=maxf(0.,node.stun-dt)
		node.age+=dt
		var dest=node.goal+Vector2(86*sin(t*.98+node.slot*2.),39*cos(t*1.5+node.slot))
		var launch=smoothstep(0.,.63,node.age-node.slot*.045)
		if not node.warn:
			var arc=Vector2(0.,(-48. if node.slot%2 else 48.)*sin(PI*launch))
			node.p=node.launch.lerp(dest,launch)+arc
			node.vector=node.p.direction_to(pos)
			if node.vector==Vector2.ZERO: node.vector=Vector2.LEFT
		if node.stun or cd("silenced"):
			node.warn=false
			node.fire=maxf(node.fire,.87)
			continue
		node.fire-=dt*(1. if node.warn else boss_tempo())
		if node.fire<=.68: node.warn=true
		if node.fire>0: continue
		var axis=node.vector
		if (node.slot+node.salvos)%2:
			for side in [-1,1]:
				for i in 3:
					pellet(node.p,axis.rotated(side*(.175+.142*i)),343+phase*16,LOW,2,node)
		else:
			line_attack(node.p,node.p+axis*1680,.13,12,MID,TONES[6],.19)
		node.fire=4.45-phase*.29
		node.salvos+=1
		node.warn=false
		fx("impact",node.p,TONES[6],90,.24)

func retire_units():
	var sealed=not core_seals.is_empty()
	for m in mobs:
		if m.hp>0 or m.get("wing",false): continue
		if m.get("module",false):
			core_seals.erase(m)
			fx("nova",m.p,TONES[6],142,.32)
			audio.cue("boom")
			shake=maxf(5.,shake)
		else:
			wreck(m,Color("ff9950"),76,.32)
			gain_supply(3)
	mobs=mobs.filter(func(m): return m.hp>0 or m.get("wing",false))
	if sealed and not core_seals:
		# Cancel the current pattern to give a reliable punish window.
		hazards.clear()
		clear_hostile()
		breach=1.65
		rest(pilot,breach)
		fx("nova",boss,WHITE,317,.47)
		audio.cue("parry")
