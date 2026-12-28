class_name Buttons
extends RefCounted
## 操作の名前と、画面に出すボタンの名前。最後に触ったのがコントローラーなら、その機種の印字に合わせる。

const ACTIONS: Array[StringName] = [&"melee", &"magic1", &"magic2", &"throw1", &"throw2", &"hook", &"dash", &"jump", &"map", &"pause", &"gift"]
const KEYS := ["X", "Z", "C", "A", "S", "D", "Shift", "スペース", "M", "Esc", "V"]
const PADS := {
	"nintendo": ["X", "Y", "A", "L", "R", "ZL", "ZR", "B", "＋", "−", "十字キー上"],
	"sony": ["△", "□", "○", "L1", "R1", "L2", "R2", "×", "OPTIONS", "CREATE", "十字キー上"],
	"other": ["Y", "X", "B", "LB", "RB", "LT", "RT", "A", "START", "BACK", "十字キー上"],
}

static var using_pad := false


static func notice(event: InputEvent) -> void:
	if event is InputEventKey:
		using_pad = false
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		using_pad = true


static func label(action: StringName) -> String:
	var list: Array = PADS[_maker()] if using_pad else KEYS
	return list[ACTIONS.find(action)]


static func _maker() -> String:
	var pad := Input.get_joy_name(0).to_lower()
	for word: String in ["nintendo", "switch", "joy-con", "pro controller"]:
		if pad.contains(word):
			return "nintendo"
	for word: String in ["sony", "ps4", "ps5", "dualshock", "dualsense", "playstation"]:
		if pad.contains(word):
			return "sony"
	return "other"


## 画面を閉じる操作（Esc、コントローラーの右のボタン）
static func is_back(event: InputEvent) -> bool:
	return event.is_action_pressed(&"ui_cancel") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
