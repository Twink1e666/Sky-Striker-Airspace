extends "res://azalea.gd"

# Each lesson uses a disposable loadout. Campaign progress never changes the player's deck.
const LESSONS=[
	["穿越航标","W A S D","移动到发光航标内，依次穿过三道航标。","白点是受击中心，机翼擦到子弹也能安全通过。",[7]],
	["赤刃出鞘","鼠标瞄准   /   左键","用鼠标指向训练靶，按住左键，让红色刀波命中三次。","零衣只用近战。每一次挥刀都会向准星发射一道刀波。",[9]],
	["拔刀重击","左左右","瞄准训练靶，左键两次后按右键，突进重斩命中。","也可以按住右键 0.55 秒后松开。两种重斩都能突进、回能。",[1]],
	["换装出击","Q   →   1","按 Q 展开轮盘，按 1 或点击飒天确认。","按 X 切换 A / B 模式。飒天 A 发射导弹，B 自动瞄准发射激光。",[4]],
	["离开弹道","W   /   S","红线锁定后上下移动，连续避开两轮来弹。","等射线锁定再动。被击中只会重置本节计数。",[8]],
	["穿弹闪避","空格","松开方向键。来弹进入金色区域时按空格穿过去。","冷却结束后闪避免费。提前闪避消耗能量，穿弹回复 25 EN 并延长增伤。",[5]],
	["迎击格挡","E","红弹接近时按住 E，挡住一发后松开。","前 0.5 秒全挡，持续按住会衰减。雫空衰减更慢。松开 0.3 秒恢复。",[3]],
	["两种魔法","1   +   4","用 1 发射虎鲨炮，再按 4 发动飒天的矢量冲击波。","手牌消耗 150 EN，机载消耗 450 EN 并独立冷却。3 秒内连放会连锁。",[0]],
	["检索与打断","1   →   选择   →   1","按 1 发动交闪，点选干扰波。主炮蓄力时再按 1 打断。","干扰波只能打断蓄力中的主炮，成功后敌机会暂时获得抗性。",[2]],
	["燎里追击","Q → 2 → 4 → 左键","按 Q 再按 2 换燎里，按 4 点燃刀刃，贴近后用左键斩中。","燎里强化斩会发射中距刀波，击中目标时爆炸。",[6]],
	["换装协同","G   →   选择飒天","本节已备好回收进度。按 G 洗回墓地魔法，点选飒天修复库存。","打出手牌、弹反和近战终结都会积累进度。墓地满 12 张也能启动。",[11]],
	["实战演练","Q 选装   /   1 – 3 出牌   /   左键","换装一次，打出一张手牌，击毁训练机。注意躲避弹幕。","试试飒天追踪与虎鲨炮。完成训练后，立即拦截入侵机群。",[10,12]]
]
const SAGES=["慈爱之贤者   西埃拉","武之贤者   阿卡丝","智之贤者   希默尔"]
const TRANSMISSIONS=[
	[0,"十三岁生日快乐，零衣。我们三个给你准备了一条新航线。"],
	[1,"还记得你第一次拔刀吗？现在，试着把刀光送到远处。"],
	[1,"把前两刀的力量留给第三刀。别急，等准星对上它。"],
	[0,"这里的 AI 看着你长大。今天，轮到你守护这片天空了。"],
	[2,"边界出现了陌生机群。先学会读懂它们的射线。"],
	[0,"没有退路时，迎着弹幕飞。我们会帮你标出时机。"],
	[2,"把盾留到最后一刻，借它的火力还击。"],
	[1,"右手握刀，左手调度三张魔法。机甲也有自己的技能。"],
	[2,"敌人的激光需要时间充能。切断它，就能抢回主动。"],
	[1,"燎里已经就位。让它们靠近一点，再点燃刀锋。"],
	[0,"储备不足就呼叫补给。我会把能修的都送回去。"],
	[2,"居住区的警报响了。完成最后一次演练，零衣，准备出击！"]
]
const GATES=[Vector2(526,333),Vector2(843,548),Vector2(601,462)]
const TRIAL_HP=3600.0
const NEXT_RECT=Rect2(394,668,652,90)
var finish_age=0.
var checkpoint=0
var lesson=-1
var successes=0
var elapsed=0.0
var volley_time=0.0
var locked_y=0.0
var in_flight=false
var practice_hit=false
var shot_answer=false
var progress_error=false

func progress_path():
	return "user://flight_training_v1.cfg"

func _ready():
	super()
	var file=ConfigFile.new()
	if file.load(progress_path())==OK:
		checkpoint=clampi(int(file.get_value("academy","next",0)),0,LESSONS.size())

