extends RefCounted

# A positive physical keycode, or the negative of a mouse button number.
# Escape, F1 and F11 always remain available as menu / window controls.
const DEFAULT={
	"forward":KEY_W,"backward":KEY_S,"left":KEY_A,"right":KEY_D,
	"fire":-MOUSE_BUTTON_LEFT,"power":-MOUSE_BUTTON_RIGHT,"jump":KEY_SPACE,"dash":KEY_SHIFT,
	"reload":KEY_R,"interact":KEY_E,"switch":KEY_Q,"map":KEY_TAB,"focus":KEY_CTRL,"inspect":KEY_I
}
const NAMES={"forward":"Forward","backward":"Back","left":"Strafe left","right":"Strafe right",
	"fire":"Fire","power":"Specialist ability","jump":"Jump","dash":"Dash","reload":"Reload",
	"interact":"Interact","switch":"Switch weapon","map":"Map and loadout","focus":"Steady aim","inspect":"Inspect weapon"}
const LT=50
const RT=51
const PAD={"fire":RT,"power":JOY_BUTTON_RIGHT_SHOULDER,"jump":JOY_BUTTON_A,"dash":JOY_BUTTON_LEFT_SHOULDER,
	"reload":JOY_BUTTON_X,"interact":JOY_BUTTON_B,"switch":JOY_BUTTON_Y,
	"map":JOY_BUTTON_BACK,"focus":LT,"inspect":JOY_BUTTON_RIGHT_STICK}
const PAD_LABEL={JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",
	JOY_BUTTON_LEFT_SHOULDER:"LB",JOY_BUTTON_RIGHT_SHOULDER:"RB",
	JOY_BUTTON_LEFT_STICK:"LS",JOY_BUTTON_RIGHT_STICK:"RS",JOY_BUTTON_BACK:"VIEW",
	JOY_BUTTON_DPAD_UP:"D-PAD UP",JOY_BUTTON_DPAD_DOWN:"D-PAD DOWN",
	JOY_BUTTON_DPAD_LEFT:"D-PAD LEFT",JOY_BUTTON_DPAD_RIGHT:"D-PAD RIGHT", LT:"LT",RT:"RT"}
const MOUSE_LABEL={1:"LMB",2:"RMB",3:"MMB",4:"WHEEL UP",5:"WHEEL DOWN",6:"WHEEL LEFT",7:"WHEEL RIGHT",8:"MOUSE 4",9:"MOUSE 5"}
const WHEEL=[MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_RIGHT,MOUSE_BUTTON_WHEEL_LEFT]
const HOLD=["forward","backward","left","right","focus","inspect","fire"]

var profile
var joy:=-1
var triggers={LT:false,RT:false}
var listen_pad:=false

func _init(state):
	profile=state

func get_code(id:String,is_pad:bool=false) -> int:
	var key=("pad." if is_pad else "")+id
	return profile.keybinds.get(key,(PAD if is_pad else DEFAULT).get(id,0))

func get_text(id:String,is_pad:bool=false,compact:bool=false) -> String:
	var code=get_code(id,is_pad)
	var t=""
	if is_pad:t=PAD_LABEL.get(code,"–")
	elif code<0:t=MOUSE_LABEL.get(-code,"–")
	else:t=OS.get_keycode_string(code).to_upper().replace("CONTROL","CTRL")
	if compact:
		t=t.replace("MOUSE ","M").replace("WHEEL ","W ").replace("D-PAD ","D ").replace("KP ","KP")
		t={"KPMULTIPLY":"KP ×","KPDIVIDE":"KP /","KPSUBTRACT":"KP −","KPADD":"KP +","KPENTER":"KP ENT","KPDECIMAL":"KP .","PAGEDOWN":"PG DN","PAGEUP":"PG UP","BACKSPACE":"BKSP","PRINTSCREEN":"PRT SC","CAPSLOCK":"CAPS","NUMLOCK":"NUM","SCROLLLOCK":"SCR LK","BRACKETLEFT":"[","BRACKETRIGHT":"]","BACKSLASH":"\\","SEMICOLON":";"}.get(t,t)
	return t

func sanitize():
	for gamepad in [false,true]:
		var used=[]
		var schema=PAD if gamepad else DEFAULT
		# Older saves only had keyboard bindings. If a pair now conflicts,
		# fall back on this input device alone.
		for id in schema:
			var code=get_code(id,gamepad)
			if code in used or not valid(id,code,gamepad):
				reset(gamepad)
				break
			used.append(code)

func valid(id:String,code:int,is_pad:bool) -> bool:
	if is_pad:return id in PAD and code in PAD_LABEL
	if id not in DEFAULT or code==0 or code in [KEY_ESCAPE,KEY_F1,KEY_F11]:return false
	if code>0:return code!=KEY_UNKNOWN
	return -code in MOUSE_LABEL and not (-code in WHEEL and id in HOLD)

func bind(id:String,code:int,is_pad:bool=false) -> bool:
	if not valid(id,code,is_pad):return false
	var old=get_code(id,is_pad)
	var prefix="pad." if is_pad else ""
	var existing=find(code,is_pad)
	if existing!="" and existing!=id:
		if not valid(existing,old,is_pad):return false
		profile.keybinds[prefix+existing]=old
	profile.keybinds[prefix+id]=code
	profile.write()
	return true

func reset(is_pad:bool):
	for id in (PAD if is_pad else DEFAULT):
		profile.keybinds.erase(("pad." if is_pad else "")+id)

func find(code:int,is_pad:bool=false) -> String:
	for id in (PAD if is_pad else DEFAULT):
		if code==get_code(id,is_pad):return id
	return ""

func down(id:String) -> bool:
	var code=get_code(id)
	if code<0 and Input.is_mouse_button_pressed(-code):return true
	if code>0 and Input.is_physical_key_pressed(code):return true
	if joy<0 or id not in PAD:return false
	var button=get_code(id,true)
	if button in [LT,RT]:return triggers[button]
	return Input.is_joy_button_pressed(joy,button)

func clear_triggers():
	triggers[LT]=false
	triggers[RT]=false

func capture_trigger(e:InputEventJoypadMotion) -> int:
	var code=LT if e.axis==JOY_AXIS_TRIGGER_LEFT else RT
	if e.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:return -1
	if e.axis_value<0.24:
		triggers[code]=false
	elif e.axis_value>0.54 and not triggers[code]:
		triggers[code]=true
		return code
	return -1
