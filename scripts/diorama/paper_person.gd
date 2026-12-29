class_name PaperPerson
extends Node3D
## 立体の街を歩く紙人形。いつもカメラの方を向き、進む向きに合わせて正面・横・後ろの絵を使い分ける。

const TALL := 1.62

var way := Vector2(0, 1)      ## 向き。x=右、y=手前
var speed := 0.0

var _views := {}
var _sprite := Sprite3D.new()
var _step := 0.0


func setup(who: String) -> void:
	for view: String in ["front", "side", "back"]:
		_views[view] = load("res://art/paper/%s_%s.png" % [who, view])
	_sprite.pixel_size = TALL / 490.0
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.shaded = false # 絵の色をそのまま見せる。影は地面に落とす
	_sprite.modulate = Color(1.12, 1.09, 1.05)
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_sprite.offset = Vector2(0, 512 / 2.0 - 24)
	add_child(_sprite)
	look()


func look() -> void:
	var side := absf(way.x) > absf(way.y) * 0.8
	_sprite.texture = _views["side" if side else "back" if way.y < 0.0 else "front"]
	_sprite.flip_h = way.x < 0.0 and side


func _process(delta: float) -> void:
	_step += delta * (11.0 if speed > 0.1 else 2.4)
	if speed > 0.1: # 歩くと、左右に傾いて弾む
		_sprite.position.y = absf(sin(_step)) * 0.09
		_sprite.rotation.z = 0.0
		_sprite.scale = Vector3(1.0 + 0.03 * cos(_step * 2.0), 1.0 - 0.03 * cos(_step * 2.0), 1.0)
	else:
		_sprite.position.y = 0.0
		_sprite.scale = Vector3(1.0 - 0.008 * sin(_step), 1.0 + 0.012 * sin(_step), 1.0)
