class_name MythboundsToonMaterialProfile
extends RefCounted

## Wspolny, lekki profil cel-shadingu dla voxelowego swiata.
## Uzywa wbudowanego modelu StandardMaterial3D, dlatego dziala w rendererze
## Compatibility bez filtra pelnoekranowego i bez dodatkowego draw calla.


static func apply(material: StandardMaterial3D, use_vertex_colors: bool = false) -> StandardMaterial3D:
	if material == null:
		return material
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.roughness = 0.88
	material.metallic = 0.0
	material.vertex_color_use_as_albedo = use_vertex_colors
	return material
