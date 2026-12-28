extends "res://malice.gd"

const Tide=preload("res://pearl_tide.gd")
const SECRET_TITLES=["码丽丝 · 镜中奇境","壹世坏-珍珠世界","恶魔城堡的陷阱"]
var sea=null
var lab_selection=false

func begin(use_preview=false):
	sea=null
	lab_selection=false
	super(use_preview)

func open_pearl():
	unlock_secret(2)
	twins.close()
	start_pearl()

func begin_secret():
	run_kind=""
	partner={}
	gate_time=0.
	hazards.clear()
	echoes.clear()
	epilogue=0.
	enraged=false
	begin()
	kit.sortie=true
	arena=Arena.ACE
	mode=0
	plating=0
	chapter=Stage.CAMELLIA
	timers.note=0.

func start_pearl(practice=-1):
	begin_secret()
	audio.use_score(audio.PEARL_SCORE)
	sea=Tide.new()
	sea.start(self,practice)

func _input(event):
	if sea:
		var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
		var click=event is InputEventMouseButton and event.button_index==1 and event.pressed
		if screen in ["win","lose"]:
			if finale>0:
				if key or click: finale=0.
				return
			if key in [KEY_ENTER,KEY_KP_ENTER] or (click and RETRY.has_point(event.position)):
				start_pearl()
			elif key in [KEY_ESCAPE,KEY_BACKSPACE] or (click and RETREAT.has_point(event.position)): prepare()
			return
	super(event)

func encounter_help():
	if not sea: return super()
	if phase==3: return "两道声波推离时无敌，沿绿色缺口穿过潮环。退潮时敌弹散去，趁机近身反击。"
	if phase==1: return "半血后进入急潮。准星收拢时变向，离开亮起的剑阵和泡沫。"
	if sea.main.id in [Tide.REINO,Tide.KALEIDO]: return "远程伤害降低 30%。避开鞭痕，从缺口穿过潮环。准星收拢时变向躲追击。"
	return "近战伤害降低 30%。准星收拢时变向，留意剑雨之后的追击与折返弹。"

func clean_flight():
	return not lab if sea else super()

func easy_boss():
	return easy_mode if sea else super()

func fighter_radius():
	return ([53.,68.,79.][phase-1] if sea else super())

func vulnerable_hp():
	if sea:
		if phase==2 and sea.direct<0: return maxf(0.,boss_hp-sea.maximum*.055)
	return super()

func resistance_factor(source):
	return sea.multiplier(source) if sea else super(source)

func mode_multiplier(f,source):
	return 1. if sea else super(f,source)

func break_duration():
	if not sea: return super()
	return [2.55,2.3,2.05][phase-1]

func laser_charging():
	if not sea: return super()
	return sea.pursuit>0. or sea.main.state=="tell" or sea.waves.any(func(w): return not w.minor and w.wait>0.)

func disrupt():
	if sea: sea.interrupt()
	else: super()

func encounter(dt,rushing,firing,pulsing,returning_fire):
	if not sea:
		super(dt,rushing,firing,pulsing,returning_fire)
		return
	tactics_step(dt)
	sea.tick(self,dt)
	update_shots(dt)
	sea.promote(self)
	finish_battle()

func lab_kind():
	if court: return 4+phase
	if sea: return 7+sea.main.id
	return super()

func start_lab(kind=0):
	if kind>=5 and (kind>22 or not (secrets & (1 if kind<7 else 2 if kind<15 else 4))): return
	super(kind)

func hidden_lab(kind):
	if kind<7:
		start_malice()
		court.arrival=0.
		if kind==6:
			court.shift(self,true)
			court.switch_left=0.
	else: start_pearl(kind-7)

func lab_button(id):
	if id==100:
		lab_selection=not lab_selection
		return true
	if id>=105 and id<=122:
		start_lab(id-100)
		return true
	return false

const CASTLE_DRILLS=["机关回廊","恶魔像","拉比林斯 · 巨斧","拉比林斯 · 双剑","执事阿里亚斯","双女仆","决战 · 巨斧","决战 · 双剑"]

func lab_secrets():
	option(100,1099,63,182,"隐藏关模拟",court!=null or sea!=null)

func lab_secret_panel():
	if not lab_selection: return false
	option(100,1099,63,182,"返回机体调试",true)
	for j in 3:
		var y=[123,259,449][j]
		var c=[VIOLET,ICE,Color("efd1ff")][j]
		var access=secrets & (1<<j)
		label(154,y+29,SECRET_TITLES[j],23,c)
		ln(154,y+49,1282,y+49,Color(c,.45))
		if not access:
			label(155,y+94,secret_hint(j),20,DIM)
			continue
		var titles=["红棋与白棋","红心皇后"] if not j else (Tide.NAMES if j==1 else CASTLE_DRILLS)
		for k in titles.size():
			var kind=[5,7,15][j]+k
			option(100+kind,154+(k%4)*285,y+62+floori(k/4.)*53,272,titles[k],lab_kind()==kind)
	label(154,648,"选择后可调整机体。按 R 重置当前对手，训练不影响通关进度。",17,ICE)
	option(44,964,690,317,"F1    /    开始或继续训练",true)
	return true

func secret_hint(j):
	return "在直播双子秘密口令处输入【%s】解锁"%[["MALICE","Tearlaments","Labrynth"][j]]
