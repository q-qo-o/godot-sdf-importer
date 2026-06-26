extends RefCounted
class_name STLParser

## 二进制 STL 文件解析器
##
## 从二进制 STL 文件读取三角形网格数据，同时进行 SDF (右手 Z-up) → Godot (左手 Y-up) 坐标转换。
## 坐标映射: (x, y, z)_sdf → (x, z, -y)_godot
##
## 用法:
##   var mesh := STLParser.parse_stl("res://path/to/model.stl", 0.001)
##   if mesh:
##       mesh_instance.mesh = mesh

static func parse_stl(path: String, mesh_scale: float = 0.001, auto_fix_normals: bool = true) -> ArrayMesh:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("STLParser: 无法打开 STL 文件: " + path)
		return null

	var bytes := file.get_buffer(file.get_length())
	file.close()

	if bytes.size() < 84:
		push_error("STLParser: STL 文件太小 (<84 字节): " + path)
		return null

	var stream := StreamPeerBuffer.new()
	stream.set_data_array(bytes)
	stream.big_endian = false  # 二进制 STL 小端序

	stream.seek(80)  # 跳过 80 字节头部
	var num_triangles := stream.get_u32()

	var expected_size := 80 + 4 + num_triangles * 50
	if bytes.size() < expected_size:
		push_error("STLParser: STL 文件大小不匹配 (期望 %d 字节, 实际 %d): %s" % [expected_size, bytes.size(), path])
		return null

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()

	var flipped_count := 0

	for _i in range(num_triangles):
		# 法线 (SDF 坐标系)
		var nx := stream.get_float()
		var ny := stream.get_float()
		var nz := stream.get_float()
		# SDF(X,Y,Z) → Godot(X,Z,-Y)
		var stl_normal := Vector3(nx, nz, -ny).normalized()

		var tri_verts: Array[Vector3] = []
		for _j in range(3):
			var vx := stream.get_float()
			var vy := stream.get_float()
			var vz := stream.get_float()
			# SDF(X,Y,Z) → Godot(X,Z,-Y)，再应用 mesh_scale
			var vertex := Vector3(vx, vz, -vy) * mesh_scale
			tri_verts.append(vertex)
			vertices.append(vertex)

		stream.get_u16()  # 跳过属性字节

		# 从顶点重新计算法线（右手定则）
		var edge1 := tri_verts[1] - tri_verts[0]
		var edge2 := tri_verts[2] - tri_verts[0]
		var computed_normal := edge1.cross(edge2).normalized()

		# 检查法线方向是否一致
		var normal := stl_normal
		if auto_fix_normals and computed_normal.length_squared() > 1e-9:
			var dot := stl_normal.dot(computed_normal)
			if dot < 0.0:
				# STL 法线与计算法线方向相反，翻转法线
				normal = -stl_normal
				flipped_count += 1

		# 为 3 个顶点写入法线
		normals.append(normal)
		normals.append(normal)
		normals.append(normal)

	if auto_fix_normals and flipped_count > 0:
		push_warning("STLParser: %d/%d 个三角形法线方向被自动翻转: %s" % [flipped_count, num_triangles, path])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
