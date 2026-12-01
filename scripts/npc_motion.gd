class_name NpcMotion
extends Node
# Mouvement et animations d'un PNJ : locomotion fondue (attente, marche, trot, course) à vitesse d'animation
# alignée sur la vitesse réelle, orientation visuelle progressive (tête, épaules puis corps), regards, gestes
# des bras superposés à la locomotion (AnimationTree) et petits gestes de la tête (acquiescer, secouer).
#
# Le nœud personne (`actor`) garde son orientation « logique » (utilisée par le combat, le déplacement…) ;
# seul le modèle tourne de façon lissée.

const LIB_PATH := "res://assets/characters/anims.glb"
const LIB_NAME := "g"
const LOOPS := ["ual_idle", "ual_crouch_idle", "ual_crouch_walk", "ual_talk", "ual_walk", "ual_walk_formal", "ual_jog", "ual_sprint", "ual_sit_idle", "ual_sit_talk", "g_cross_arms"]
# vitesse au sol (m/s) de chaque cycle d'origine : sert à caler la vitesse de lecture sur la vitesse réelle
const REF_SPEED := {"walk": 0.91, "walkf": 0.98, "jog": 2.7, "sprint": 3.5}
const ARM_BONES := ["clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r",
	"index_01_l", "index_02_l", "index_03_l", "middle_01_l", "middle_02_l", "middle_03_l", "ring_01_l", "ring_02_l", "ring_03_l",
	"pinky_01_l", "pinky_02_l", "pinky_03_l", "thumb_01_l", "thumb_02_l", "thumb_03_l",
	"index_01_r", "index_02_r", "index_03_r", "middle_01_r", "middle_02_r", "middle_03_r", "ring_01_r", "ring_02_r", "ring_03_r",
	"pinky_01_r", "pinky_02_r", "pinky_03_r", "thumb_01_r", "thumb_02_r", "thumb_03_r"]
const TRACK_BASE := "Human_rig/Skeleton3D:"

signal gesture_finished(name: String)
signal gesture_event(name: String, tag: String)

static var _lib: AnimationLibrary

var actor: Node3D
var model: Node3D
var ap: AnimationPlayer
var key := ""
var formal := false          # démarche « tenue » (police, Malo, Loïc) au lieu de la démarche décontractée
var light := false           # passant : animations simples (sans AnimationTree) pour économiser le processeur

var tree: AnimationTree
var look: NpcLook
var skeleton: Skeleton3D
var _gesture_node: AnimationNodeAnimation
var _full_node: AnimationNodeAnimation
var _playback: AnimationNodeStateMachinePlayback
var _state := ""
var _last_pos := Vector3.ZERO
var speed := 0.0             # vitesse visuelle lissée (m/s)
var vyaw := 0.0              # orientation visuelle (monde)
var interest: Node3D         # ce que le personnage regarde / à qui il fait face (le joueur en conversation)
var face_interest := false   # vrai : le corps pivote vers `interest` ; faux : seule la tête le suit
var listening := false       # profil « écoute » : acquiesce de temps en temps, regard soutenu
var talking := false
var _gesture := ""
var _gesture_active := false
var _head_yaw := 0.0
var _head_pitch := 0.0
var _glance_t := 0.0
var _glance_yaw := 0.0
var _next_glance := 0.0
var _nod_t := -1.0
var _nod_kind := ""
var _next_nod := 0.0
var _idle_gesture_t := 0.0
var _t := 0.0
var is_processing_enabled_tick := true
var force_state := ""        # test/diagnostic : impose un état de locomotion


static func library() -> AnimationLibrary:
	if _lib != null:
		return _lib
	var ps := load(LIB_PATH) as PackedScene
	if ps == null:
		return null
	var inst := ps.instantiate()
	var src := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_lib = AnimationLibrary.new()
	if src != null:
		for an in src.get_animation_list():
			var a: Animation = src.get_animation(an).duplicate()
			a.loop_mode = Animation.LOOP_LINEAR if LOOPS.has(an) else Animation.LOOP_NONE
			_lib.add_animation(an, a)
	inst.free()
	return _lib


func setup(p_actor: Node3D, p_model: Node3D, p_ap: AnimationPlayer, p_key: String, p_light: bool, p_formal: bool) -> void:
	actor = p_actor
	model = p_model
	ap = p_ap
	key = p_key
	light = p_light
	formal = p_formal
	_last_pos = actor.global_position
	vyaw = actor.global_rotation.y
	_next_glance = randf_range(2.0, 7.0)
	_next_nod = randf_range(3.0, 6.0)
	_idle_gesture_t = randf_range(8.0, 24.0)
	var lib := library()
	if lib != null and not ap.has_animation_library(LIB_NAME):
		ap.add_animation_library(LIB_NAME, lib)
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if not light and skeleton != null and lib != null:
		look = NpcLook.new()
		look.name = "NpcLook"
		skeleton.add_child(look)
		_build_tree()
	elif lib != null:
		ap.play(LIB_NAME + "/ual_idle")
		ap.seek(randf() * 2.0, true)


