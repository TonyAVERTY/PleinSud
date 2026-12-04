extends RefCounted
# L'appartement de République : un vrai intérieur (chambre, bureau, armoire, quatre tentes de culture, canapé).
# Il est bâti à l'écart de la place (au nord, hors de la zone de République) : on y entre par la porte de l'appartement,
# on en sort par sa porte. Dormir dans son lit y fait « déménager » : le réveil a lieu ici, plus au studio.

const CENTER := Vector3(400.0, 0.0, -60.0)
const HALF := Vector2(3.5, 2.75)         # demi-dimensions de la pièce (x, z)
const HEIGHT := 2.8

static func rect() -> Rect2:
	return Rect2(CENTER.x - HALF.x - 0.2, CENTER.z - HALF.y - 0.2, (HALF.x + 0.2) * 2.0, (HALF.y + 0.2) * 2.0)


static func arrival() -> Vector3:
	return CENTER + Vector3(0.0, 0.05, 1.8)           # devant la porte, côté pièce


static func wake_point() -> Vector3:
	return CENTER + Vector3(-0.9, 0.05, -0.6)          # à côté du lit


static func contains(p: Vector3) -> bool:
	return rect().has_point(Vector2(p.x, p.z))


static func build(w: Node3D) -> void:
	var c := CENTER
	var plaster := Color(0.86, 0.82, 0.74)
	var wood := Color(0.4, 0.27, 0.17)
	var h := HEIGHT
	# gros œuvre : sol, plafond, murs (la porte du sud est fermée : on sort par son point d'interaction)
	w.box(w, c + Vector3(0, -0.05, 0), Vector3(7.4, 0.1, 5.9), Color(0.5, 0.36, 0.24), true)
	for i in range(14):
		w.box(w, c + Vector3(-3.3 + i * 0.5, 0.003, 0), Vector3(0.012, 0.004, 5.4), Color(0.3, 0.2, 0.13), false)
	w.box(w, c + Vector3(0, h + 0.05, 0), Vector3(7.4, 0.1, 5.9), Color(0.9, 0.88, 0.84), true)
	w.box(w, c + Vector3(0, h * 0.5, -2.85), Vector3(7.4, h, 0.2), plaster, true)
	w.box(w, c + Vector3(-3.6, h * 0.5, 0), Vector3(0.2, h, 5.9), plaster, true)
	w.box(w, c + Vector3(3.6, h * 0.5, 0), Vector3(0.2, h, 5.9), plaster, true)
	for sx in [-2.15, 2.15]:
		w.box(w, c + Vector3(sx, h * 0.5, 2.85), Vector3(3.1, h, 0.2), plaster, true)
	w.box(w, c + Vector3(0, 2.45, 2.85), Vector3(1.2, 0.7, 0.2), plaster, true)
	w.box(w, c + Vector3(0, 1.05, 2.85), Vector3(1.2, 2.1, 0.2), wood, true)             # la porte, fermée
	w.box(w, c + Vector3(0.4, 1.05, 2.73), Vector3(0.05, 0.05, 0.06), Color(0.85, 0.7, 0.3), false)
	for sx in [-3.5, 3.5]:                                                                      # plinthes
		w.box(w, c + Vector3(sx * 0.994, 0.06, 0), Vector3(0.02, 0.12, 5.4), Color(0.95, 0.93, 0.9), false)
	# fenêtre (mur du nord) : cadre, ciel de jour, rideaux
	w.box(w, c + Vector3(0.2, 1.5, -2.73), Vector3(1.7, 1.3, 0.04), Color(0.92, 0.9, 0.86), false)
	w.box(w, c + Vector3(0.2, 1.5, -2.7), Vector3(1.5, 1.1, 0.03), Color(0.62, 0.78, 0.95), false, 0.9)
	w.box(w, c + Vector3(0.2, 1.5, -2.68), Vector3(0.04, 1.1, 0.03), Color(0.92, 0.9, 0.86), false)
	w.box(w, c + Vector3(0.2, 1.5, -2.68), Vector3(1.5, 0.04, 0.03), Color(0.92, 0.9, 0.86), false)
	for rx in [-0.78, 1.18]:
		w.box(w, c + Vector3(rx, 1.6, -2.6), Vector3(0.34, 1.7, 0.05), Color(0.55, 0.22, 0.22), false)
	# lumières : plafonnier et lampes
	w.omni(c + Vector3(0, 2.35, 0), Color(1.0, 0.92, 0.78), 1.15, 8.5)
	w.omni(c + Vector3(-2.9, 1.0, -2.3), Color(1.0, 0.8, 0.5), 0.6, 3.5)
	w.box(w, c + Vector3(0, 2.76, 0), Vector3(1.2, 0.04, 0.5), Color(1.0, 0.97, 0.88), false, 1.2)
	# lit : cadre, matelas, couverture, oreillers, chevet et lampe
	w.box(w, c + Vector3(-2.45, 0.23, -1.3), Vector3(2.1, 0.45, 1.5), wood, false)
	w.box(w, c + Vector3(-2.4, 0.55, -1.3), Vector3(2.0, 0.2, 1.4), Color(0.93, 0.92, 0.9), false)
	w.box(w, c + Vector3(-1.85, 0.67, -1.3), Vector3(1.2, 0.07, 1.46), Color(0.2, 0.42, 0.5), false)
	for pz in [-1.8, -0.8]:
		w.box(w, c + Vector3(-3.15, 0.7, pz), Vector3(0.5, 0.14, 0.6), Color(0.96, 0.95, 0.93), false)
	w.box(w, c + Vector3(-3.2, 0.5, -2.45), Vector3(0.5, 0.5, 0.4), wood, false)
	w.box(w, c + Vector3(-3.2, 0.82, -2.45), Vector3(0.14, 0.14, 0.14), Color(1.0, 0.85, 0.55), false, 1.0)
	w.solid_box(c + Vector3(-2.45, 0.3, -1.3), Vector3(2.1, 0.6, 1.5))
	w.solid_box(c + Vector3(-3.2, 0.5, -2.45), Vector3(0.5, 1.0, 0.4))
	w.spots["appart_bed"] = {"point": c + Vector3(-2.4, 0.7, -1.3), "dot": 0.9}
	# armoire (on y range ses affaires, comme au studio)
	w.box(w, c + Vector3(-3.2, 1.0, 1.2), Vector3(0.6, 2.0, 1.6), Color(0.45, 0.31, 0.2), false)
	w.box(w, c + Vector3(-2.89, 1.0, 1.2), Vector3(0.02, 1.9, 0.02), Color(0.2, 0.13, 0.08), false)
	for hz in [1.0, 1.4]:
		w.box(w, c + Vector3(-2.88, 1.0, hz), Vector3(0.03, 0.2, 0.03), Color(0.85, 0.7, 0.3), false)
	w.solid_box(c + Vector3(-3.2, 1.0, 1.2), Vector3(0.6, 2.0, 1.6))
	w.spots["armoire2"] = {"point": c + Vector3(-2.7, 1.2, 1.2), "dot": 0.85}
	# bureau, chaise, ordinateur
	w.box(w, c + Vector3(2.4, 0.75, -2.2), Vector3(1.5, 0.06, 0.75), Color(0.55, 0.4, 0.27), false)
	for lx in [1.75, 3.05]:
		for lz in [-2.5, -1.9]:
			w.box(w, c + Vector3(lx, 0.36, lz), Vector3(0.06, 0.72, 0.06), Color(0.2, 0.2, 0.22), false)
	w.box(w, c + Vector3(1.4, 0.45, -1.3), Vector3(0.45, 0.06, 0.45), Color(0.25, 0.25, 0.28), false)
	w.box(w, c + Vector3(1.4, 0.2, -1.3), Vector3(0.06, 0.4, 0.06), Color(0.2, 0.2, 0.22), false)
	w.box(w, c + Vector3(1.4, 0.82, -1.1), Vector3(0.45, 0.7, 0.06), Color(0.25, 0.25, 0.28), false)
	w.box(w, c + Vector3(2.25, 0.79, -2.2), Vector3(0.38, 0.02, 0.26), Color(0.15, 0.15, 0.17), false)
	w.box(w, c + Vector3(2.25, 0.93, -2.33), Vector3(0.38, 0.25, 0.015), Color(0.3, 0.5, 0.7), false, 0.8)
	w.solid_box(c + Vector3(2.4, 0.4, -2.2), Vector3(1.5, 0.8, 0.75))
	w.spots["laptop2"] = {"point": c + Vector3(2.25, 0.9, -2.2), "dot": 0.93}
	# les quatre tentes de culture, côté est, ouvertes vers la pièce
	var tents := Node3D.new()
	tents.name = "TentesAppart"
	w.add_child(tents)
	var slots: Array = []
	for tx in [2.9, 1.65]:
		for tz in [0.5, 1.75]:
			slots.append(Vector3(tx, 0.0, tz))
	for sp in slots:
		var tn := Node3D.new()
		tn.position = c + sp
		tn.rotation.y = -PI / 2.0
		tents.add_child(tn)
		if w.model(tn, "res://assets/props/tente.glb") == null:
			w.box(tn, Vector3(0, 0.9, 0), Vector3(1.0, 1.8, 1.0), Color(0.2, 0.2, 0.22), false)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 1.5, 0)
		lamp.light_color = Color(1.0, 0.45, 0.85)
		lamp.light_energy = 0.25
		lamp.omni_range = 1.1
		tn.add_child(lamp)
		w.solid_box(c + sp + Vector3(0, 0.9, 0), Vector3(1.05, 1.8, 1.05))
	w.spots["appart_plants"] = {"point": c + Vector3(2.2, 1.1, 1.1), "dot": 0.7}
	# salon : tapis, canapé, table basse, étagère de livres, tableaux, plante
	w.box(w, c + Vector3(-0.3, 0.008, 0.4), Vector3(3.0, 0.016, 2.2), Color(0.45, 0.17, 0.17), false)
	w.box(w, c + Vector3(-1.45, 0.28, 2.1), Vector3(2.0, 0.55, 0.9), Color(0.3, 0.38, 0.45), false)
	w.box(w, c + Vector3(-1.45, 0.62, 2.45), Vector3(2.0, 0.55, 0.2), Color(0.27, 0.34, 0.41), false)
	w.solid_box(c + Vector3(-1.45, 0.3, 2.1), Vector3(2.0, 0.6, 0.9))
	w.box(w, c + Vector3(-0.3, 0.2, 0.5), Vector3(1.1, 0.4, 0.6), Color(0.5, 0.36, 0.24), false)
	w.solid_box(c + Vector3(-0.3, 0.2, 0.5), Vector3(1.1, 0.4, 0.6))
	w.box(w, c + Vector3(-1.5, 1.1, -2.6), Vector3(1.6, 2.0, 0.3), Color(0.4, 0.27, 0.17), false)
	for i in range(6):
		for k in range(3):
			w.box(w, c + Vector3(-2.15 + i * 0.25, 0.55 + k * 0.6, -2.42), Vector3(0.18, 0.4, 0.14), [Color(0.7, 0.2, 0.18), Color(0.2, 0.4, 0.6), Color(0.85, 0.7, 0.25), Color(0.25, 0.5, 0.3)][(i + k) % 4], false)
	w.solid_box(c + Vector3(-1.5, 1.0, -2.6), Vector3(1.6, 2.0, 0.3))
	for fx in [[Vector3(-3.47, 1.6, 0.0), Vector3(0.04, 0.8, 0.6), Color(0.3, 0.5, 0.65)], [Vector3(3.47, 1.7, -1.0), Vector3(0.04, 0.6, 0.9), Color(0.7, 0.45, 0.25)]]:
		w.box(w, c + fx[0], fx[1] + Vector3(0.0, 0.08, 0.08), Color(0.2, 0.15, 0.1), false)
		w.box(w, c + fx[0] + Vector3(0.01 if fx[0].x < 0.0 else -0.01, 0.0, 0.0), fx[1], fx[2], false)
	w.cyl(w, c + Vector3(0.9, 0.25, 2.3), 0.22, 0.5, Color(0.5, 0.3, 0.2))
	w.ball(w, c + Vector3(0.9, 0.75, 2.3), 0.38, Color(0.2, 0.5, 0.25))
	# sortie
	w.spots["appart_exit"] = {"point": c + Vector3(0, 1.2, 2.72), "dot": 0.8}
	w.add_rain_shelter(rect(), 3.2)
