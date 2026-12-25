class_name Lights
extends RefCounted
## 光を作る小道具。

static var _texture: GradientTexture2D


## reach: 届く距離（マス）
static func make(color: Color, reach: float, energy: float) -> PointLight2D:
	if _texture == null:
		var fade := Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1, 1, 1, 0))
		fade.add_point(0.45, Color(1, 1, 1, 0.38))
		_texture = GradientTexture2D.new()
		_texture.gradient = fade
		_texture.fill = GradientTexture2D.FILL_RADIAL
		_texture.fill_from = Vector2(0.5, 0.5)
		_texture.fill_to = Vector2(1.0, 0.5)
		_texture.width = 256
		_texture.height = 256
	var light := PointLight2D.new()
	light.texture = _texture
	light.texture_scale = reach * Maze.PIXELS / 128.0
	light.color = color
	light.energy = energy
	return light
