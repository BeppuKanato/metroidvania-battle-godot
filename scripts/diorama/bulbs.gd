class_name Bulbs
extends MultiMeshInstance3D
## たくさんの電球を1つにまとめたもの。1個ずつ色と明るさを変えられる。

var spots := PackedVector3Array()


func _init(where: PackedVector3Array, size := 0.09) -> void:
	spots = where
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	var one := SphereMesh.new()
	one.radius = size
	one.height = size * 2.0
	one.radial_segments = 10
	one.rings = 6
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.vertex_color_use_as_albedo = true
	skin.disable_fog = true
	one.material = skin
	m.mesh = one
	m.instance_count = where.size()
	for i in where.size():
		m.set_instance_transform(i, Transform3D(Basis.IDENTITY, where[i]))
		m.set_instance_color(i, Color("8a7a6a"))
	multimesh = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## power 0=消えている 1=ふつう
func light(i: int, tint: Color, power: float) -> void:
	var c := Color("85705e").lerp(tint, clampf(power, 0.0, 1.0))
	multimesh.set_instance_color(i, Color(c.r * (1.0 + power), c.g * (1.0 + power), c.b * (1.0 + power)))
