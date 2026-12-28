extends RefCounted

# Logical actions stay stable for the combat and tutorial state machines.
const ACTIONS=[KEY_W,KEY_A,KEY_S,KEY_D,KEY_CTRL,KEY_SPACE,KEY_E,KEY_X,KEY_Q,KEY_G,
	KEY_1,KEY_2,KEY_3,KEY_4,KEY_0,KEY_5,KEY_B,-1,-2,KEY_TAB]
const TITLES=["向上","向左","向下","向右","精准移动","闪避 / 挣脱","格挡","切换模式","换装轮盘","回收",
	"手牌 1 / 飒天","手牌 2 / 燎里","手牌 3 / 雫空","机载 / 魁奈","解甲 / 露世","泽克 / 零露","联合轰击","轻击","重击 / 蓄力","暂停"]
const RESERVED=[KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE,KEY_CAPSLOCK,KEY_P,KEY_PERIOD,KEY_R,KEY_F1,KEY_M,KEY_N,KEY_V,KEY_KP_0,KEY_KP_5,KEY_ALT,KEY_META]
var codes=ACTIONS.duplicate()
var draft=[]
var waiting=-1
var feedback=""
var path="user://flight_controls.cfg"

func load_keys():
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK: return
	var saved=cfg.get_value("flight","keys",[])
	if not saved is Array or saved.size()!=ACTIONS.size(): return
	var seen=[]
	for i in saved.size():
		var key=saved[i]
		if not key is int or key==0 or key in RESERVED or key in seen or (key<0 and key!=ACTIONS[i]): return
		seen.append(key)
	codes=saved

func edit():
	draft=codes.duplicate()
	waiting=-1
	feedback=""

func commit():
	var cfg=ConfigFile.new()
	cfg.set_value("flight","keys",draft)
	if cfg.save(path)!=OK:
		feedback="保存失败，请检查存档目录"
		return false
	codes=draft.duplicate()
	return true

func title(key):
	if key==-1: return "左键"
	if key==-2: return "右键"
	if key==KEY_SPACE: return "空格"
	return OS.get_keycode_string(key)

func text(action):
	return title(codes[ACTIONS.find(action)])

func held(action):
	var key=codes[ACTIONS.find(action)]
	return Input.is_key_pressed(key) if key>0 else Input.is_mouse_button_pressed(-key)

func bind(key):
	if key in RESERVED or not key or title(key)=="":
		feedback="此键已用于系统或训练场，请换一个键"
		return
	var other=draft.find(key)
	if other>=0 and other!=waiting:
		feedback="已用于「"+TITLES[other]+"」，请换一个键"
		return
	draft[waiting]=key
	waiting=-1
	feedback=""

func translate(event,cursor):
	if event is InputEventMouseButton:
		if -event.button_index in [-1,-2] and -event.button_index not in codes: return null
		return event
	if not event is InputEventKey: return event
	var i=codes.find(event.keycode)
	if i<0: return null if event.keycode in ACTIONS else event
	var action=ACTIONS[i]
	if action<0:
		if event.echo: return null
		var mouse=InputEventMouseButton.new()
		mouse.button_index=-action
		mouse.pressed=event.pressed
		mouse.position=cursor
		return mouse
	if event.keycode==action: return event
	var copy=event.duplicate()
	copy.keycode=action
	return copy