func _anim(n: String) -> String:
	return LIB_NAME + "/" + n


func _build_tree() -> void:
	var root := AnimationNodeBlendTree.new()
	var sm := AnimationNodeStateMachine.new()
	var states := {"idle": "ual_idle", "talk": "ual_talk", "walk": "ual_walk_formal" if formal else "ual_walk", "jog": "ual_jog", "sprint": "ual_sprint",
		"sit": "ual_sit_idle", "sittalk": "ual_sit_talk"}      # assis : terrasse, banc, abribus (imposé par force_state)
	for s in states:
		var an := AnimationNodeAnimation.new()
		an.animation = _anim(states[s])
		sm.add_node(s, an)
	for a in states:
		for b in states:
			if a == b:
				continue
			var tr := AnimationNodeStateMachineTransition.new()
			tr.xfade_time = 0.28
			tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			sm.add_transition(a, b, tr)
	sm.set_graph_offset(Vector2.ZERO)
	root.add_node("loco", sm, Vector2(0, 0))
	var ts := AnimationNodeTimeScale.new()
	root.add_node("ts", ts, Vector2(200, 0))
	root.connect_node("ts", 0, "loco")
	# gestes des bras : superposés à la locomotion (seuls les os des bras sont filtrés)
	var arms := AnimationNodeOneShot.new()
	arms.fadein_time = 0.25
	arms.fadeout_time = 0.3
	arms.filter_enabled = true
	for b in ARM_BONES:
		arms.set_filter_path(NodePath(TRACK_BASE + b), true)
	_gesture_node = AnimationNodeAnimation.new()
	_gesture_node.animation = _anim("g_wave")
	root.add_node("garm", _gesture_node, Vector2(200, 160))
	root.add_node("arms", arms, Vector2(400, 0))
	root.connect_node("arms", 0, "ts")
	root.connect_node("arms", 1, "garm")
	# réactions du corps entier (coup reçu, ramassage…)
	var full := AnimationNodeOneShot.new()
	full.fadein_time = 0.12
	full.fadeout_time = 0.25
	_full_node = AnimationNodeAnimation.new()
	_full_node.animation = _anim("ual_hit")
	root.add_node("gfull", _full_node, Vector2(400, 160))
	root.add_node("full", full, Vector2(600, 0))
	root.connect_node("full", 0, "arms")
	root.connect_node("full", 1, "gfull")
	root.connect_node("output", 0, "full")
	tree = AnimationTree.new()
	tree.name = "NpcTree"
	model.add_child(tree)
	tree.tree_root = root
	tree.anim_player = tree.get_path_to(ap)
	tree.active = true
	_playback = tree.get("parameters/loco/playback")
	_playback.start("idle")
	_state = "idle"


# ---------------------------------------------------------------- gestes

