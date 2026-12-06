extends RefCounted
# Pose des modules de la bibliothèque cartoon (assets/art/fac_*.glb…) dans le décor, fusionnés par matériau :
# un bâtiment entier devient une poignée de maillages au lieu de centaines (même principe que World.merge_static).
# Chaque pièce garde son nom de rôle (Mur, Cadre, Volet, Toit, Verre, Interieur…) : les couleurs viennent de la palette
# du bâtiment, pas du modèle.

const Art := preload("res://scripts/art_style.gd")
const ArtKitRef := preload("res://scripts/art_kit.gd")

static var _mods := {}


static func module(name: String) -> Array:
	# Pièces d'un module : [{mesh, surf, xf, name, color, em, em_e}] (lues une fois, gardées).
	if _mods.has(name):
		return _mods[name]
	var out: Array = []
	var ps := load("res://assets/art/%s.glb" % name) as PackedScene
	if ps != null:
		var root := ps.instantiate() as Node3D
		for n in root.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var xf := Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != root:
				xf = (cur as Node3D).transform * xf
				cur = cur.get_parent()
			for i in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(i)
				var part := {"mesh": mi.mesh, "surf": i, "xf": xf, "name": src.resource_name if src != null else "", "color": Color(0.8, 0.8, 0.8), "em": Color.BLACK, "em_e": 0.0}
				if src is StandardMaterial3D:
					var sm := src as StandardMaterial3D
					part["color"] = sm.albedo_color
					if sm.emission_enabled:
						part["em"] = sm.emission
						part["em_e"] = sm.emission_energy_multiplier
				out.append(part)
		root.free()
	_mods[name] = out
	return out


static func material_for(part: Dictionary, roles: Dictionary) -> Material:
	var nm: String = part["name"]
	if nm.begins_with("Verre") or nm.begins_with("Vitre"):
		return Art.glass()
	if nm.begins_with("Interieur"):
		var mode: Variant = roles.get("Interieur", "allume")
		if str(mode) == "eteint":
			return Art.toon(Art.color("interieur_eteint"))
		var warm := Art.color("interieur_allume")
		var gm := Art.toon(warm, {"emission_color": warm, "emission_energy": 0.12})
		if not Art.glow_mats.has(gm):
			Art.glow_mats.append(gm)
		return gm
	var chosen: Variant = null
	for rk in roles:
		if str(rk) != "Interieur" and (nm == str(rk) or nm.begins_with(str(rk))):
			chosen = roles[rk]
			break
	if chosen == null:
		for rk2 in Art.ROLE_DEFAULTS:
			if nm == rk2 or nm.begins_with(rk2):
				chosen = Art.ROLE_DEFAULTS[rk2]
				break
	var c: Color = part["color"]
	if chosen != null:
		c = Art.color(str(chosen)) if chosen is String else (chosen as Color)
	if float(part["em_e"]) > 0.0:
		return Art.toon(c, {"emission_color": part["em"], "emission_energy": part["em_e"]})
	return Art.toon(c)


class Batch:
	extends RefCounted
	var groups := {}

	func add(name: String, xf: Transform3D, roles := {}) -> void:
		for part in ArtKitRef.module(name):
			var mat := ArtKitRef.material_for(part, roles)
			var key := mat.get_instance_id()
			if not groups.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[key] = {"mat": mat, "st": st}
			(groups[key]["st"] as SurfaceTool).append_from(part["mesh"], int(part["surf"]), xf * (part["xf"] as Transform3D))

	func commit(parent: Node3D) -> int:
		var n := 0
		for k in groups:
			var g: Dictionary = groups[k]
			var mesh := (g["st"] as SurfaceTool).commit()
			if mesh.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = g["mat"]
			if g["mat"] is StandardMaterial3D:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # le verre ne projette pas d'ombre
			mi.name = "ArtFacade"
			mi.set_meta("art_facade", true)
			parent.add_child(mi)
			n += 1
		groups.clear()
		return n
