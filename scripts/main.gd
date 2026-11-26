extends Node3D
# Chef d'orchestre : état de la partie (vie, temps, inventaire), téléphone, vente, combats, sommeil,
# pause, sauvegarde, bilan.

const WorldScript := preload("res://scripts/world.gd")
const PlayerScript := preload("res://scripts/player.gd")
const UIScript := preload("res://scripts/ui.gd")
const PauseScript := preload("res://scripts/pause_menu.gd")
const Inventory := preload("res://scripts/inventory.gd")
const AutotestScript := preload("res://scripts/autotest.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Balance := preload("res://scripts/balance.gd")
const Transit := preload("res://scripts/transit.gd")

const INTERACT_DIST := 2.4
const HIT_DIST := 2.0
const MENU_SCENE := "res://scenes/menu.tscn"

# vie et combats
const MAX_HEALTH := 10.0
const PUNCH_DAMAGE := 0.5         # un coup de poing = 0,5 cœur
const KNIFE_DAMAGE := 2.0         # un coup de couteau = 2 cœurs
const ANGER_CHANCE := 0.10        # 1 chance sur 10 qu'un PNJ frappé s'énerve
const KNIFE_CHANCE := 0.01        # 1 chance sur 100 qu'il sorte un couteau
const DEATH_LOSS := 0.10          # mort : on perd 10 % de l'argent
const ANGER_SECONDS := 25.0
const NPC_SPEED := 3.2
const NPC_REACH := 1.35
const NPC_COOLDOWN := 1.2

# temps : 1 minute de jeu = 1 seconde réelle
const START_MINUTES := Balance.START_MINUTES
const WAKE_MINUTES := 7.0 * 60.0
const RESPAWN_POS := Vector3(-1.3, 0.05, -5.2)

signal state_changed(state: Dictionary)
signal money_changed(total: int, delta: int)
signal message_received
signal phone_tab_requested(tab: String)
signal zone_changed(id: String, zone_name: String)
signal rode(dest: String)
signal interaction_changed(action_id: String, text: String)
signal inventory_changed(slots: Array, selected: int)
signal health_changed(value: float)
signal clock_changed(day: int, minutes: float)
signal slept
signal respawned

var offers := {
	"laverie": {
		"name": "Loïc",
		"place": "devant la laverie Ker Écume",
		"portrait": "res://assets/portraits/loic.jpg",
		"letter": "L",
		"color": Color(0.95, 0.78, 0.15),
		"ask": "Salut, c'est Loïc. Je suis devant la laverie, comme d'hab. Tu peux me dépanner ?",
		"reply": "Nickel, merci. T'es réglo, toi. Je suis là tous les jours devant Ker Écume si t'as autre chose.",
		"talk": "Loïc : « Ça va ? Je suis là si t'as quelque chose pour moi. »",
		"hit": "Loïc : « Eh ! Ça va pas la tête ? »",
		"angry": "Loïc : « Ça suffit, je vais t'apprendre à vivre ! »",
		"knife": "Loïc sort un couteau !",
	},
	"arret": {
		"name": "Numéro inconnu",
		"place": "à l'arrêt de bus",
		"portrait": "res://assets/portraits/inconnu.jpg",
		"letter": "?",
		"color": Color(0.6, 0.65, 0.75),
		"ask": "On m'a parlé de toi. Arrêt de bus, devant la gare. Viens seul.",
		"reply": "Bien reçu. Je te recontacte quand j'aurai besoin de plus. Ne cherche pas à me rappeler.",
		"talk": "L'inconnu te dévisage sans un mot.",
		"hit": "L'inconnu recule d'un pas et te fixe, sans rien dire.",
		"angry": "L'inconnu serre les poings et fonce sur toi !",
		"knife": "L'inconnu sort un couteau !",
	},
}

var inventory := Inventory.new()
var stock: int:
	get:
		return inventory.count("brume")
var camp := Campaign.new()
var credits: int:
	get:
		return camp.money
	set(v):
		camp.money = v
var accepted: String:
	get:
		return camp.accepted_key()
var phone_open := false
var metro_open := false
var zone := "gares"
var metro_options: Array = []
var metro_station := ""
var finished := false              # réservé aux fins (jalon 5)
var pause_open := false
var busy := false                 # fondu en cours (sommeil ou mort) : plus d'actions
var dying := false
var mouse_captured := true
var playtime := 0.0
var t := 0.0
var interaction_text := ""
var hits := {}
var health := MAX_HEALTH
var day := 1
var minutes := START_MINUTES
var picked: Array = []
var npc_ai := {}                  # clé de PNJ -> {"armed", "t", "cd"} tant qu'il est en colère
var rng := RandomNumberGenerator.new()
var debug_rolls: Array = []       # tests : tirages imposés (true/false)
var _last_clock_min := -1

var world: Node3D
var player: CharacterBody3D
var ui: CanvasLayer
var pause_menu: CanvasLayer


func _ready() -> void:
	rng.randomize()
	# paramètres de test : --slot=N charge un emplacement sans passer par le menu
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--slot=") and SaveManager.active_slot == 0:
			var n := int(a.get_slice("=", 1))
			var info := SaveManager.read_slot(n)
			if info["status"] == "ok":
				SaveManager.active_slot = n
				SaveManager.current_data = info["data"]
	world = WorldScript.new()
	add_child(world)
	world.build()
	player = PlayerScript.new()
	add_child(player)
	player.position = world.spawn
	ui = UIScript.new()
	add_child(ui)
	ui.setup(offers)
	ui.bind(self)
	ui.offer_accepted.connect(accept_offer)
	ui.replay_requested.connect(restart_slot)
	ui.menu_requested.connect(go_to_menu)
	ui.show_phone(false)
	pause_menu = PauseScript.new()
	add_child(pause_menu)
	pause_menu.setup(self)
	GameSettings.bindings_changed.connect(func(): _emit_interaction(true))

	var data: Dictionary = SaveManager.current_data if SaveManager.active_slot > 0 else {}
	var fresh := false
	if not data.is_empty():
		fresh = bool(data.get("fresh", false))
		_apply_save(data)
	world.set_picked(picked)
	world.set_time(minutes)
	_sync_world()
	_set_mouse(not finished)
	_refresh()
	clock_changed.emit(day, minutes)
	if fresh:
		player.rotation.y = PI
		ui.toast("Un train passe derrière les murs. Ton téléphone vibre. [%s] : téléphone · [%s] : changer de vue." % [GameSettings.key_text("toggle_phone"), GameSettings.key_text("view")], 9.0)
		GameSettings.play_sfx("phone")
	if camp.unread() > 0:
		ui.notify_message()
	_update_zone()
	if fresh:
		save_game()   # première sauvegarde complète dès que la partie est initialisée
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			var at := AutotestScript.new()
			add_child(at)
			at.run(self, a.get_slice("=", 1))


# ---------- état, sauvegarde ----------

func _state() -> Dictionary:
	return {
		"money": camp.money, "stock": stock, "health": health, "day": day, "finished": finished,
		"accepted": camp.accepted_key(), "demands": camp.demands, "notifs": camp.notifs, "unread": camp.unread(),
		"goal": camp.goal_remaining(), "rent_total": camp.rent_total(), "rent_due_day": camp.rent_due_day,
		"rent_status": camp.rent_status, "days_left": camp.days_left(day), "pot": camp.pot,
		"yanis_debt": camp.yanis_debt, "can_call": camp.yanis_called_day != day,
		"objective": _objective(), "goal_line": _goal_line(),
	}


func _save_state() -> Dictionary:
	return {"money": camp.money, "stock": stock, "day": day, "finished": finished}


func _sync_world() -> void:
	world.set_shutters(camp.shutters_open)
	world.set_plant(camp.pot["state"] != "empty")


func _goal_line() -> String:
	return "Million : %s / %s" % [Campaign.fmt(camp.money), Campaign.fmt(Balance.GOAL_MONEY)]


func _objective() -> String:
	var tab := GameSettings.key_text("toggle_phone")
	var use := GameSettings.key_text("interact")
	var now := Campaign.abs_time(day, minutes)
	if camp.unread() > 0:
		return "Regarde tes notifications ([%s])." % tab
	if not camp.shutters_open:
		return "Ouvre les volets du studio ([%s])." % use
	if stock <= 0 and camp.pot_ready(now):
		return "Récolte la plante du studio ([%s])." % use
	var acc := camp.accepted_key()
	if acc != "":
		var o: Dictionary = offers[acc]
		return "Rejoins %s, %s, et vends-lui %d unités." % [o["name"], o["place"], int(camp.demands[acc]["qty"])]
	var rent := "Loyer : %s prélevés fin du jour %d, tu as de quoi." % [Campaign.fmt(camp.rent_total()), camp.rent_due_day]
	if camp.goal_remaining() > 0:
		rent = "Loyer : encore %s à réunir avant la fin du jour %d." % [Campaign.fmt(camp.goal_remaining()), camp.rent_due_day]
	if stock <= 0 and camp.pot["state"] == "empty":
		return "Replante le bac du studio. " + rent
	for k in camp.demands:
		if camp.demands[k]["state"] == "new" and stock > 0:
			return "Ouvre ton téléphone ([%s]) et accepte une demande. %s" % [tab, rent]
	return rent


func _refresh() -> void:
	state_changed.emit(_state())
	health_changed.emit(health)
	_emit_inventory()


func _emit_inventory() -> void:
	player.set_held(inventory.selected_id())
	inventory_changed.emit(inventory.to_array(), inventory.selected)


func _apply_save(d: Dictionary) -> void:
	# Anciennes sauvegardes : toute clé absente reprend sa valeur par défaut.
	camp = Campaign.new()
	if typeof(d.get("camp")) == TYPE_DICTIONARY:
		camp.from_dict(d["camp"])
	if d.has("inventory") and typeof(d["inventory"]) == TYPE_ARRAY:
		inventory.from_array(d["inventory"], int(d.get("selected", 0)))
	else:
		inventory.clear()
	if d.has("picked") and typeof(d["picked"]) == TYPE_ARRAY:
		picked = []
		for id in d["picked"]:
			if world.pickups.has(str(id)):
				picked.append(str(id))
	else:
		picked = []
	health = clampf(float(d.get("health", MAX_HEALTH)), 0.0, MAX_HEALTH)
	if health <= 0.0:
		health = MAX_HEALTH
	day = maxi(1, int(d.get("day", 1)))
	minutes = fposmod(float(d.get("minutes", START_MINUTES)), 1440.0)
	playtime = float(d.get("playtime", 0.0))
	var p: Dictionary = d.get("player", {})
	var pos: Array = p.get("pos", [])
	if pos.size() == 3:
		var v := Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		if v.is_finite() and world.zone_id_at(v) != "":
			player.position = v
			player.rotation.y = float(p.get("yaw", 0.0))
			player.set_pitch(float(p.get("pitch", 0.0)))


func save_game() -> String:
	# Retourne "" si la sauvegarde a réussi, sinon un message d'erreur.
	if SaveManager.active_slot < 1:
		return "Aucun emplacement de sauvegarde actif pour cette partie."
	var d: Dictionary = SaveManager.current_data.duplicate(true)
	d["state"] = _save_state()
	d["camp"] = camp.to_dict()
	d["inventory"] = inventory.to_array()
	d["selected"] = inventory.selected
	d["picked"] = picked.duplicate()
	d["health"] = health
	d["day"] = day
	d["minutes"] = minutes
	var pp := player.global_position
	d["player"] = {"pos": [pp.x, pp.y, pp.z], "yaw": player.rotation.y, "pitch": player.pitch}
	d["playtime"] = playtime
	d["fresh"] = false
	var err := SaveManager.write_slot(SaveManager.active_slot, d)
	if err == "":
		SaveManager.current_data = d
	return err


func restart_slot() -> void:
	if SaveManager.active_slot > 0:
		var old: Dictionary = SaveManager.current_data
		var d := SaveManager.new_data(str(old.get("name", "Partie")))
		d["created"] = old.get("created", d["created"])
		var err := SaveManager.write_slot(SaveManager.active_slot, d)
		if err == "":
			SaveManager.current_data = d
	get_tree().paused = false
	get_tree().reload_current_scene()


func go_to_menu() -> void:
	get_tree().paused = false
	SaveManager.active_slot = 0
	get_tree().change_scene_to_file(MENU_SCENE)


# ---------- entrées ----------

func _set_mouse(captured: bool) -> void:
	mouse_captured = captured
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


func _can_act() -> bool:
	return not finished and not phone_open and not pause_open and not busy and not metro_open


func _input(event: InputEvent) -> void:
	if finished:
		return
	if event.is_action_pressed("toggle_phone"):
		if not event.is_echo():
			toggle_phone()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		if not event.is_echo():
			interact()
	elif event.is_action_pressed("view"):
		if not event.is_echo() and _can_act():
			change_view()
	elif event.is_action_pressed("ui_cancel"):
		if not event.is_echo() and not busy:
			if metro_open:
				close_metro()
			elif phone_open:
				toggle_phone()           # 1er appui : on ferme le téléphone
			else:
				open_pause()
	elif event is InputEventKey and event.pressed and not event.echo:
		var pk: int = event.physical_keycode
		if pk >= KEY_1 and pk <= KEY_9 and _can_act():
			select_slot(pk - KEY_1)      # touches physiques : fonctionne aussi en AZERTY
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if _can_act():
				cycle_slot(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_captured and _can_act():
				attack()
			elif not phone_open and not pause_open and not mouse_captured and not busy:
				_set_mouse(true)


func open_pause() -> void:
	if pause_open or finished or busy:
		return
	pause_open = true
	player.controls_enabled = false
	_set_mouse(false)
	ui.set_overlay(phone_open, true)
	pause_menu.open()
	get_tree().paused = true


func close_pause() -> void:
	if not pause_open:
		return
	pause_open = false
	pause_menu.close()
	get_tree().paused = false
	player.controls_enabled = not phone_open
	_set_mouse(not phone_open and not metro_open)
	ui.set_overlay(phone_open, false)


func toggle_phone() -> void:
	if finished or pause_open or busy:
		return
	if phone_open:
		phone_open = false
		ui.show_phone(false)
		player.controls_enabled = true
		_set_mouse(true)
	else:
		phone_open = true
		ui.show_phone(true)
		player.controls_enabled = false
		_set_mouse(false)
		GameSettings.play_sfx("phone")
	_refresh()


func open_phone_tab(tab: String) -> void:
	if not phone_open:
		toggle_phone()
	phone_tab_requested.emit(tab)


func accept_offer(id: String) -> void:
	if finished or not offers.has(id) or camp.accepted_key() != "":
		return
	if camp.accept(id):
		GameSettings.play_sfx("click")
		_refresh()


func read_notif(id: String) -> void:
	camp.read_notif(id)
	_refresh()


func call_yanis() -> void:
	if camp.yanis_called_day == day:
		ui.toast("Tu as déjà parlé à Yanis aujourd'hui.", 3.0)
		return
	camp.yanis_called_day = day
	camp.yanis_friendship += 1
	var lines := [
		"Yanis : « Salut ! Ici il fait déjà vingt degrés. Je te jure, je mange dehors en janvier. »",
		"Yanis : « J'ai goûté un truc au marché, je sais pas ce que c'était, mais je veux t'en ramener. »",
		"Yanis : « Dis, tu m'avais promis de venir. Je garde ta chaise, hein. »",
	]
	ui.toast(lines[(day - 1) % lines.size()], 7.0)
	GameSettings.play_sfx("message")
	_refresh()


func _update_zone() -> void:
	var z: String = world.zone_id_at(player.global_position)
	if z != "" and z != zone:
		zone = z
		world.set_zone(z)
		zone_changed.emit(z, Transit.station_name(z))
	elif z != "" and world.zone != z:
		world.set_zone(z)


func open_metro(station: String) -> bool:
	if not _can_act() or not Transit.ZONES.has(station):
		return false
	metro_station = station
	metro_options = Transit.options(station)
	metro_open = true
	player.controls_enabled = false
	_set_mouse(false)
	ui.show_metro(station, metro_options)
	GameSettings.play_sfx("click")
	return true


func close_metro() -> void:
	if not metro_open:
		return
	metro_open = false
	ui.hide_metro()
	if not busy:
		player.controls_enabled = true
		_set_mouse(true)


func _add_minutes(m: float) -> void:
	minutes += m
	while minutes >= 1440.0:
		minutes -= 1440.0
		_advance_day()
	world.set_time(minutes)
	_last_clock_min = int(minutes)
	clock_changed.emit(day, minutes)


func ride(opt: Dictionary) -> bool:
	# Trajet en métro (ou en bus) : paiement du ticket, temps qui passe, arrivée à pied devant la station.
	if busy or finished or not Transit.ZONES.has(str(opt.get("dest", ""))):
		return false
	var dest: String = opt["dest"]
	if metro_open:
		close_metro()
	busy = true
	player.controls_enabled = false
	_calm_all()
	var fare := int(opt["fare"])
	camp.money -= fare
	money_changed.emit(camp.money, -fare)
	GameSettings.play_sfx("click")
	await ui.fade_to(1.0, 0.45)
	for st in opt["inter"]:
		ui.toast("Prochain arrêt : %s." % Transit.station_name(st), 1.2)
		await get_tree().create_timer(0.3).timeout
	ui.toast("%s. Descends ici." % Transit.station_name(dest), 3.0)
	_add_minutes(float(opt["minutes"]))
	var z: Dictionary = Transit.ZONES[dest]
	player.global_position = (z["origin"] as Vector3) + (z["arrive"] as Vector3)
	player.velocity = Vector3.ZERO
	player.rotation.y = float(z["yaw"])
	player.set_pitch(0.0)
	_update_zone()
	_refresh()
	await ui.fade_to(0.0, 0.45)
	busy = false
	player.controls_enabled = true
	_set_mouse(true)
	rode.emit(dest)
	return true


func _advance_day() -> void:
	# Nouveau jour : échéances (loyer), nouvelles demandes. Jamais appliqué deux fois pour un même jour.
	day += 1
	var before := camp.money
	var ev := camp.new_day(day)
	if not ev.is_empty():
		ui.toast(" ".join(ev), 7.0)
		GameSettings.play_sfx("nope")
	if camp.money != before:
		money_changed.emit(camp.money, camp.money - before)
	if camp.unread() > 0:
		ui.notify_message()
	_sync_world()


# ---------- inventaire, vues ----------

func select_slot(i: int) -> void:
	inventory.select(i)
	GameSettings.play_sfx("click")
	_emit_inventory()


func cycle_slot(dir: int) -> void:
	inventory.cycle(dir)
	_emit_inventory()


func change_view() -> void:
	player.cycle_view()
	ui.toast("Vue : %s" % player.view_name(), 1.8)


# ---------- ce que le joueur regarde ----------

func _look_target(max_dist := INTERACT_DIST) -> String:
	# PNJ à portée et dans l'axe du regard (calculé depuis la tête, quelle que soit la vue).
	var origin: Vector3 = player.look_origin()
	var fwd: Vector3 = player.look_dir()
	var best := ""
	var best_dot := 0.9
	for key in world.npcs:
		var p: Vector3 = world.npcs[key].global_position + Vector3(0, 1.2, 0)
		var to: Vector3 = p - origin
		if Vector2(to.x, to.z).length() > max_dist:
			continue
		var dot: float = fwd.dot(to.normalized())
		if dot > best_dot:
			best = key
			best_dot = dot
	return best


func _look_thing(max_dist := INTERACT_DIST) -> Dictionary:
	# Ce que le joueur vise : {"type": "npc" | "pickup" | "bed", "id": ...} ou {} si rien.
	var origin: Vector3 = player.look_origin()
	var fwd: Vector3 = player.look_dir()
	var cands: Array = []
	for key in world.npcs:
		cands.append(["npc", key, world.npcs[key].global_position + Vector3(0, 1.2, 0), 0.9])
	for id in world.pickups:
		if not picked.has(id):
			var pk: Dictionary = world.pickups[id]
			cands.append(["pickup", id, (pk["node"] as Node3D).global_position + (pk["offset"] as Vector3), 0.93])
	for eid in world.rennes.extras:
		cands.append(["extra", eid, world.rennes.extras[eid].global_position + Vector3(0, 1.2, 0), 0.9])
	for sid in world.spots:
		cands.append(["spot", sid, world.spots[sid]["point"], float(world.spots[sid]["dot"])])
	var best := {}
	var best_dot := 0.0
	for c in cands:
		var to: Vector3 = c[2] - origin
		if Vector2(to.x, to.z).length() > max_dist:
			continue
		var dot: float = fwd.dot(to.normalized())
		if dot > float(c[3]) and dot > best_dot:
			best_dot = dot
			best = {"type": c[0], "id": c[1]}
	return best


func _is_night() -> bool:
	var h := minutes / 60.0
	return h >= 20.0 or h < 6.0


# ---------- actions ----------

func _roll(p: float) -> bool:
	if not debug_rolls.is_empty():
		return bool(debug_rolls.pop_front())
	return rng.randf() < p


func attack() -> String:
	# Clic gauche : coup de poing. Retourne "hit" ou "miss".
	if not _can_act():
		return ""
	player.punch()
	var k := _look_target(HIT_DIST)
	if k == "":
		return "miss"
	hits[k] = int(hits.get(k, 0)) + 1
	world.hit_npc(k, player.global_position)
	GameSettings.play_sfx("hit")
	var angry := _roll(ANGER_CHANCE)
	var armed := _roll(KNIFE_CHANCE)
	if armed:
		angry = true
	if armed:
		ui.toast(str(offers[k]["knife"]), 3.5)
		GameSettings.play_sfx("nope")
	elif angry and not npc_ai.has(k):
		ui.toast(str(offers[k]["angry"]), 3.5)
		GameSettings.play_sfx("nope")
	else:
		ui.toast(str(offers[k]["hit"]), 3.0)
	if angry:
		_anger(k, armed)
	return "hit"


func _anger(key: String, armed: bool) -> void:
	var st: Dictionary = npc_ai.get(key, {"armed": false, "t": ANGER_SECONDS, "cd": 0.6})
	st["armed"] = bool(st["armed"]) or armed
	st["t"] = ANGER_SECONDS
	npc_ai[key] = st
	world.set_angry(key, true, st["armed"])


func _calm(key: String) -> void:
	if npc_ai.has(key):
		npc_ai.erase(key)
		world.calm_npc(key)


func _calm_all() -> void:
	for k in npc_ai.keys():
		_calm(k)


func _update_npcs(delta: float) -> void:
	# PNJ en colère : ils poursuivent le joueur et le frappent (0,5 cœur, ou 2 cœurs avec un couteau).
	for key in npc_ai.keys():
		var st: Dictionary = npc_ai[key]
		var n: Node3D = world.npcs[key]
		st["t"] = float(st["t"]) - delta
		var to: Vector3 = player.global_position - n.global_position
		to.y = 0.0
		var dist := to.length()
		if float(st["t"]) <= 0.0 or dist > 20.0:
			_calm(key)
			continue
		if world.is_staggered(key):
			continue
		if dist > NPC_REACH:
			var np: Vector3 = n.position + to.normalized() * NPC_SPEED * delta
			np.x = clampf(np.x, -20.0, 20.0)
			np.z = clampf(np.z, -0.4, 8.6)
			np.y = 0.0
			n.position = np
		else:
			st["cd"] = float(st["cd"]) - delta
			if float(st["cd"]) <= 0.0:
				st["cd"] = NPC_COOLDOWN
				world.npc_lunge(key, player.global_position)
				damage(KNIFE_DAMAGE if st["armed"] else PUNCH_DAMAGE, key)


func damage(amount: float, _source := "") -> void:
	if finished or dying or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	health_changed.emit(health)
	ui.flash_damage()
	GameSettings.play_sfx("hurt")
	if health <= 0.0:
		_die()


func death_penalty() -> int:
	# 10 % de l'argent (au moins 1 crédit si on en a).
	if camp.money <= 0:
		return 0
	return mini(camp.money, maxi(1, int(floor(camp.money * DEATH_LOSS))))


func _wake_up(toast_text: String) -> void:
	# Réveil dans le studio le lendemain matin : vie pleine, PNJ calmés, lumière du jour.
	_calm_all()
	if phone_open:
		phone_open = false
		ui.show_phone(false)
	var passes_midnight := minutes >= WAKE_MINUTES
	minutes = WAKE_MINUTES
	if passes_midnight:
		_advance_day()
	health = MAX_HEALTH
	world.set_time(minutes)
	ui.toast(toast_text, 5.0)
	_last_clock_min = -1


func _die() -> void:
	dying = true
	busy = true
	player.controls_enabled = false
	await ui.fade_to(1.0, 0.7)
	var lost := death_penalty()
	camp.money -= lost
	_wake_up("Tu t'effondres… Tu te réveilles dans ton studio. Tu as perdu %s (10 %% de ton argent)." % Campaign.fmt(lost) if lost > 0 else "Tu t'effondres… Tu te réveilles dans ton studio.")
	player.global_position = RESPAWN_POS
	player.velocity = Vector3.ZERO
	player.rotation.y = PI / 2.0
	player.set_pitch(0.0)
	if lost > 0:
		money_changed.emit(camp.money, -lost)
	_refresh()
	await ui.fade_to(0.0, 0.7)
	busy = false
	dying = false
	player.controls_enabled = true
	_set_mouse(true)
	respawned.emit()


func sleep() -> String:
	# Dormir dans le lit : on passe la nuit (nuit uniquement), vie restaurée, matin suivant.
	if not _is_night():
		ui.toast("Tu n'as pas sommeil : il fait encore jour. Reviens à partir de 20 h.", 4.0)
		GameSettings.play_sfx("nope")
		return "toosoon"
	_sleep_sequence()
	return "sleep"


func _sleep_sequence() -> void:
	busy = true
	player.controls_enabled = false
	await ui.fade_to(1.0, 0.8)
	_wake_up("Tu as bien dormi. 07:00. Vie restaurée.")
	_refresh()
	clock_changed.emit(day, minutes)
	await get_tree().create_timer(0.4).timeout
	await ui.fade_to(0.0, 0.8)
	busy = false
	player.controls_enabled = true
	slept.emit()


func pickup(id: String) -> String:
	if not world.pickups.has(id) or picked.has(id):
		return ""
	var p: Dictionary = world.pickups[id]
	if inventory.add(p["item"], p["qty"]) > 0:
		ui.toast("Ton inventaire est plein.", 3.0)
		GameSettings.play_sfx("nope")
		return "full"
	picked.append(id)
	world.set_picked(picked)
	if inventory.selected_id() == "":
		for i in range(Inventory.SIZE):
			if not inventory.is_empty(i):
				inventory.select(i)
				break
	ui.toast("Tu ramasses : %s." % p["name"], 2.5)
	GameSettings.play_sfx("click")
	_refresh()
	return "pickup"


func interact() -> String:
	# Retourne "pickup", "full", "sleep", "toosoon", "shutters", "laptop", "harvest", "plant", "noplant",
	# "sale", "nosale", "talk" ou "".
	if not _can_act():
		return ""
	var th := _look_thing()
	if th.is_empty():
		return ""
	match th["type"]:
		"pickup":
			return pickup(th["id"])
		"spot":
			return _use_spot(th["id"])
		"extra":
			return talk_extra(th["id"])
	var k: String = th["id"]
	if camp.demands.has(k) and camp.demands[k]["state"] == "accepted":
		return "sale" if try_sell() else "nosale"
	if npc_ai.has(k):
		ui.toast("Il est furieux : il ne veut rien entendre.", 3.0)
		return "talk"
	if camp.demands.has(k) and camp.demands[k]["state"] == "done":
		ui.toast("C'est réglé pour aujourd'hui. Reviens demain.", 3.5)
	elif camp.accepted_key() == "":
		ui.toast(str(offers[k]["talk"]) + "  (Ouvre ton téléphone : [%s])" % GameSettings.key_text("toggle_phone"), 5.0)
	else:
		ui.toast("Tu n'as pas accepté sa proposition.", 4.0)
	GameSettings.play_sfx("click")
	return "talk"


func talk_extra(id: String) -> String:
	if id.begins_with("police"):
		camp.police_seen += 1
		var greet := "Bonjour" if minutes < 18.0 * 60.0 and minutes >= 6.0 * 60.0 else "Bonsoir"
		var lines := [
			"Policier : « %s. Rien à signaler, circulez. »" % greet,
			"Policier : « %s. Un peu de pluie, hein ? Bonne journée. »" % greet,
			"Policière : « %s. On fait juste notre ronde autour de la gare. »" % greet,
		]
		ui.toast(lines[(camp.police_seen - 1) % lines.size()], 5.0)
		GameSettings.play_sfx("click")
		return "police"
	return ""


func _use_spot(id: String) -> String:
	if id.begins_with("metro_"):
		return "metro" if open_metro(id.trim_prefix("metro_")) else ""
	if id.begins_with("bus_"):
		var bz := id.trim_prefix("bus_")
		var info: Dictionary = Transit.BUS_STOPS.get(bz, {})
		ui.toast("Arrêt %s — lignes %s. %s Aucune liaison en bus n'est encore jouable ici." % [Transit.station_name(bz), ", ".join(info.get("lines", [])), info.get("note", "")], 8.0)
		return "bus"
	match id:
		"bed":
			return sleep()
		"shutters":
			if camp.shutters_open:
				return ""
			camp.shutters_open = true
			world.set_shutters(true)
			ui.toast("Tu ouvres les volets. Les toits de Rennes, la gare au loin, un train qui part.", 5.0)
			GameSettings.play_sfx("click")
			_refresh()
			return "shutters"
		"laptop":
			open_phone_tab("bank")
			return "laptop"
		"pot":
			var now := Campaign.abs_time(day, minutes)
			if camp.pot_ready(now):
				var n := camp.harvest(now)
				var left := inventory.add("brume", n)
				if left > 0:
					camp.pot = {"state": "ready", "yield": left, "ready_at": 0.0}
					ui.toast("Inventaire plein : %d unité(s) restent dans le bac." % left, 4.0)
				else:
					ui.toast("Tu récoltes %d unités de Brume." % n, 4.0)
				if inventory.selected_id() == "":
					for i in range(Inventory.SIZE):
						if not inventory.is_empty(i):
							inventory.select(i)
							break
				GameSettings.play_sfx("click")
				_sync_world()
				_refresh()
				return "harvest"
			if camp.pot["state"] == "empty":
				var before := camp.money
				if camp.plant(now):
					money_changed.emit(camp.money, camp.money - before)
					ui.toast("Tu replantes (−%s). Prête dans %d jours." % [Campaign.fmt(Balance.REPLANT_COST), int(Balance.GROW_MINUTES / 1440.0)], 5.0)
					GameSettings.play_sfx("click")
					_sync_world()
					_refresh()
					return "plant"
				ui.toast("Il te faut %s pour replanter." % Campaign.fmt(Balance.REPLANT_COST), 4.0)
				GameSettings.play_sfx("nope")
				return "noplant"
			ui.toast("La plante pousse encore. Reviens plus tard.", 3.5)
			return ""
	return ""


func try_sell() -> bool:
	var k := _look_target()
	if not _can_act() or k == "" or not camp.demands.has(k) or camp.demands[k]["state"] != "accepted":
		return false
	if npc_ai.has(k):
		ui.toast("Il est trop énervé pour traiter avec toi.", 3.0)
		GameSettings.play_sfx("nope")
		return false
	var qty := int(camp.demands[k]["qty"])
	if inventory.count("brume") < qty:
		ui.toast("Il t'en faut %d unité(s) de Brume (tu en as %d)." % [qty, inventory.count("brume")], 4.0)
		GameSettings.play_sfx("nope")
		return false
	inventory.remove("brume", qty)
	var gain := camp.complete(k)           # verrou : la demande ne paie qu'une fois
	camp.add_notif("rep_%s_%d" % [k, day], offers[k]["name"], offers[k]["name"], str(offers[k]["reply"]))
	ui.toast("Vente conclue : +%s." % Campaign.fmt(gain), 4.0)
	GameSettings.play_sfx("sale")
	money_changed.emit(camp.money, gain)
	message_received.emit()
	_refresh()
	return true


# ---------- boucle ----------

func _interaction_now() -> Array:
	if not _can_act():
		return ["", ""]
	var th := _look_thing()
	if th.is_empty():
		return ["", ""]
	match th["type"]:
		"pickup":
			return ["interact", "Ramasser : %s" % world.pickups[th["id"]]["name"]]
		"spot":
			match th["id"]:
				"bed":
					return ["interact", "Dormir" if _is_night() else "Dormir (à partir de 20 h)"]
				"shutters":
					return ["interact", "Ouvrir les volets"] if not camp.shutters_open else ["", ""]
				"laptop":
					return ["interact", "Consulter tes comptes"]
				"pot":
					var now := Campaign.abs_time(day, minutes)
					if camp.pot_ready(now):
						return ["interact", "Récolter (%d unités)" % int(camp.pot["yield"])]
					if camp.pot["state"] == "empty":
						return ["interact", "Replanter (−%s)" % Campaign.fmt(Balance.REPLANT_COST)]
					var left := int(ceil((float(camp.pot["ready_at"]) - now) / 60.0))
					return ["interact", "Plante en croissance (encore %d h)" % left]
			if str(th["id"]).begins_with("metro_"):
				return ["interact", "Prendre le métro"]
			if str(th["id"]).begins_with("bus_"):
				return ["interact", "Lire les lignes de bus"]
			return ["", ""]
	if th["type"] == "extra":
		return ["interact", "Saluer la patrouille"]
	var k: String = th["id"]
	if camp.demands.has(k) and camp.demands[k]["state"] == "accepted":
		var qty := int(camp.demands[k]["qty"])
		return ["interact", ("Vendre %d unités" % qty) if inventory.count("brume") >= qty else ("Vendre (il te faut %d Brume)" % qty)]
	return ["interact", "Parler"]


func _emit_interaction(force := false) -> void:
	var cur := _interaction_now()
	if force or cur[1] != interaction_text:
		interaction_text = cur[1]
		interaction_changed.emit(cur[0], cur[1])


func _process(delta: float) -> void:
	t += delta
	if not finished:
		playtime += delta
	if not finished and not busy:
		minutes += delta
		if minutes >= 1440.0:
			minutes -= 1440.0
			_advance_day()
		var mi := int(minutes)
		if mi != _last_clock_min:
			_last_clock_min = mi
			clock_changed.emit(day, minutes)
			world.set_time(minutes)
			if zone == "gares":
				var ann: String = world.rennes.announcement(minutes)
				if ann != "":
					ui.toast(ann, 6.0)
	_emit_interaction()
	_update_zone()
	world.follow(player.global_position)
	world.rennes.update(delta, minutes)
	_update_npcs(delta)
	for key in world.npcs:
		var n: Node3D = world.npcs[key]
		var d: Vector3 = player.global_position - n.global_position
		if Vector2(d.x, d.z).length() < 9.0:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), 4.0 * delta)
	for key in world.markers:
		var mk: Node3D = world.markers[key]
		mk.visible = camp.demands.has(key) and camp.demands[key]["state"] == "accepted"
		mk.position.y = 2.7 + sin(t * 3.0) * 0.08