func play_gesture(name: String, fade_in := -1.0) -> bool:
	# Joue un geste des bras (ex. g_hand_out). Retourne faux si l'animation n'existe pas ou si un geste est déjà en cours.
	if tree == null or not ap.has_animation(_anim(name)) or _gesture_active:
		return false
	_gesture_node.animation = _anim(name)
	tree.set("parameters/arms/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_gesture = name
	_gesture_active = true
	return true


func play_full(name: String) -> bool:
	if tree == null or not ap.has_animation(_anim(name)):
		return false
	_full_node.animation = _anim(name)
	tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	return true


func abort_gesture() -> void:
	if tree != null and _gesture_active:
		tree.set("parameters/arms/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func gesture_length(name: String) -> float:
	var a := ap.get_animation(_anim(name)) if ap.has_animation(_anim(name)) else null
	return a.length if a != null else 0.0


func is_gesturing() -> bool:
	return _gesture_active


func nod() -> void:
	_nod_kind = "nod"
	_nod_t = 0.0


func shake_head() -> void:
	_nod_kind = "shake"
	_nod_t = 0.0


func look_away(seconds := 1.6) -> void:
	# détourne brièvement le regard (côté aléatoire)
	_glance_t = seconds
	_glance_yaw = deg_to_rad(randf_range(35.0, 60.0)) * (1.0 if randf() < 0.5 else -1.0)


# ---------------------------------------------------------------- accessoires tenus en main

var _props := {}      # nom -> Node3D (enfant d'une BoneAttachment3D)


func prop(name: String) -> Node3D:
	# Crée (une fois) un accessoire collé à la main du personnage : « notebook », « phone », « bag ».
	if _props.has(name):
		return _props[name]
	if skeleton == null:
		return null
	var bone := "hand_l" if name == "notebook" else "hand_r"
	var att := BoneAttachment3D.new()
	att.name = "Prop_" + name
	att.bone_name = bone
	skeleton.add_child(att)
	var holder := Node3D.new()
	att.add_child(holder)
	var glb := {"notebook": "res://assets/props/carnet.glb", "phone": "res://assets/props/telephone.glb", "bag": "res://assets/props/sachet.glb"}
	if glb.has(name) and ResourceLoader.exists(glb[name]):
		# accessoire modélisé ; mêmes positions dans la main que les anciennes boîtes
		var m := (load(glb[name]) as PackedScene).instantiate() as Node3D
		match name:
			"notebook":
				holder.position = Vector3(0.0, 0.1, 0.03)
				holder.rotation_degrees = Vector3(0, 0, 20)
				m.rotation_degrees = Vector3(0, 90, 0)
				m.scale = Vector3.ONE * 1.3
			"phone":
				holder.position = Vector3(0.015, 0.08, 0.02)
				m.rotation_degrees = Vector3(0, -90, 0)
			_:
				holder.position = Vector3(0.0, 0.1, 0.0)
				m.scale = Vector3.ONE * 1.5
		holder.add_child(m)
		holder.visible = false
		_props[name] = holder
		return holder
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.7
	match name:
		"notebook":
			bm.size = Vector3(0.015, 0.2, 0.14)
			mat.albedo_color = Color(0.9, 0.86, 0.72)
			holder.position = Vector3(0.0, 0.1, 0.03)
			holder.rotation_degrees = Vector3(0, 0, 20)
			var cover := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.012, 0.205, 0.145)
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = Color(0.12, 0.13, 0.16)
			cm.material = cmat
			cover.mesh = cm
			cover.position = Vector3(-0.012, 0, 0)
			holder.add_child(cover)
		"phone":
			bm.size = Vector3(0.012, 0.15, 0.072)
			mat.albedo_color = Color(0.06, 0.07, 0.09)
			holder.position = Vector3(0.015, 0.08, 0.02)
			var scr := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.002, 0.135, 0.062)
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(0.35, 0.65, 0.9)
			smat.emission_enabled = true
			smat.emission = Color(0.3, 0.6, 0.95)
			smat.emission_energy_multiplier = 0.9
			sm.material = smat
			scr.mesh = sm
			scr.position = Vector3(0.007, 0, 0)
			holder.add_child(scr)
		_:
			bm.size = Vector3(0.14, 0.2, 0.05)
			mat.albedo_color = Color(0.78, 0.62, 0.38)
			holder.position = Vector3(0.0, 0.1, 0.0)
	bm.material = mat
	mi.mesh = bm
	holder.add_child(mi)
	holder.visible = false
	_props[name] = holder
	return holder


func show_prop(name: String, on: bool) -> void:
	var p := prop(name)
	if p != null:
		p.visible = on


func hide_all_props() -> void:
	for k in _props:
		_props[k].visible = false


# ---------------------------------------------------------------- boucle

func tick(delta: float, player_pos: Vector3) -> void:
	if actor == null or not is_instance_valid(actor) or delta <= 0.0:
		return
	_t += delta
	var p := actor.global_position
	var d := Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length() / delta
	_last_pos = p
	speed = lerpf(speed, minf(d, 6.0), 1.0 - exp(-9.0 * delta))
	if light:
		_tick_light()
		return
	_update_locomotion()
	_update_orientation(delta, player_pos)
	_update_idle(delta)
	_update_gesture_state()


func _update_locomotion() -> void:
	var want := "idle"
	if force_state != "":
		want = force_state
	elif speed > 3.0:
		want = "sprint"
	elif speed > 2.0:
		want = "jog"
	elif speed > 0.3 or (_state == "walk" and speed > 0.15):
		want = "walk"
	elif talking:
		want = "talk"
	if force_state != "":
		want = force_state
	if want != _state:
		_state = want
		_playback.travel(want)
	var ref: float = REF_SPEED.get("walkf" if (formal and want == "walk") else want, 0.0)
	var sc := 1.0
	if force_state != "":
		sc = 1.0
	elif ref > 0.0:
		sc = clampf(speed / ref, 0.55, 1.8)
	tree.set("parameters/ts/scale", sc)


var _light_alt_t := -1.0
var _light_next := 0.0


