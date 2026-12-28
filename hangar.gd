extends RefCounted

# Only the three hand slots count as cards. A mounted weapon never enters this ledger.
const FORMS = ["零衣", "飒天", "燎里", "雫空", "魁奈"]
const CARDS = ["交闪", "连刀", "烈火再燃", "干扰波", "矢量冲击波", "黑寡妇抓锚", "剪除交刀", "大黄蜂无人机", "鹰式助推器", "虎鲨炮","大力神基地","多任务战刀机","零区","双纽闪门"]
const HAND_COST=150
const MOUNT_COST=450
const DESC = [
	"检索牌库并立即填槽。强化时可选两次，满槽时预留下一张。",
	"清除全部换装冷却，下一次换装后增伤。强化提高幅度与时长。",
	"近战增伤，首击破防。"+FORMS[2]+"强化斩发射爆炎刀波。",
	"截断主炮蓄力，震晕敌机。前方拦弹 0.8 秒，强化 1.25 秒。",
	"推回红弹，重创首领。强化可打断蓄力。",
	"追踪束缚，命中后再按原键突进。强化夺取浮游炮。",
	"回收一张魔法和一台机甲。强化可直接装填或解除换装冷却。",
	"抵消下一次伤害。强化成功抵挡时发动全屏反击。",
	"短暂无敌。强化期间反弹来袭伤害。",
	"直线炮弹策反杂兵或重创韧性。强化会使首领更易失衡。",
	"10 秒内终结斩回收机甲。结束选 3 张洗回，强化再修 1 台。",
	"12 秒内每用 1 张手牌返还 1 张，至多 3 张，复用后除外。",
	"15 秒加速补牌。结束时回收 1 台机甲。",
	"零露专属。每回收 1 台机甲和 1 张魔法，恢复 200 HP。可连续选择。"
]
const TINT = ["b9eeff","58ffbf","ff7750","54caff","ffbf54"]
const MOUNT = [-1, 4, 2, 3, 5]
const STOCK = [0,2,1,2,1]
const DELAY = [0,27,43,33,39]
const TRAIT = ["红色刀波 · 剑术", "分裂导弹 · 激光", "爆炎刀波 · 失衡追击", "水刃回旋 · 护体", "施法 +75 · 强控"]
const MELEE_DAMAGE = [0.80,0.50,1.45,0.70,0.85]
const GUN_DAMAGE = [0.80,1.35,1.0,0.70,0.85]
const DEFAULT = [2,2,1,1,2,2,2,1,1,2,1,1,2,0]
const REFILL=4.5
var mounts=MOUNT.duplicate()
var exiled=[]
var ephemeral=[false,false,false]
var flags=[]
var deck := []
var hand := [-1,-1,-1]
var grave := []
var reserve := []
var slots := [0.0,0.0,0.0]
var stock := STOCK.duplicate()
var used := [0,0,0,0,0]
var lock := [0.0,0.0,0.0,0.0,0.0]
var mount_cd := lock.duplicate()
var mode_b=false
var form := 0
var guest := false
var sealed=false
var swap_cd := 0.0
var sortie=false
const RECHARGE=[0.,13.,17.,15.,16.]
var swap_duration:=1.8

func _init(counts = DEFAULT):
	for i in counts.size():
		for j in counts[i]:
			deck.append(i)
	deck.shuffle()
	for i in 3:
		hand[i] = deck.pop_back()

func tick(dt,field=false):
	swap_cd = maxf(0,swap_cd-dt)
	for i in range(1,5):
		if not sealed: lock[i] = maxf(0,lock[i]-dt)
		if sortie and lock[i]<=0 and used[i]>0: recover(i)
		mount_cd[i] = maxf(0,mount_cd[i]-dt*(1.2 if grave.size()>=6 else 1.0))
	for i in 3:
		slots[i] = maxf(0,slots[i]-dt*(1.8 if field else 1.0))
		if hand[i] < 0 and slots[i] == 0 and not deck.is_empty():
			hand[i] = deck.pop_back()

func consume(i):
	if i == 3:
		mount_cd[form] = [0,14,14,20,13][form]
		return
	if ephemeral[i]: exiled.append(hand[i])
	else: grave.append(hand[i])
	ephemeral[i]=false
	hand[i] = -1
	slots[i] = REFILL
	if not reserve.is_empty():
		fill(reserve.pop_front(),i,flags.pop_front())

func fill(card, preferred=-1, temporary=false):
	var i = preferred if preferred >= 0 and hand[preferred] < 0 else hand.find(-1)
	if i == -1:
		reserve.append(card)
		flags.append(temporary)
	else:
		hand[i] = card
		ephemeral[i]=temporary
		slots[i] = 0.0

func seal():
	sealed=true
	for f in range(1,5): lock[f]=9999.

func unlock(link=false):
	if sealed and not link: return
	sealed=false
	lock.fill(0.0)
	if sortie:
		for f in range(1,5): recover(f)
	swap_cd = 0.0

func blocked(f):
	if sealed and f: return "需连刀"
	if f == form and not guest: return "已装备"
	if stock[f] == 0 and not sortie: return "需回收"
	if maxf(swap_cd,lock[f]) > 0: return "%.1f 秒" % maxf(swap_cd,lock[f])
	return ""

func start_swap_cooldown(seconds):
	swap_duration=seconds
	swap_cd=seconds

# A support loadout can use a familiar weapon slot without owning a hangar copy.
func equip_support(f):
	if not guest and form: equip(0)
	guest=true
	form=f
	mode_b=false

func equip(f):
	if form and not guest:
		used[form] += 1
		lock[form] = RECHARGE[form] if sortie else DELAY[form]
	if f:
		stock[f] -= 1
	guest=false
	form = f
	mode_b=f==2
	start_swap_cooldown((1.55 if grave.size()>=9 else 1.8) if sortie else (2.4 if grave.size()>=9 else 3.0))

func recover(f):
	if used[f] > 0:
		used[f] -= 1
		stock[f] += 1
		if sortie and not sealed: lock[f]=0

func valid(counts):
	if flags.size()!=reserve.size() or counts.size()!=CARDS.size(): return false
	var all_cards = deck + grave + hand + reserve + exiled
	for i in CARDS.size():
		if all_cards.count(i) != counts[i]: return false
	for f in range(1,5):
		if stock[f] + used[f] + int(not guest and form==f) != STOCK[f] or stock[f] < 0: return false
	return true