func unlocked(n):
	var ids=[]
	for i in n: ids.append_array(LESSONS[i][4])
	return ids

func graduate():
	if screen!="fight": return
	if lesson>=checkpoint:
		checkpoint=lesson+1
		var file=ConfigFile.new()
		file.set_value("academy","next",checkpoint)
		progress_error=file.save(progress_path())!=OK
	finish_age=0.
	screen="reward"
	close_select()
	cutin_left=0
	hitstop=0
	shake=0
	audio.cue("parry")

func _process(delta):
	super(delta)
	if screen!="reward": return
	var dt=minf(delta,.05)
	finish_age+=dt
	if finish_age>1.6: return
	t+=dt
	for k in timers: timers[k]=maxf(0.,timers[k]-dt)
	for e in effects: e.life-=dt
	effects=effects.filter(func(e):return e.life>0)
	shots.clear()

func begin(use_preview=false):
	audio.reset_score()
	lesson=-1
	super(use_preview)

func train(index):
	begin()
	support=null
	fusion=null
	lesson=index
	successes=0
	elapsed=0
	volley_time=0.75
	locked_y=0
	in_flight=false
	shot_answer=false
	practice_hit=false
	mode=0
	plating=0
	boss=Vector2(1114,405)
	pos=Vector2(280,405)
	timers.clear()
	kit.deck.clear()
	kit.hand=[-1,-1,-1]
	if lesson in [4,5,6,7,8]:
		kit.equip(1)
		kit.unlock()
	match lesson:
		1: pos.y=525
		2: pos.x=779
		7: kit.hand[0]=9
		8:
			kit.hand[0]=0
			kit.deck=[3]
			kit.slots=[0.0,INF,INF]
		9: pos.x=909
		10:
			kit.equip(1)
			kit.equip(3)
			kit.unlock()
			kit.grave=[9,4,3]
			supply=100
		11:
			kit.hand=[9,7,4]
			kit.deck=unlocked(lesson)
			for id in kit.hand: kit.deck.erase(id)
			kit.deck.shuffle()
			boss_hp=TRIAL_HP
			old_health=TRIAL_HP
			next_attack=2.4

func _input(event):
	var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	var click=event is InputEventMouseButton and event.pressed and event.button_index==1
	var advance=key in [KEY_ENTER,KEY_KP_ENTER] or (click and NEXT_RECT.has_point(get_local_mouse_position()))
	if key==KEY_N:
		audio.music_off=not audio.music_off
		return
	if key in [KEY_M,KEY_V]:
		super(event)
		return
	if screen=="ready" and not preview:
		if advance and checkpoint<LESSONS.size():
			train(checkpoint)
			return
		if key==KEY_T:
			train(0)
			return
		if key==KEY_B and checkpoint<LESSONS.size():
			screen="collection"
			return
	if screen=="collection":
		if key in [KEY_B,KEY_ESCAPE,KEY_ENTER] or click: screen="ready"
		return
	if screen=="reward":
		if advance:
			if lesson+1==LESSONS.size(): launch()
			else: train(lesson+1)
		elif key==KEY_ESCAPE: prepare()
		elif key==KEY_B and lesson+1==LESSONS.size():
			prepare()
			screen="build"
		return
	if lesson>=0 and screen=="fight":
		if lesson==10 and successes and key==KEY_G: return
		if key in [KEY_TAB,KEY_ESCAPE] or menu!="" or cutin_left>0:
			super(event)
			return
		if key==KEY_BACKSPACE:
			train(lesson)
			return
		if lesson<11:
			if key==KEY_G and lesson!=10: return
			if key==KEY_SPACE and lesson!=5: return
			if key==KEY_E and lesson!=6: return
			if key==KEY_Q and lesson not in [3,9] and not (lesson==10 and successes==2): return
			if key in [KEY_X,KEY_CAPSLOCK] and lesson!=2: return
			if key in HAND_KEYS and lesson not in [7,8,9]: return
			if event is InputEventMouseButton and lesson not in [1,2,9,10]: return
	super(event)

func change_form(f,immediate=false):
	if lesson==10 and (successes!=2 or f!=4): return
	if lesson in [3,9] and f!=(1 if lesson==3 else 2):
		say("本节请选择"+Kit.FORMS[1 if lesson==3 else 2])
		return
	super(f,immediate)

func guard_pressed():
	return (lesson in [-1,6,11]) and super()

func direction():
	if lesson in [3,5,6,7,8,10]: return Vector2.ZERO
	var v=super()
	return Vector2(0,v.y) if lesson in [1,4] else v

