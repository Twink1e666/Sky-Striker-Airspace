extends "res://pearl_art.gd"

const Castle=preload("res://silver_stage.gd")
var castle=null

func begin(use_preview=false):
	castle=null
	super(use_preview)

func open_castle():
	unlock_secret(4)
	twins.close()
	start_castle()

func start_castle(practice=-1):
	begin_secret()
	audio.use_score(audio.CASTLE_SCORE)
	castle=Castle.new()
	castle.start(self,practice)

func lab_kind():
	return 15+castle.direct if castle else super()

func hidden_lab(kind):
	if kind>=15: start_castle(kind-15)
	else: super(kind)

func lab_secrets():
	option(100,1099,63,182,"隐藏关模拟",castle!=null or court!=null or sea!=null)

func _input(event):
	if castle and screen in ["win","lose"]:
		var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
		var click=event is InputEventMouseButton and event.button_index==1 and event.pressed
		if finale>0:
			if key or click: finale=0.
		elif key in [KEY_ENTER,KEY_KP_ENTER] or (click and RETRY.has_point(event.position)): start_castle()
		elif key in [KEY_ESCAPE,KEY_BACKSPACE] or (click and RETREAT.has_point(event.position)): prepare()
		return
	super(event)

func status_obstructed(region):
	if super(region): return true
	if not castle: return false
	for m in mobs:
		if m.hp>0. and region.has_point(m.p): return true
	return false

func encounter_help():
	if not castle: return super()
	if castle.final_round:
		return "银冠连断会重新瞄准。躲过第一斧后继续移动，避开两侧震波。" if castle.main.id==Castle.AXE else "镜庭四闪连续锁定四次。横穿剑路，最后一闪落地后横移避开十字斩。"
	if castle.road: return "钟摆的尖锤会沿弧线扫过。时针中心安全，穿绿线躲双闸，两侧的钥匙会错开。"
	return ["石翼牢狱从外向内合拢。穿过消失的剑印，留意中央落印。","巨斧落地时震开碎片。注意飞斧会折返。","连续突刺之间会重新瞄准。看清下一道剑路再闪。","银盘会折返。逆时夜宴可贴近中心，或跟着时针的旋向移动。","粉色重锤与绿色钥匙轮流出手。","离开亮起的钥匙阵。"][castle.main.id]

func clean_flight():
	return not lab if castle else super()

func easy_boss():
	return easy_mode if castle else super()

func incoming_multiplier(target=null):
	if castle and is_same(target,castle.sister): return super(null)
	return super(target)

func enemy_damage(base,emitter=null):
	if castle: return roundf(base*(.7 if easy_mode else 1.))
	return super(base,emitter)

func boss_targetable():
	if not castle: return super()
	return not castle.road and castle.main.state!="enter" and boss_hp>0

func vulnerable_hp():
	if castle and not boss_targetable(): return 0.
	return super()

func fighter_radius():
	if not castle: return super()
	if castle.road: return 0.
	return [79.,75.,62.,56.,52.,52.][castle.main.id]

func mode_multiplier(f,source):
	if castle: return 1.
	return super(f,source)

func break_duration():
	if not castle: return super()
	return 1.45 if castle.final_round and castle.hard else 2.15

func laser_charging():
	if not castle: return super()
	return not castle.road and castle.main.state=="tell"

func disrupt():
	if castle: castle.interrupt()
	else: super()

func hit_unit(m,amount,f=-1,limit=INF):
	if castle and is_same(m,castle.sister) and m.state=="enter": return
	super(m,amount,f,limit)
	if castle and m.has("furn"): m.flash=.07

func strike(dmg,poise,ignore=false,hit_y=null,fire_hit=false,source="spell",shooter=-1):
	if castle and not boss_targetable(): return
	super(dmg,poise,ignore,hit_y,fire_hit,source,shooter)

func encounter(dt,rushing,firing,pulsing,returning_fire):
	if not castle:
		super(dt,rushing,firing,pulsing,returning_fire)
		return
	tactics_step(dt)
	castle.tick(self,dt)
	update_shots(dt)
	castle.promote(self)
	if hp<=0 and boss_hp<=0: boss_hp=1.
	finish_battle()