func _tick_light() -> void:
	# Passants : attente, marche si le personnage se déplace ; de temps en temps ils discutent (animation de parole).
	var want := "ual_walk" if speed > 0.4 else "ual_idle"
	if speed <= 0.4:
		if _light_alt_t > 0.0:
			_light_alt_t -= get_process_delta_time()
			want = "ual_talk"
		else:
			_light_next -= get_process_delta_time()
			if _light_next <= 0.0:
				_light_next = randf_range(8.0, 25.0)
				_light_alt_t = randf_range(3.0, 7.0)
	if speed > 2.2:
		want = "ual_jog"
	if ap.current_animation != _anim(want):
		ap.play(_anim(want), 0.3)
	ap.speed_scale = clampf(speed / 0.91, 0.6, 2.0) if want == "ual_walk" else (clampf(speed / 2.7, 0.8, 1.6) if want == "ual_jog" else 1.0)


func _update_orientation(delta: float, player_pos: Vector3) -> void:
	# Orientation logique (nœud) -> orientation visuelle lissée ; la tête et les épaules partent en premier.
	var logical := actor.global_rotation.y
	var target := logical
	var moving := speed > 0.3
	var to_player := Vector2(player_pos.x - actor.global_position.x, player_pos.z - actor.global_position.z)
	var near := to_player.length() < 7.0
	var player_yaw := atan2(-to_player.x, -to_player.y)
	var social_yaw: float = player_yaw
	if interest != null and is_instance_valid(interest):
		var ti := interest.global_position - actor.global_position
		social_yaw = atan2(-ti.x, -ti.z)
	if face_interest and not moving:
		target = social_yaw
	var rate := deg_to_rad(210.0 if moving else 150.0)
	vyaw = rotate_toward(vyaw, target, rate * delta)
	# le modèle suit vyaw ; son orientation locale compense celle du nœud
	model.rotation.y = PI + angle_difference(logical, vyaw)
	# regard : devant soi en marchant, vers l'intérêt (joueur) quand il est proche, glance occasionnel sinon
	var want_yaw := 0.0
	var want_pitch := 0.0
	if moving:
		want_yaw = angle_difference(vyaw, logical)
	elif face_interest or (listening and near) or (near and to_player.length() < 3.2):
		want_yaw = angle_difference(vyaw, social_yaw)
		want_pitch = deg_to_rad(4.0)
	if _glance_t > 0.0:
		_glance_t -= delta
		want_yaw = _glance_yaw
	elif not moving and not face_interest and not listening:
		_next_glance -= delta
		if _next_glance <= 0.0:
			_next_glance = randf_range(3.5, 9.0)
			_glance_t = randf_range(1.0, 2.4)
			_glance_yaw = deg_to_rad(randf_range(-55.0, 55.0))
			want_pitch = deg_to_rad(randf_range(-6.0, 8.0))
	want_yaw = clampf(want_yaw, deg_to_rad(-80.0), deg_to_rad(80.0))
	_head_yaw = lerpf(_head_yaw, want_yaw, 1.0 - exp(-7.0 * delta))
	_head_pitch = lerpf(_head_pitch, want_pitch, 1.0 - exp(-6.0 * delta))
	# gestes de tête : acquiescer / secouer
	var nod_p := 0.0
	var shake_y := 0.0
	if _nod_t >= 0.0:
		_nod_t += delta
		var k := _nod_t / 0.9
		if k >= 1.0:
			_nod_t = -1.0
		elif _nod_kind == "nod":
			nod_p = -sin(k * TAU * 2.0) * deg_to_rad(11.0) * sin(k * PI)
		else:
			shake_y = sin(k * TAU * 2.5) * deg_to_rad(18.0) * sin(k * PI)
	elif listening and not moving:
		_next_nod -= delta
		if _next_nod <= 0.0:
			_next_nod = randf_range(3.0, 7.0)
			nod()
	look.yaw = _head_yaw + shake_y
	look.pitch = _head_pitch + nod_p


func _update_idle(delta: float) -> void:
	# De temps en temps, un petit geste de bras différent selon le profil (en attente : consulte son téléphone).
	if speed > 0.3 or talking or _gesture_active:
		return
	_idle_gesture_t -= delta
	if _idle_gesture_t <= 0.0:
		_idle_gesture_t = randf_range(10.0, 26.0)


func _update_gesture_state() -> void:
	if not _gesture_active:
		return
	var active: bool = bool(tree.get("parameters/arms/active"))
	if not active and _t > 0.1:
		_gesture_active = false
		gesture_finished.emit(_gesture)


func set_tick_enabled(on: bool) -> void:
	# Met en pause les animations des personnages loin ou cachés (économie de processeur).
	is_processing_enabled_tick = on
	if tree != null:
		tree.active = on
	if ap != null:
		ap.active = on if tree == null else true
	if on and actor != null:
		_last_pos = actor.global_position