func attack(heavy,charged):
	if lesson==10 and (not successes or heavy): return
	if lesson>=0 and lesson not in [1,2,9,10,11]: return
	super(heavy,charged)

func cut_contact():
	var charged=queued_cut.charged
	var before=summary.melee
	super()
	if summary.melee>before and ((lesson==2 and charged) or (lesson==9 and kit.form==2 and cd("blaze")>0)):
		practice_hit=true

func enemy_damage(base,emitter=null):
	return base if lesson>=0 else super(base,emitter)

func hurt(dmg,blockable=true,push=220,emitter=null,bearing=Vector2.ZERO):
	if lesson<0:
		super(dmg,blockable,push,emitter,bearing)
		return
	if cd("hurt")>0: return
	var was_dashing=cd("dash")>0 and cd("inv")>0
	super(minf(24,dmg),blockable,push,emitter,bearing)
	if lesson==4:
		successes=0
		shot_answer=true
		say("擦到红弹了，等红线亮起再上下移动。",1.3)
	elif lesson==5 and was_dashing: practice_hit=true
	elif lesson==6 and cd("block_glow")>0: practice_hit=true
	elif lesson==5: say("等红弹飞入金色区域再闪避",1.1)
	elif lesson==6: say("松开后重新格挡，等红弹碰到盾牌",1.1)
	hp=MAX_HP

func drill_round(dt):
	volley_time-=dt
	if in_flight:
		var passed=shots.is_empty() or shots[0].p.x<pos.x-65
		if not passed: return
		if lesson==4 and not shot_answer: successes+=1
		shots.clear()
		in_flight=false
		volley_time=0.8
		locked_y=0
		shot_answer=false
		if lesson==5 and not practice_hit:
			timers.dash=0
			pos=Vector2(280,405)
			energy=MAX_EN
		return
	if volley_time<=0 and locked_y==0:
		locked_y=pos.y
		volley_time=0.62
		audio.cue("alert")
	elif volley_time<=0:
		projectile("orb",Vector2(1040,locked_y),Vector2(-435,0),24)
		in_flight=true

# Share the combat loop up to player movement, weapon timing and resource ticks.
# Only enemy behaviour and completion conditions change during instruction.
func encounter(dt,rushing,firing,pulsing,returning_fire):
	if lesson<0:
		super(dt,rushing,firing,pulsing,returning_fire)
		return
	elapsed+=dt
	pos.y=clampf(pos.y,228,588)
	if lesson in [4,5,6]: drill_round(dt)
	if lesson==11:
		boss.y=408+sin(t*1.1)*97
		next_attack-=dt
		if next_attack<=0:
			fan(2,273,0.25)
			next_attack=2.55
	update_shots(dt)
	if lesson!=11:
		boss_hp=BOSS_HP
	match lesson:
		0:
			if pos.distance_to(GATES[successes])<49:
				fx("nova",GATES[successes],Color("53ffcc"),116,0.42)
				successes+=1
				if successes==3: graduate()
				else: audio.cue("switch")
		1:
			if summary.gun>0:
				successes+=1
				summary.gun=0
				if successes>=3: graduate()
		2,5,6,9:
			if practice_hit: graduate()
			elif lesson==9 and cd("blaze")==0 and kit.form==2:
				kit.mount_cd[2]=0
				energy=MAX_EN
		3:
			if kit.form==1 and cutin_left<=0 and cd("swap_fx")<0.12: graduate()
		4:
			if successes>=2: graduate()
		7:
			if summary.hands and summary.mounts and shots.is_empty(): graduate()
		8:
			if cd("immune")>0: graduate()
			elif menu=="" and kit.hand[0]==3:
				timers.windup=3
				beam_lanes=[pos.y]
				aim_y=pos.y
				warning="主炮蓄力中   /   1 打断"
			elif menu=="" and kit.hand[0]<0:
				kit.hand[0]=0
				kit.grave.clear()
				kit.deck=[3]
				kit.slots[0]=0
		10:
			if not successes:
				if summary.arms and summary.recover==3:
					successes=1
					kit.unlock()
					cursor_at=boss
				elif menu=="" and summary.recover>0: train(10)
			elif successes==1 and active_marks(boss_mark).has(3):
				successes=2
			elif successes==2:
				var marks=active_marks(boss_mark)
				if marks.has(3) and marks.has(4): graduate()
				elif not marks.has(3):
					close_select()
					boss_mark.clear()
					kit.equip(3)
					kit.unlock()
					shots.clear()
					successes=1
		11:
			if boss_hp<=0:
				if summary.swaps>0 and summary.hands>0: graduate()
				else:
					boss_hp=600
					say("还需"+("切换一次机甲" if summary.swaps==0 else "打出一张手牌"))
