extends RefCounted
## Fewer draw calls: only the body of a Kit model casts a shadow, not its ink and neon.
## A mesh with 3 surfaces costs 6 draws with shadows; after lean() it costs 4 (small spinning bits: 3).

static func lean(root: Node, small := 0.0) -> Node:
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON: continue
		var mesh: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D else (n.mesh if n is MeshInstance3D else null)
		if mesh == null or not mesh is ArrayMesh or mesh.get_surface_count() < 1: continue
		var first := mesh.surface_get_material(0)
		if first == Kit.glow_material() or (small > 0.0 and mesh.get_aabb().size.length() < small):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		if mesh.get_surface_count() == 1 or first != Kit.body_material(): continue
		var only: ArrayMesh
		if mesh.has_meta("shade"): only = mesh.get_meta("shade")
		else:
			only = ArrayMesh.new()
			only.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
			only.surface_set_material(0, first)
			mesh.set_meta("shade", only)
		var s: GeometryInstance3D
		if n is MultiMeshInstance3D:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = only
			mm.instance_count = n.multimesh.instance_count
			for i in mm.instance_count: mm.set_instance_transform(i, n.multimesh.get_instance_transform(i))
			s = MultiMeshInstance3D.new()
			s.multimesh = mm
		else:
			s = MeshInstance3D.new()
			s.mesh = only
		s.name = "shade"
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(s)
	return root
