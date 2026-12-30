class_name SoftMesh
extends Mesh
## 形の数字だけを手元に持っておくもの。画面には出さず、Kit.bake で部品をまとめるときに読む。
## 画面に送った形を読み返すと、裏の仕事は1つごとに次のコマまで待たされる（迷宮1つで2万個以上ある）ので、それを避ける。

var data: Array


static func pack(arrays: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return tag(out, arrays) as ArrayMesh


static func tag(mesh: Mesh, arrays: Array) -> Mesh:
	var soft := SoftMesh.new()
	soft.data = arrays
	mesh.set_meta(&"soft", soft)
	return mesh


func _get_surface_count() -> int:
	return 1


func _surface_get_arrays(_index: int) -> Array:
	return data


func _surface_get_primitive_type(_index: int) -> int:
	return Mesh.PRIMITIVE_TRIANGLES


func _surface_get_array_len(_index: int) -> int:
	return data[Mesh.ARRAY_VERTEX].size()


func _surface_get_array_index_len(_index: int) -> int:
	return data[Mesh.ARRAY_INDEX].size()


func _surface_get_format(_index: int) -> int:
	return Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_INDEX


func _surface_get_blend_shape_arrays(_index: int) -> Array[Array]:
	return []


func _get_blend_shape_count() -> int:
	return 0


func _get_aabb() -> AABB:
	return AABB()
