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
const Variants := preload("res://scripts/variants.gd")
const YanisCalls := preload("res://scripts/yanis_calls.gd")
const Chargement := preload("res://scripts/chargement.gd")
const MapPlan := preload("res://scripts/map_plan.gd")
const Missions := preload("res://scripts/missions.gd")
const Contracts := preload("res://scripts/contracts.gd")
const Voices := preload("res://scripts/voices.gd")
const Stage := preload("res://scripts/stage.gd")
const High := preload("res://scripts/high.gd")
const NpcTalk := preload("res://scripts/npc_talk.gd")
const NpcMemory := preload("res://scripts/npc_memory.gd")
const StreetEvents := preload("res://scripts/street_events.gd")
const Progress := preload("res://scripts/progress.gd")
const Ambiance := preload("res://scripts/ambiance.gd")
const Traffic := preload("res://scripts/traffic.gd")
const CharacterCreator := preload("res://scripts/character_creator.gd")
const SessionLog := preload("res://scripts/session_log.gd")
var hero_kind := "h"           # apparence du protagoniste (« h » / « f »), enregistrée dans la sauvegarde
var hero_name := "Alex"        # prénom choisi à la création
var creating_hero := false     # ancienne sauvegarde : écran de création proposé une fois
var creator: Control

const INTERACT_DIST := 2.4
const HIT_DIST := 2.0
const KO_HITS := 4                 # coups pour qu'un passant tombe KO
const KO_SECONDS := 150.0          # il reste au sol deux heures et demie de jeu, puis se relève
const CARRY_REACH := 1.9           # distance pour soulever un corps au sol
const MENU_SCENE := "res://scenes/menu.tscn"

# vie et combats
const MAX_HEALTH := 10.0
const PUNCH_DAMAGE := 0.5         # un coup de poing = 0,5 cœur
const KNIFE_DAMAGE := 2.0         # un coup de couteau = 2 cœurs
const GUN_DAMAGE := 2.0           # une balle de pistolet = 2 cœurs
const GUN_RANGE := 12.0
const GUN_COOLDOWN := 1.5
const COP_MAG := 8                # balles par chargeur d'un policier
const COP_RELOAD_S := 2.6         # temps de rechargement (il ne tire pas et reste sur place)
const ARREST_SIGHT := 9.0         # distance à laquelle la patrouille repère de la weed en main
const ARREST_SECONDS := 1.5
const ARREST_CONTACT := 2.0       # distance à laquelle l'agent te tient
const ARREST_HOLD := 3.0          # secondes collé à toi avant l'arrestation
const WINDOW_SPY_SECONDS := 1.2   # temps passé devant une fenêtre dégagée avant d'apercevoir les plants
const DOOR_BREACH_SECONDS := 1.5
const SEARCH_FINE := 80
const ARREST_FINE := 150
const ARREST_MINUTES := 180.0
const SEARCH_MINUTES := 30.0
const EXTRA_LINES := {
	"police": {"hit": "Policier : « Vous venez de frapper un agent ! »", "angry": "Policier : « Plus un geste ! »", "knife": "", "shoot": ""},
	"ines": {"hit": "Inès : « Sérieusement ?! »", "angry": "Inès : « Tu veux vraiment qu'on en parle ?! »", "knife": ""},
	"nino": {"hit": "Nino : « Hé, doucement ! »", "angry": "Nino : « Là, tu vas trop loin ! »", "knife": ""},
	"yanis": {"hit": "Yanis : « Ah ! Qu'est-ce qui te prend ? »", "angry": "Yanis : « Arrête, je te préviens ! »", "knife": ""},
	"mtp_malo": {"hit": "Malo : « Noté. »", "angry": "Malo : « Noté. Tu vas le regretter. »", "knife": ""},
	"foule": {"hit": "Passant : « Mais ça va pas ? »", "angry": "Passant : « Viens voir un peu ! »", "knife": ""},
}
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
signal epilogue_started
signal ending_reached(id: int)
signal interaction_changed(action_id: String, text: String)
signal target_name_changed(name: String)
signal pursuit_changed(state: String)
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
		"ask": "Salut, c'est Loïc. Je suis devant la laverie, comme d'hab. Tu peux me dépanner en weed ?",
		"reply": "Nickel, merci. Ta beuh est top, t'es réglo, toi. Je suis là tous les jours devant Ker Écume si t'as autre chose.",
		"talk": "Loïc : « Ça va ? Je suis là si t'as quelque chose pour moi. »",
		"hit": "Loïc : « Eh ! Ça va pas la tête ? »",
		"angry": "Loïc : « Ça suffit, je vais t'apprendre à vivre ! »",
		"knife": "",
	},
	"nora": {
		"name": "Nora",
		"place": "sur les quais de République",
		"portrait": "res://assets/portraits/nora.jpg",
		"letter": "N",
		"color": Color(0.85, 0.35, 0.55),
		"ask": "Salut, c'est Nora. On m'a dit que ta weed est bonne. Quais de République, ce soir ?",
		"reply": "Impeccable, merci, belle beuh. Je dirai à des amis que tu existes. Enfin… pas trop fort.",
		"talk": "Nora : « Je suis là, fais ton affaire. »",
		"hit": "Nora : « Hé ! Tu t'es cru où ? »",
		"angry": "Nora : « Tu te crois où, là ?! »",
		"knife": "",
	},
	"theo": {
		"name": "Théo",
		"place": "sur l'esplanade Charles-de-Gaulle",
		"portrait": "res://assets/portraits/theo.jpg",
		"letter": "T",
		"color": Color(0.3, 0.55, 0.85),
		"ask": "Théo. Esplanade Charles-de-Gaulle, près de la fontaine. Quatre unités de weed, qualité correcte, c'est pour une soirée.",
		"reply": "Livraison de beuh reçue. Pas mal. J'espère que tu n'as pas pris de photos, hein.",
		"talk": "Théo : « Vite, il y a du monde. »",
		"hit": "Théo : « Eh, tout le monde regarde ! »",
		"angry": "Théo : « Ok. Tu l'auras cherché. »",
		"knife": "",
	},
	"lena": {
		"name": "Léna",
		"place": "place Sainte-Anne",
		"portrait": "res://assets/portraits/lena.jpg",
		"letter": "L",
		"color": Color(0.9, 0.55, 0.3),
		"ask": "Léna, on m'a parlé de toi. Place Sainte-Anne, deux unités de weed, rien de compliqué.",
		"reply": "Merci, c'est exactement ce qu'on m'avait dit de toi.",
		"talk": "Léna : « Je t'attendais. »",
		"hit": "Léna : « Hé, doucement ! »",
		"angry": "Léna : « Arrête ! Ça va pas, non ?! »",
		"knife": "",
	},
	"yoann": {
		"name": "Yoann",
		"place": "sur l'esplanade Charles-de-Gaulle",
		"portrait": "res://assets/portraits/yoann.jpg",
		"letter": "Y",
		"color": Color(0.4, 0.7, 0.5),
		"ask": "Yoann. Esplanade, côté fontaine. Trois unités de weed pour ce week-end.",
		"reply": "Nickel. Je passerai le mot, promis.",
		"talk": "Yoann : « Salut, ça roule ? »",
		"hit": "Yoann : « Eh, c'est quoi ton problème ? »",
		"angry": "Yoann : « Tu veux te battre ? Vas-y ! »",
		"knife": "",
	},
	"sam": {
		"name": "Sam",
		"place": "sur les quais de République",
		"portrait": "res://assets/portraits/sam.jpg",
		"letter": "S",
		"color": Color(0.7, 0.45, 0.8),
		"ask": "Sam. Quais de République, trois unités. On m'a dit que tu étais fiable.",
		"reply": "Parfait, tu as ma confiance. À bientôt.",
		"talk": "Sam : « Pile à l'heure. »",
		"hit": "Sam : « Eh, qu'est-ce qui te prend ? »",
		"angry": "Sam : « Lâche-moi ! LÂCHE-MOI ! »",
		"knife": "",
	},
	"ruben": {
		"name": "Ruben",
		"place": "au parvis de la gare",
		"portrait": "res://assets/portraits/ruben.jpg",
		"letter": "R",
		"color": Color(0.55, 0.6, 0.3),
		"ask": "Ruben. Parvis de la gare, quatre unités de weed, qualité correcte si possible.",
		"reply": "Reçu, merci. Tu as de la clientèle qui te recommande, ça se voit.",
		"talk": "Ruben : « Alors, c'est toi ? »",
		"hit": "Ruben : « Calme-toi ! »",
		"angry": "Ruben : « Grosse erreur. »",
		"knife": "",
	},
	"malo": {
		"name": "Malo",
		"place": "au parvis de la gare",
		"portrait": "res://assets/portraits/malo.jpg",
		"letter": "M",
		"color": Color(0.3, 0.7, 0.4),
		"ask": "Bonjour. Parvis de la gare. Je commande de la weed. Je note tout, ne le prends pas mal.",
		"reply": "Weed reçue et notée. Je te laisse un avis dans mon carnet.",
		"talk": "Malo : « Un instant, je note l'heure. »",
		"hit": "Malo : « Voilà, c'est noté. Dans mon carnet. »",
		"angry": "Malo : « Ça, je le note. Et je te le fais payer. »",
		"knife": "",
	},
	"arret": {
		"name": "Numéro inconnu",
		"place": "à l'arrêt de bus",
		"portrait": "res://assets/portraits/inconnu.jpg",
		"letter": "?",
		"color": Color(0.6, 0.65, 0.75),
		"ask": "On m'a parlé de toi. Arrêt de bus, devant la gare. De la weed, viens {seul|seule}.",
		"reply": "Bien reçu. Je te recontacte quand j'aurai besoin de plus de beuh. Ne cherche pas à me rappeler.",
		"talk": "L'inconnu te dévisage sans un mot.",
		"hit": "L'inconnu recule d'un pas et te fixe, sans rien dire.",
		"angry": "L'inconnu serre les poings et fonce sur toi !",
		"knife": "",
	},
}

var inventory := Inventory.new()
var stash := Inventory.new(27)        # armoire du studio : 3 lignes de 9 cases, rien de ce qui y est rangé n'est porté
var stash_open := false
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
var map_open := false          # carte agrandie ouverte
var epilogue := false
var card_open := false
var _card_cb: Callable = Callable()
var epi := {}
var _events_timer := 0.0
var _sight_t := 0.0
const NEAR_AWARE := 2.5        # sans rien de suspect, un agent ne remarque que ce qui est tout près
var _window_zones: Array = []   # zones de rue d'où un agent voit à l'intérieur par une fenêtre dégagée
var _cop_ammo := {}               # clé de policier -> balles restantes dans le chargeur
var _rings := {}                # clé de policier -> {"root", "disc", "edge"} : cercle de vision au sol
var _yc := {}
var _arrest_cd := 0.0
var _spy_t := 0.0
var _spy_cd := 0.0
var spy_warnings := 0             # avertissements du guet par la fenêtre (agent qui regarde sans intervenir)
var _chase_on := false
var _chase_arrested := false
var _search_cop := ""
var _arrest_contract := false     # arrestation pendant un contrat risqué (colis, braquage)
var _rob := {}                     # braquage en cours : {"t", "point", "tick"}
var _arrest_plant := false
var _siren_day := 0
var dialog_open := false
var _dialog: Dictionary = {}
var _gull_count := 0
const MAX_CARE_RESTORE := 0
var _fx_trail: CPUParticles3D
var _fx_spark: CPUParticles3D
var _fx_light: OmniLight3D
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
var ko := {}                       # passant KO -> secondes avant qu'il se relève
var carried_body := ""             # passant porté sur l'épaule ("" = personne)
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
var life: StreetLife                # pilote unique des passants et des patrouilles (scripts/street_life.gd)
var gares: GaresLife                # scènes de la rue de Gares (scripts/gares_life.gd)
var quartiers: QuartiersLife        # vie des autres quartiers (scripts/quartiers_life.gd)
var sounds: WorldSounds              # sons placés dans la rue, à l'endroit de l'action (scripts/world_sounds.gd)
var high: Node                      # weed goûtée : effets, bonus, revers, yeux rouges
var voice_pitch := 1.0
var stage: Node                     # mise en scène : les personnages agissent, les dialogues ne gardent que la parole
var epi_stage: EpiStage              # l'épilogue joué dans le décor : repas, retardateur, Malo (scripts/epi_stage.gd)
var _epi_photo_tex: ImageTexture     # la photo réussie du troisième essai, vraiment prise par le téléphone
var yanis_chair: YanisChair         # l'appel remis à demain, la deuxième chaise (scripts/yanis_chair.gd)
var concert: ConcertCdg             # le concert de Charles-de-Gaulle, la sono qui lâche (scripts/concert_cdg.gd)
var malo_page: MaloPage             # la page du carnet de Malo emportée par le vent (scripts/malo_page.gd)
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
	world = Chargement.take_world()   # déjà construit par l'écran de chargement
	if world == null:
		world = WorldScript.new()
		add_child(world)
		world.build()
	else:
		add_child(world)
	_build_police_rings()
	player = PlayerScript.new()
	add_child(player)
	player.position = world.spawn
	life = StreetLife.new()
	life.name = "VieDeRue"
	add_child(life)
	life.setup(self)
	_adopt_patrols()
	sounds = WorldSounds.new()
	sounds.name = "SonsDeRue"
	add_child(sounds)
	sounds.setup(self)
	ambiance = Ambiance.new()
	ambiance.name = "Ambiance"
	add_child(ambiance)
	ambiance.setup(self)
	traffic = Traffic.new()
	traffic.name = "Circulation"
	add_child(traffic)
	traffic.setup(self)
	gares = GaresLife.new()
	gares.name = "RueDeGares"
	add_child(gares)
	gares.setup(self)
	quartiers = QuartiersLife.new()
	quartiers.name = "Quartiers"
	add_child(quartiers)
	quartiers.setup(self)
	malo_page = MaloPage.new()
	malo_page.name = "PageDeMalo"
	add_child(malo_page)
	malo_page.setup(self)
	concert = ConcertCdg.new()
	concert.name = "ConcertCdg"
	add_child(concert)
	concert.setup(self)
	yanis_chair = YanisChair.new()
	yanis_chair.name = "ChaiseDeYanis"
	add_child(yanis_chair)
	yanis_chair.setup(self)
	high = High.new()
	high.name = "Degustation"
	add_child(high)
	high.setup(self)
	stage = Stage.new()
	stage.name = "MiseEnScene"
	add_child(stage)
	stage.setup(self)
	epi_stage = EpiStage.new()
	epi_stage.name = "MiseEnSceneEpilogue"
	add_child(epi_stage)
	epi_stage.setup(self)
	ui = UIScript.new()
	add_child(ui)
	ui.setup(offers)
	ui.bind(self)
	ui.offer_accepted.connect(accept_offer)
	ui.notif_choice.connect(answer_choice)
	ui.lot_selected.connect(select_lot)
	ui.ingredient_bought.connect(buy_ingredient)
	ui.map_requested.connect(func(z: String): open_map(z))
	ui.dialog_choice.connect(choose_dialog)
	ui.fitting_action.connect(_on_fitting_action)
	ui.purchase_requested.connect(buy)
	ui.card_choice.connect(_on_card)
	ui.offer_cancelled.connect(cancel_offer)
	ui.stash_moved.connect(stash_move)
	ui.stash_closed.connect(close_stash)
	_build_fx()
	ui.replay_requested.connect(restart_slot)
	ui.menu_requested.connect(go_to_menu)
	ui.show_phone(false)
	pause_menu = PauseScript.new()
	add_child(pause_menu)
	pause_menu.setup(self)
	GameSettings.bindings_changed.connect(func(): _emit_interaction(true))
	Pad.device_changed.connect(func(_k): _emit_interaction(true))
	Pad.pad_plugged.connect(_on_pad_plugged)

	_register_metro_pois()
	_phys0 = Engine.get_physics_frames()
	var data: Dictionary = SaveManager.current_data if SaveManager.active_slot > 0 else {}
	var fresh := false
	if not data.is_empty():
		fresh = bool(data.get("fresh", false))
		_apply_save(data)
	var hd: Dictionary = data.get("hero", SaveManager.DEFAULT_HERO) if not data.is_empty() else SaveManager.DEFAULT_HERO
	set_hero(str(hd.get("kind", "h")), str(hd.get("name", "Alex")))
	if not data.is_empty() and not data.has("hero"):
		_open_creator_for_old_save.call_deferred()
	world.set_picked(picked)
	world.set_time(minutes)
	_sync_world()
	_set_mouse(not finished)
	_refresh()
	clock_changed.emit(day, minutes)
	if fresh:
		player.rotation.y = PI
		ui.toast("Un train passe derrière les murs. Ton téléphone vibre. [%s] : téléphone · [%s] : carte · [%s] : changer de vue." % [GameSettings.key_text("toggle_phone"), GameSettings.key_text("toggle_map"), GameSettings.key_text("view")], 9.0)
		GameSettings.play_sfx("phone")
	if camp.unread() > 0:
		ui.notify_message()
	_update_zone()
	_discover(zone, false)
	mission_sync()
	contract_sync()
	_missions_check.call_deferred()
	_grab_controls_after_load.call_deferred()
	SessionLog.write("debut", "jour %d, quartier %s, nouvelle partie: %s" % [day, zone, str(fresh)])
	_log_state_later.call_deferred()
	if fresh:
		save_game()   # première sauvegarde complète dès que la partie est initialisée
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			var at := AutotestScript.new()
			add_child(at)
			at.run(self, a.get_slice("=", 1))


# ---------- état, sauvegarde ----------

func _state() -> Dictionary:
	camp.refresh_quotes()
	return {
		"money": camp.money, "stock": stock, "health": health, "day": day, "finished": finished, "act": camp.act,
		"accepted": camp.accepted_key(), "demands": camp.demands, "notifs": camp.notifs, "unread": camp.unread(),
		"goal": camp.goal_remaining(), "rent_total": camp.rent_total(), "rent_due_day": camp.rent_due_day,
		"rent_status": camp.rent_status, "days_left": camp.days_left(day), "pot": camp.pot,
		"yanis_debt": camp.yanis_debt, "can_call": camp.yanis_called_day != day,
		"objective": _objective(), "goal_line": _goal_line(), "goal_target": goal_target(),
		"lots": camp.lots, "ingredients": camp.ingredients, "classic_seeds": camp.classic_seeds, "seed_shop_zone": Balance.SEED_SHOP_ZONE, "selected_lot": camp.selected_lot,
		"customers": camp.known_state(), "malo": camp.malo, "nourrices": camp.nourrices, "promises": camp.promises,
		"pending": camp.pending_choices(),
		"daily": _daily_view(), "daily_done": camp.daily_all_done(day), "missions": _missions_view(),
		"car": camp.owns_car, "crypto": camp.has_crypto, "police": int(camp.police["level"]),
		"car_price": Balance.CAR_PRICE, "phone_price": Balance.PHONE_PRICE,
		"can_buy_car": camp.can_buy("car"), "can_buy_phone": camp.can_buy("phone"),
		"police_log": camp.police["log"], "summon_day": int(camp.police["summon_day"]),
		"summon_status": str(camp.police["summon_status"]), "decisions": camp.decisions, "profile": _profile_view(),
	}


func _missions_view() -> Array:
	var out: Array = []
	for id in Missions.ORDER:
		if not camp.missions.has(id):
			continue
		var m: Dictionary = camp.missions[id]
		var steps := Missions.steps_of(id)
		var st := camp.mission_step(id)
		out.append({"id": id, "title": Missions.title_of(id), "done": m["state"] == "done", "step": int(m["step"]), "steps": steps.size(),
			"text": str(st.get("text", "")), "poi": str(st.get("poi", "")), "followed": camp.map_target == str(st.get("poi", "-"))})
	var cst := camp.contract_step()
	if not cst.is_empty():
		var cid := camp.contract_id()
		var cpoi := _contract_poi(str(cst["target"]))
		out.append({"id": "contrat", "title": Contracts.title_of(cid), "done": false, "step": int(camp.contracts["active"]["step"]),
			"steps": Contracts.steps_of(cid).size(), "text": contract_text(), "poi": cpoi, "followed": camp.map_target == cpoi,
			"caption": "Contrat · %s · %s" % [Campaign.fmt(int(camp.contracts["active"]["pay"])), Contracts.danger_text(cid)]})
	return out


func _daily_view() -> Array:
	camp.ensure_daily(day)
	var out: Array = []
	for tg in camp.daily["tasks"]:
		out.append({"text": str(tg["text"]), "done": camp.task_done(tg, day)})
	return out


func _save_state() -> Dictionary:
	return {"money": camp.money, "money_c": camp.money_c, "stock": stock, "day": day, "finished": finished}


func _sync_world() -> void:
	world.set_door(bool(camp.door["open"]))
	world.grow_visuals(int(camp.grow["bacs"]), bool(camp.grow["placard"]))
	_setup_appart()
	world.rennes.set_car(camp.car_zone if camp.owns_car else "")
	_update_cue()
	world.set_shutters(camp.shutters_open)
	world.set_curtains(camp.curtains_closed)
	world.set_windows_broken(camp.windows_broken)
	world.set_plant(camp.pot["state"] != "empty")


func _goal_line() -> String:
	# Le but : réunir de quoi partir plein Sud. Une fois la somme réunie, il reste à régler le loyer et à répondre à Yanis.
	if camp.money < Balance.DEPARTURE_GOAL:
		return "Départ : %s / %s" % [Campaign.fmt(camp.money), Campaign.fmt(Balance.DEPARTURE_GOAL)]
	return "Prêt à partir : %s" % Campaign.fmt(camp.money)


func goal_target() -> int:
	return Balance.DEPARTURE_GOAL


func _objective() -> String:
	if epilogue:
		return {"arrive": "Yanis t'attend sur le quai.", "meal": "Rejoins Yanis à la terrasse.", "beach": "Va sur la plage : le trépied de Yanis t'attend.",
			"car": "Retourne à la voiture de Yanis.", "balcony": "Va t'asseoir sur le balcon.", "end": ""}.get(str(epi.get("step", "")), "")
	if camp.last_evening(day, minutes):
		return "Dernière soirée à Rennes : règle tes promesses, vois qui tu veux, ou prends le train (quais de la gare)."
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
		var need := int(camp.demands[acc]["qty"])
		if stock < need:
			return _supply_objective("Il te manque de la weed pour %s (%d unités) : " % [o["name"], need], " Ou annule la demande dans le téléphone ([%s])." % tab)
		return "Rejoins %s, %s, et vends-lui %d unités." % [o["name"], o["place"], need]
	if camp.act >= 2 and not bool(camp.friends["ines"]["met"]):
		return "Acte 2 : va dire bonjour à Inès, sur les quais de République (métro)."
	if camp.act >= 2 and not bool(camp.friends["nino"]["met"]):
		if quartiers.nino_zone() == "cdg":
			return "Acte 2 : retrouve Nino sur l'esplanade Charles-de-Gaulle, il prépare le concert (métro)."
		return "Acte 2 : retrouve Nino, place Sainte-Anne (métro)."
	if camp.pending_choices() > 0:
		return "Une réponse est attendue dans tes messages ([%s])." % tab
	var rent := "Loyer : %s prélevés fin du jour %d, tu as de quoi." % [Campaign.fmt(camp.rent_total()), camp.rent_due_day]
	if camp.goal_remaining() > 0:
		rent = "Loyer : encore %s à réunir avant la fin du jour %d." % [Campaign.fmt(camp.goal_remaining()), camp.rent_due_day]
	if stock <= 0 and (camp.pot["state"] == "empty" or stash.count("brume") > 0):
		return _supply_objective("Plus de weed sur toi : ", " " + rent)
	# une commande passe avant les missions facultatives : vendre, c'est ce qui paie le loyer
	for k in camp.demands:
		if camp.demands[k]["state"] == "new" and stock > 0:
			return "Ouvre ton téléphone ([%s]) et accepte une demande. %s" % [tab, rent]
	# mission de découverte en cours : même consigne que la carte et le téléphone
	var mst := camp.mission_step(camp.mission_active())
	if not mst.is_empty():
		return "Mission : %s" % mst["text"]
	if not camp.contract_step().is_empty():
		return "Contrat : %s" % contract_text()
	camp.ensure_daily(day)
	var dp: Array = camp.daily_progress(day)
	var nxt: Dictionary = camp.daily_next(day)
	if nxt.is_empty():
		return "Plus rien à faire aujourd'hui : va te coucher ([%s] sur le lit du studio). %s" % [use, rent]
	var task := str(nxt["text"])
	if str(nxt["id"]) == "harvest" and not camp.pot_ready(now):
		# prête plus tard dans la journée : on dit quand, pas « récolte » tout de suite
		var at := int(fposmod(float(camp.pot["ready_at"]), 1440.0))
		task = "La plante du studio sera prête à %02d:%02d : récolte-la à ce moment-là (tu peux attendre sur le lit)" % [at / 60, at % 60]
	elif str(nxt["id"]) == "harvest" and inventory.room("brume") < int(camp.pot.get("yield", 0)):
		task += " (sac presque plein : range de la weed dans l'armoire du studio)"
	return "%s  (pistes du jour : %d/%d). %s" % [task, dp[0], dp[1], rent]


# ---------- toujours une solution : la prochaine action faisable pour avoir de la weed ----------

var _seed_target_auto := false      # repère posé par le jeu (graineterie, puis studio pour replanter)


func seeds_affordable() -> bool:
	# Une graine classique et le métro aller-retour jusqu'à la graineterie, sans passer sous le découvert autorisé.
	var shop := str(Balance.SEED_SHOP_ZONE)
	var legs := Transit.route(shop, "gares").size()
	if zone != shop:
		legs += Transit.route(zone, shop).size()
	var cost := Variants.SEED_CLASSIC + legs * Transit.FARE_METRO
	return camp.money_c - cost * 100 >= Balance.OVERDRAFT_LIMIT_CENTS


func _no_supply() -> bool:
	# Ni weed (sac, armoire), ni plante en cours, ni graine.
	return stock <= 0 and stash.count("brume") <= 0 and camp.pot["state"] == "empty" and not camp.has_any_seed()


func supply_dead_end() -> bool:
	return _no_supply() and not seeds_affordable()


func _supply_objective(prefix: String, suffix := "") -> String:
	# La première action faisable, dans l'ordre : armoire, récolte, attente, replanter, acheter des graines ; sinon l'impasse.
	var use := GameSettings.key_text("interact")
	var now := Campaign.abs_time(day, minutes)
	var kept := stash.count("brume")
	if kept > 0:
		return prefix + "il t'en reste %d dans l'armoire du studio ([%s] devant l'armoire)." % [kept, use] + suffix
	if camp.pot_ready(now):
		return prefix + "récolte d'abord la plante du studio ([%s])." % use + suffix
	if camp.pot["state"] == "growing":
		var left := int(ceil(float(camp.pot["ready_at"]) - now))
		return prefix + "la plante sera prête dans %d h %02d. Attends sur le lit du studio (se reposer)." % [left / 60, left % 60] + suffix
	if camp.has_any_seed():
		return prefix + "replante le bac du studio ([%s])." % use + suffix
	if seeds_affordable():
		return prefix + "plus de graines. Achètes-en à la Graineterie des Quais (%s, métro ligne a), puis replante le bac du studio." % seed_shop_zone_name() + suffix
	if stock > 0:
		# une vente trop grosse pour ce qui reste : on ne peut plus en refaire, mais on peut encore vendre ce qu'on a
		return prefix + "impossible d'en refaire (plus de graines, et ton découvert ne permet plus d'en acheter). Annule la demande dans le téléphone et vends tes %d unités à quelqu'un d'autre." % stock
	return "Impasse : plus de weed, plus de graines, et ton découvert ne permet plus d'acheter une graine ni de payer le métro. La partie ne peut plus avancer."


func _update_seed_target() -> void:
	# Plus de graines : le repère se pose sur la graineterie, puis sur le studio une fois la graine achetée.
	# Il ne remplace jamais une mission ni un repère choisi par le joueur.
	var want := ""
	var acc := camp.accepted_key()
	var short := stock <= 0 or (acc != "" and stock < int(camp.demands[acc]["qty"]))
	if camp.mission_active() == "" and short and stash.count("brume") <= 0 and camp.pot["state"] == "empty":
		if not camp.has_any_seed() and seeds_affordable():
			want = "graineterie"
		elif camp.has_any_seed() and _seed_target_auto:
			want = "studio"
	if want != "":
		if camp.map_target == "" or (_seed_target_auto and camp.map_target in ["graineterie", "studio"]):
			if camp.map_target != want:
				camp.map_target = want
				_route_t = -1.0
			_seed_target_auto = true
	elif _seed_target_auto:
		if camp.map_target in ["graineterie", "studio"]:
			camp.map_target = ""
			_route_t = -1.0
		_seed_target_auto = false


func _refresh() -> void:
	camp.reconcile(inventory.count("brume"), day)
	_update_seed_target()
	if not epilogue and camp.departure_ready(day):
		camp.offer_departure(day)
		ui.notify_message()
		ui.toast("Yanis t'a écrit : il te propose une date pour venir dans le Sud.", 7.0)
	_update_cue()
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
	_sync_referrals()
	player.apply_outfit(camp.wardrobe_worn)
	if d.has("inventory") and typeof(d["inventory"]) == TYPE_ARRAY:
		inventory.from_array(d["inventory"], int(d.get("selected", 0)))
	else:
		inventory.clear()
	if d.has("stash") and typeof(d["stash"]) == TYPE_ARRAY:
		stash.from_array(d["stash"])
	else:
		stash.clear()                # ancienne sauvegarde : armoire vide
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
	malo_page.on_load()              # les scènes uniques en cours s'arrêtent ; leur état vient de la sauvegarde
	concert.on_load()
	yanis_chair.on_load()
	day = maxi(1, int(d.get("day", 1)))
	minutes = fposmod(float(d.get("minutes", START_MINUTES)), 1440.0)
	camp.ensure_daily(day)
	playtime = float(d.get("playtime", 0.0))
	var p: Dictionary = d.get("player", {})
	var pos: Array = p.get("pos", [])
	if pos.size() == 3:
		var v := Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		if v.is_finite() and world.zone_id_at(v) != "":
			player.position = v
			player.rotation.y = float(p.get("yaw", 0.0))
			player.set_pitch(float(p.get("pitch", 0.0)))
			_validate_player_position.call_deferred()
	if not camp.debt_end.is_empty():
		# partie terminée par la dette : on rouvre directement son bilan
		finished = true
		_show_debt_bilan.call_deferred()


# ---------- position valide du joueur (chargement, arrivée) ----------

func _spot_ok(p: Vector3) -> bool:
	# La capsule du joueur posée en p ne touche rien et un sol existe juste dessous (même niveau).
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.92, 0))
	q.collision_mask = 3
	q.exclude = [player.get_rid()]
	if not space.intersect_shape(q, 1).is_empty():
		return false
	var rq := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p + Vector3(0, -1.0, 0), 1, [player.get_rid()])
	var hit := space.intersect_ray(rq)
	return not hit.is_empty() and absf(float(hit["position"].y) - p.y) < 0.4


func find_free_position(v: Vector3) -> Vector3:
	# Position libre la plus proche de v dans le même quartier et au même niveau ; à défaut, le point d'arrivée du quartier.
	if _spot_ok(v):
		return v
	var zid := Transit.zone_at(v)
	for r in [0.4, 0.8, 1.2, 1.6, 2.0, 2.6, 3.2, 4.0, 5.0, 6.0]:
		for i in range(16):
			var a := TAU * float(i) / 16.0
			var c := v + Vector3(cos(a) * r, 0.0, sin(a) * r)
			if Transit.zone_at(c) == zid and _spot_ok(c):
				return c
	if zid != "" and Transit.ZONES.has(zid):
		return (Transit.ZONES[zid]["origin"] as Vector3) + (Transit.ZONES[zid]["arrive"] as Vector3)
	return world.spawn


func _validate_player_position() -> void:
	# Après un chargement : si la position sauvegardée est maintenant dans un obstacle, on cherche un point libre proche.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var v := player.global_position
	var f := find_free_position(v)
	if f.distance_to(v) > 0.01:
		player.global_position = f
		player.velocity = Vector3.ZERO


func save_game() -> String:
	# Retourne "" si la sauvegarde a réussi, sinon un message d'erreur.
	if epilogue:
		return "Sauvegarde désactivée pendant l'épilogue : ta partie d'avant le départ est conservée."
	if SaveManager.active_slot < 1:
		return "Aucun emplacement de sauvegarde actif pour cette partie."
	var d: Dictionary = SaveManager.current_data.duplicate(true)
	if not creating_hero:
		d["hero"] = {"kind": hero_kind, "name": hero_name}    # apparence et prénom de cette partie
	d["state"] = _save_state()
	d["camp"] = camp.to_dict()
	d["inventory"] = inventory.to_array()
	d["stash"] = stash.to_array()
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
	Chargement.go(get_tree(), "res://scenes/main.tscn")


func go_to_menu() -> void:
	get_tree().paused = false
	SaveManager.active_slot = 0
	Chargement.go(get_tree(), MENU_SCENE)


# ---------- entrées ----------

var mouse_capture_events := 0
var _ui_mouse_pos := Vector2.ZERO
var _ui_mouse_saved := false


func _set_mouse(captured: bool) -> void:
	# Aucun changement de mode inutile (chaque bascule recentre le curseur) ; la position libre est mémorisée et rendue.
	if captured and not mouse_captured:
		mouse_capture_events += 1      # chaque recapture recentre le curseur : le test des dialogues les compte
	mouse_captured = captured
	var want := Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode == want:
		return
	if captured:
		_ui_mouse_pos = get_viewport().get_mouse_position()
		_ui_mouse_saved = true
		Input.mouse_mode = want
	else:
		Input.mouse_mode = want
		if _ui_mouse_saved and DisplayServer.get_name() != "headless":
			Input.warp_mouse(_ui_mouse_pos)


func _menus_open() -> bool:
	# un écran ou une séquence qui garde la main : le joueur ne bouge pas derrière
	return creating_hero or fitting_open or finished or phone_open or pause_open or busy or metro_open or dialog_open or card_open or map_open or stash_open


func _state_line() -> String:
	return "controles=%s souris_jeu=%s souris_reelle=%d pause_arbre=%s menus=%s" % [str(player.controls_enabled), str(mouse_captured), int(Input.mouse_mode), str(get_tree().paused), str(_menus_open())]


func _log_state_later() -> void:
	# Cliché de l'état du jeu 1 s, 4 s et 10 s après le démarrage : sert à comprendre un blocage au lancement.
	for wait in [1.0, 3.0, 6.0]:
		await get_tree().create_timer(wait).timeout
		if not is_inside_tree():
			return
		SessionLog.write("etat", _state_line())


func _mouse_lost() -> bool:
	# Le jeu se croit en capture, mais le système a repris la souris (fenêtre pas encore au premier plan après le chargement).
	return mouse_captured and DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	# Retour au premier plan : si rien n'est ouvert, on reprend la souris sans passer par Échap.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SessionLog.write("fin", "jour %d, quartier %s, temps de jeu %d s" % [day, zone, int(playtime)])
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and player != null and not _menus_open():
		player.controls_enabled = true
		_set_mouse(true)


func _grab_controls_after_load() -> void:
	# Après l'écran de chargement, la capture de la souris posée dans _ready peut être ignorée par le système :
	# on la reprend une fois la scène affichée, pour ne pas devoir passer par Échap.
	for _i in 3:
		await get_tree().process_frame
	if is_inside_tree() and not _menus_open():
		player.controls_enabled = true
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			mouse_captured = false
		_set_mouse(true)


func _release_controls() -> void:
	# Rend la main au joueur (déplacements, regard, curseur capturé) seulement quand plus rien n'est affiché
	# par-dessus le jeu : fermer la pause ou le téléphone au-dessus d'un autre menu laisse ce menu aux commandes.
	var free := not _menus_open()
	player.controls_enabled = free
	if free:
		_set_mouse(true)


func _can_act() -> bool:
	return not _menus_open()          # même liste que le retour de la main : rien d'ouvert, rien en cours


func _input(event: InputEvent) -> void:
	if finished or creating_hero:
		return
	if event.is_action_pressed("toggle_phone"):
		if not event.is_echo():
			toggle_phone()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_map") or event.is_action_pressed("map_full"):
		# Tab (croix haut) : minicarte affichée / masquée ; M (croix bas) : carte agrandie. Ailleurs (téléphone, menus) :
		# l'événement continue (la croix y sert à naviguer).
		if event.is_echo():
			return
		if map_open:
			close_map_full()
			get_viewport().set_input_as_handled()
		elif _can_act():
			if event.is_action_pressed("toggle_map"):
				toggle_map()
			else:
				open_map_full(camp.map_target)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		if not event.is_echo():
			if stash_open:
				close_stash()             # E referme l'armoire
			else:
				interact()
	elif event.is_action_pressed("view"):
		if not event.is_echo() and _can_act():
			change_view()
	elif event.is_action_pressed("pause"):
		# Menu / Options de la manette : ferme ce qui est ouvert, sinon ouvre la pause
		if not event.is_echo() and not busy and not pause_open:
			if fitting_open and not dialog_open:
				fitting_cancel()
			elif dialog_open and bool(_dialog.get("cancel", true)):
				_close_dialog()
			elif stash_open:
				close_stash()
			elif map_open:
				close_map_full()
			elif metro_open:
				close_metro()
			elif phone_open:
				toggle_phone()
			elif not dialog_open:
				open_pause()
	elif event is InputEventJoypadButton and event.pressed and event.is_action_pressed("attack"):
		if _can_act():
			attack()                      # « Frapper » réattribué à un bouton
	elif event is InputEventJoypadMotion and event.is_action("attack"):
		# Gâchette (RT par défaut) : c'est un axe, pas un bouton. Un coup à chaque enfoncement, pas en continu.
		var down: bool = event.is_action_pressed("attack")
		if down and not _attack_pad_down and _can_act():
			attack()
		_attack_pad_down = down
	elif event.is_action_pressed("slot_prev") or event.is_action_pressed("slot_next"):
		if not event.is_echo() and _can_act():
			cycle_slot(-1 if event.is_action_pressed("slot_prev") else 1)
	elif event.is_action_pressed("ui_cancel"):
		if not event.is_echo() and not busy:
			if fitting_open and not dialog_open:
				fitting_cancel()
			elif dialog_open:
				if bool(_dialog.get("cancel", true)):
					_close_dialog()
			elif stash_open:
				close_stash()
			elif map_open:
				close_map_full()
			elif metro_open:
				close_metro()
			elif phone_open:
				toggle_phone()           # 1er appui : on ferme le téléphone
			elif not (event is InputEventJoypadButton):
				open_pause()             # à la manette, B ne met pas en pause (il sert à s'accroupir) : c'est Menu
	elif event is InputEventKey and event.pressed and not event.echo:
		var pk: int = event.physical_keycode
		if pk >= KEY_1 and pk <= KEY_9 and _can_act():
			select_slot(pk - KEY_1)      # touches physiques : fonctionne aussi en AZERTY
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if _can_act():
				cycle_slot(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_captured and _mouse_lost() and _can_act():
				_set_mouse(true)              # souris reprise par le système : ce clic la rend au jeu, il ne frappe pas
			elif mouse_captured and _can_act():
				attack()
			elif not phone_open and not pause_open and not mouse_captured and not busy and not dialog_open and not metro_open and not card_open and not stash_open:
				_set_mouse(true)


# ---------- armoire du studio ----------

func open_stash() -> bool:
	if not _can_act():
		return false
	stash_open = true
	player.controls_enabled = false
	_set_mouse(false)
	ui.show_stash(stash.to_array(), inventory.to_array())
	GameSettings.play_sfx("click")
	return true


func close_stash() -> void:
	if not stash_open:
		return
	stash_open = false
	ui.hide_stash()
	_release_controls()


func stash_move(from_bag: bool, i: int, whole: bool) -> int:
	# Déplace la pile de la case i (ou une seule unité) du sac vers l'armoire, ou l'inverse. Retourne la quantité déplacée.
	# La weed emporte ses lots (variété, qualité) : rien ne se perd ni ne se duplique.
	if not stash_open:
		return 0
	var src = inventory if from_bag else stash
	var dst = stash if from_bag else inventory
	if i < 0 or i >= src.slots.size() or src.is_empty(i):
		return 0
	var id := str(src.slots[i]["id"])
	var n := mini(int(src.slots[i]["qty"]) if whole else 1, int(dst.room(id)))
	if n <= 0:
		ui.stash_notice("L'armoire est pleine." if from_bag else "Ton sac est plein.")
		GameSettings.play_sfx("nope")
		return 0
	var hands_empty := inventory.selected_id() == ""
	if id == "brume":
		camp.reconcile(inventory.count("brume"), day)
		if from_bag:
			camp.stash_put(camp.take(n, -1))
		else:
			camp.give_back(camp.stash_take(n), day)
	src.take_at(i, n)
	dst.add(id, n)
	if not from_bag and hands_empty and inventory.selected_id() == "brume":
		for k in range(Inventory.SIZE):      # la weed reprise va dans le sac, pas dans la main
			if inventory.is_empty(k):
				inventory.select(k)
				break
	_emit_inventory()
	_refresh()
	ui.refresh_stash(stash.to_array(), inventory.to_array())
	ui.stash_notice("")
	GameSettings.play_sfx("click")
	return n


func open_pause() -> void:
	if pause_open or finished or busy:
		return
	Pad.stop_rumble()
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
	_release_controls()
	ui.set_overlay(phone_open, false)


func toggle_phone() -> void:
	if finished or pause_open or busy:
		return
	if not phone_open and (dialog_open or card_open or metro_open or map_open or fitting_open or creating_hero or stash_open):
		return                     # le téléphone ne s'ouvre pas par-dessus une conversation, un récit, le métro ou la carte
	if phone_open:
		phone_open = false
		ui.show_phone(false)
		_release_controls()
		_missions_check.call_deferred()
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
	if camp.accept(id, Campaign.abs_time(day, minutes)):
		GameSettings.play_sfx("click")
		_refresh()


func buy(id: String) -> void:
	if not camp.can_buy(id):
		ui.toast("Achat impossible (acte 3 requis ou déjà acheté).", 3.5)
		GameSettings.play_sfx("nope")
		_refresh()
		return
	var price: int = Balance.CAR_PRICE if id == "car" else Balance.PHONE_PRICE
	confirm_purchase("Achat", "Voiture" if id == "car" else "Téléphone chiffré", price, func(): _buy_now(id))


func _buy_now(id: String) -> void:
	var before := camp.money
	if camp.buy(id, zone):
		_money_event(before)
		if id == "car":
			ui.toast("Tu as une voiture, garée près de la gare. Elle reste là où tu la laisses : monte dedans pour circuler (essence %s)." % Campaign.fmt(Balance.CAR_FUEL), 8.0)
		else:
			ui.toast("Téléphone chiffré acheté : onglet Tableau (commandes, conversations et alertes regroupées).", 7.0)
		GameSettings.play_sfx("sale")
		_sync_world()
	else:
		ui.toast("Achat impossible (acte 3 requis, déjà acheté ou pas assez d'argent).", 3.5)
		GameSettings.play_sfx("nope")
	_refresh()


func open_car(z: String) -> bool:
	if not _can_act() or not camp.owns_car or camp.car_zone != z:
		return false
	metro_options = Transit.car_options(z, Balance.CAR_FUEL, Balance.CAR_MINUTES)
	metro_open = true
	player.controls_enabled = false
	_set_mouse(false)
	ui.show_metro(z, metro_options, "Voiture — garée ici (%s)" % Transit.station_name(z))
	GameSettings.play_sfx("click")
	return true


func _update_cue() -> void:
	var cz: String = camp.police_cue(day)
	world.rennes.set_van(cz)
	if cz != "" and zone == cz and _siren_day != day:
		_siren_day = day
		GameSettings.play_sfx("siren")
		ui.toast("Des gyrophares et une sirène, tout près d'ici. Mieux vaut rester discret.", 6.0)


func _check_events() -> void:
	# Événements scénarisés qui se déclenchent quand le joueur est libre de ses mouvements.
	if not _can_act():
		return
	if zone == "republique" and int(camp.police["level"]) == 2 and camp.police["control_pending"] and not camp.police["control_done"]:
		stage.approach("police_1", 2.4, 1.5)
		stage.approach("police_2", 2.0, 2.4)
		stage.onlookers(player.global_position, 14.0, 8.0)
		open_dialog("Contrôle de police", "« Contrôle d'identité. Vous avez quelque chose sur vous ? »",
			[{"label": "Présenter tes papiers calmement.", "do": "police_ctrl:calm"}, {"label": "Dire que tu n'as rien du tout.", "do": "police_ctrl:lie"}], false)
		return
	if zone == "gares" and camp.malo_return_pending(day):
		var cost := camp.malo_return_cost()
		stage.approach("malo", 1.3, 1.6, 14.0)
		stage.gesture("malo", "g_notebook")
		open_dialog("Malo", "« Je connais ton quartier, ta voiture, ton téléphone. Tu as de plus en plus à perdre, tu sais. Alors réglons ça. »",
			[{"label": "Te payer %s pour en finir." % Campaign.fmt(cost), "do": "malo_ret:pay"},
				{"label": "Te redire que je suis désolé.", "do": "malo_ret:sorry"},
				{"label": "Tu ne me fais pas peur.", "do": "malo_ret:defy"},
				{"label": "(Passer ton chemin.)", "do": "malo_ret:walk"}], false)


func cancel_offer(id: String) -> void:
	if camp.cancel(id):
		GameSettings.play_sfx("click")
		ui.toast("Demande annulée : tu peux en accepter une autre.", 3.5)
		_refresh()


func select_lot(id: int) -> void:
	camp.selected_lot = 0 if camp.selected_lot == id else id
	_refresh()


func buy_ingredient(id: String) -> void:
	var cost: int = Variants.INGREDIENTS[id]["cost"]
	confirm_purchase("Graines", "Graines : %s" % Variants.INGREDIENTS[id]["name"], cost, func(): _buy_ingredient_now(id))


func _buy_ingredient_now(id: String) -> void:
	var before := camp.money
	if camp.buy_ingredient(id):
		camp.daily_flags["seeds"] = day
		money_changed.emit(camp.money, camp.money - before)
		ui.toast("Tu commandes : %s (−%s)." % [Variants.INGREDIENTS[id]["name"], Campaign.fmt(before - camp.money)], 3.5)
		GameSettings.play_sfx("click")
	else:
		ui.toast("Pas assez d'argent.", 2.5)
		GameSettings.play_sfx("nope")
	_refresh()


func read_notif(id: String) -> void:
	camp.read_notif(id)
	_refresh()


func call_yanis() -> void:
	# Appel à Yanis, le meilleur ami d'enfance : une vraie conversation à lire, avec des réponses à choisir.
	if dialog_open or card_open:
		return
	if yanis_chair.intercept_call():
		return                       # le rappel promis la veille du loyer, ou celui qui suit son vocal
	if camp.yanis_called_day == day:
		ui.toast("Tu as déjà parlé à Yanis aujourd'hui.", 3.0)
		return
	camp.yanis_called_day = day
	if phone_open:
		toggle_phone()
	GameSettings.play_sfx("phone")
	var sc := YanisCalls.scene(camp.yanis_calls, camp.money, camp.yanis_friendship, camp.memories)
	var rx := YanisCalls.reaction({"dette": str(camp.opening["dette"]), "heat": camp.heat_of("gares"), "money": camp.money}, camp.daily_flags)
	if not rx.is_empty():
		camp.daily_flags["yr_%s" % str(rx["key"])] = 1
		(sc["steps"] as Array).push_front(rx["step"])
	_yc = {"scene": sc, "step": 0, "log": [], "index": camp.yanis_calls}
	if camp.promise_open("yanis_rappel"):
		camp.keep_promise("yanis_rappel")
		camp.yanis_friendship += 1
		_yc["log"].append("Yanis : « Tu as rappelé comme promis. Ça compte, tu sais. »")
		camp.decide("yanis_promise_kept", day, "Tu as rappelé Yanis comme promis.")
		open_dialog("Yanis · appel", "« Tu as rappelé comme promis. Ça compte, tu sais. Plus que tu ne le crois. »", [{"label": "Continuer", "do": "yc:next"}], false)
		return
	_yc_show()


func _yc_show() -> void:
	var steps: Array = _yc["scene"]["steps"]
	var i: int = int(_yc["step"])
	if i >= steps.size():
		_yc_end()
		return
	var st: Dictionary = steps[i]
	var ch: Array = []
	for k in range(st["choices"].size()):
		ch.append({"label": str(st["choices"][k]["label"]), "do": "yc:pick:%d" % k})
	_yc["log"].append("Yanis : « %s »" % st["y"])
	GameSettings.play_sfx("message")
	open_dialog("Yanis · appel", "« %s »" % _gull(str(st["y"])), ch, false)


func _yc_pick(k: int) -> void:
	var st: Dictionary = _yc["scene"]["steps"][int(_yc["step"])]
	var c: Dictionary = st["choices"][k]
	camp.yanis_friendship += int(c["f"])
	_yc["log"].append("Toi : « %s »" % c["label"])
	_yc["log"].append("Yanis : « %s »" % c["reply"])
	_yc["step"] = int(_yc["step"]) + 1
	GameSettings.play_sfx("click")
	open_dialog("Yanis · appel", "Toi : « %s »\n\nYanis : « %s »" % [c["label"], _gull(str(c["reply"]))], [{"label": "Continuer", "do": "yc:next"}], false)


func _yc_end() -> void:
	var idx: int = int(_yc["index"])
	camp.yanis_friendship += 1
	var memo: String = str(_yc["scene"].get("memory", ""))
	if memo != "":
		camp.memories.append(memo)
	camp.yanis_calls += 1
	if camp.yanis_calls == 3:
		camp.add_promise("yanis_rappel", "yanis", day + 3, "Rappeler Yanis dans 3 jours")
	# la conversation reste lisible dans les messages
	camp.add_notif("appel_%d_%d" % [day, idx], "Yanis", "Appel avec Yanis", "Appel du jour %d.\n%s" % [day, "\n".join(_yc["log"])])
	camp.read_notif("appel_%d_%d" % [day, idx])
	GameSettings.play_sfx("message")
	ui.toast("Tu raccroches. Yanis est toujours là, même à huit cents kilomètres.", 5.0)
	_yc = {}
	_refresh()
	if camp.can_confide() and not bool(camp.departure["told"]):
		open_dialog("Yanis · appel", "« Ta voix… Qu'est-ce qui se passe ? Dis-moi tout, je ne te laisse pas {seul|seule} avec ça. »",
			[{"label": "Lui montrer le dernier message de Malo.", "do": "confide_yes"}, {"label": "Ne rien dire.", "do": "confide_no"}], false)


func _update_zone() -> void:
	var z: String = world.zone_id_at(player.global_position)
	if z != "" and z != zone:
		zone = z
		SessionLog.write("quartier", "%s (jour %d, %02d:%02d)" % [z, day, int(minutes) / 60, int(minutes) % 60])
		if camp.rep_of(z) != 0:
			ui.toast("%s : %s." % [Transit.station_name(z), Campaign.rep_label(camp.rep_of(z))], 4.0)
		world.set_zone(z)
		_update_cue()
		zone_changed.emit(z, Transit.station_name(z))
		_discover(z, true)
	elif z != "" and world.zone != z:
		world.set_zone(z)
	if z != "" and not camp.visited_today.has(z):
		camp.visited_today.append(z)


func open_metro(station: String) -> bool:
	if not _can_act() or not Transit.ZONES.has(station):
		return false
	metro_station = station
	metro_options = Transit.options(station)
	metro_open = true
	player.controls_enabled = false
	_set_mouse(false)
	ui.show_metro(station, metro_options, "", _recommended_ride(metro_options))
	GameSettings.play_sfx("click")
	return true


func close_metro() -> void:
	if not metro_open:
		return
	metro_open = false
	ui.hide_metro()
	if not busy:
		_release_controls()


func _add_minutes(m: float) -> void:
	camp.needs_tick(m)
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
	if str(opt["mode"]) == "car":
		var pk: Vector3 = Transit.PARKING[dest]
		player.global_position = (z["origin"] as Vector3) + Vector3(pk.x, 0.05, pk.z + 1.9)
		player.rotation.y = 0.0
		camp.car_zone = dest
		world.rennes.set_car(dest)
	else:
		player.global_position = (z["origin"] as Vector3) + (z["arrive"] as Vector3)
		player.rotation.y = float(z["yaw"])
	player.velocity = Vector3.ZERO
	player.set_pitch(0.0)
	_update_zone()
	_refresh()
	await ui.fade_to(0.0, 0.45)
	busy = false
	_release_controls()
	rode.emit(dest)
	return true


func _on_pad_plugged(pad_name: String, connected: bool, was_active := false) -> void:
	if finished:
		return
	if connected:
		ui.toast("Manette connectée : %s." % pad_name, 3.5)
	else:
		ui.toast("Manette déconnectée : %s. Rebranche-la ou joue au clavier." % pad_name, 5.0)
		if was_active and not pause_open and not busy:
			open_pause()               # on ne laisse pas le jeu tourner sans commandes


func _sync_referrals() -> void:
	# les clients recommandés apparaissent dans leur quartier dès que leur contact est connu
	if world == null:
		return
	for k in camp.contacts:
		world.ensure_referral(str(k))


func _advance_day() -> void:
	# Nouveau jour : échéances (loyer), nouvelles demandes. Jamais appliqué deux fois pour un même jour.
	malo_page.end_of_day()           # la page encore en poche à minuit est gardée
	yanis_chair.end_of_day()         # pas rappelé Yanis avant minuit : son vocal attend au réveil
	day += 1
	var before := camp.money
	SessionLog.write("jour", "jour %d, argent %d" % [day, camp.money])
	var ev := camp.new_day(day)
	if not camp.grow["couriers"].is_empty():
		camp.reconcile(inventory.count("brume"), day)
		camp.couriers_deliver(day, Campaign.abs_time(day, 480.0), ev)     # les livreurs passent le matin
		_sync_stock()
	_sync_referrals()
	mission_sync()
	_contracts_new_day()
	contract_sync()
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

const LOS_TOLERANCE := 0.5      # le rayon s'arrête 50 cm avant la cible (sa propre surface ne la cache pas)
const HYSTERESIS_DOT := 0.03    # un élément déjà visé le reste un peu plus longtemps (pas de clignotement au bord)
var _prev_target := ""
var _target_name := ""
var _attack_pad_down := false
var attack_count := 0
var _prev_thing := ""


func line_of_sight(point: Vector3, origin := Vector3.INF) -> bool:
	# Vrai s'il n'y a aucun obstacle plein (mur, porte fermée, vitre, personne) entre l'œil du joueur et le point visé.
	# Les mains, le téléphone et les objets tenus n'ont pas de collision : ils ne gênent jamais.
	if origin == Vector3.INF:
		origin = player.look_origin()
	var to := point - origin
	var d := to.length()
	if d <= LOS_TOLERANCE + 0.05:
		return true
	var end := origin + to.normalized() * (d - LOS_TOLERANCE)
	var q := PhysicsRayQueryParameters3D.create(origin, end, 1, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _look_target(max_dist := INTERACT_DIST, customers_only := false) -> String:
	# Personnage à portée, dans l'axe du regard et réellement visible (calculé depuis la tête, quelle que soit la vue).
	var origin: Vector3 = player.look_origin()
	var fwd: Vector3 = player.look_dir()
	var found: Array = []
	for key in world.actor_keys():
		if customers_only and not offers.has(key):
			continue
		var a: Node3D = world.actor(key)
		if a == null or not a.is_visible_in_tree():
			continue
		var p: Vector3 = a.global_position + Vector3(0, 1.2, 0)
		var to: Vector3 = p - origin
		if Vector2(to.x, to.z).length() > max_dist:
			continue
		var dot: float = fwd.dot(to.normalized())
		var sticky: bool = (key == _prev_target)
		if dot > 0.9 - (HYSTERESIS_DOT if sticky else 0.0):
			found.append([dot + (HYSTERESIS_DOT if sticky else 0.0), key, p])
	found.sort_custom(func(x, y): return x[0] > y[0])
	for f in found:
		if line_of_sight(f[2], origin):
			_prev_target = f[1]
			return f[1]
	_prev_target = ""
	return ""


func _look_thing(max_dist := INTERACT_DIST) -> Dictionary:
	# Ce que le joueur vise : {"type": "npc" | "pickup" | "bed", "id": ...} ou {} si rien. Obstacle plein entre les deux : rien.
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
		if str(eid).begins_with("foule_") or not world.rennes.extras[eid].is_visible_in_tree():
			continue
		cands.append(["extra", eid, world.rennes.extras[eid].global_position + Vector3(0, 1.2, 0), 0.9])
	for sid in world.spots:
		cands.append(["spot", sid, world.spots[sid]["point"], float(world.spots[sid]["dot"])])
	var found: Array = []
	for c in cands:
		var to: Vector3 = c[2] - origin
		if Vector2(to.x, to.z).length() > max_dist:
			continue
		var dot: float = fwd.dot(to.normalized())
		var sticky: bool = (str(c[0]) + ":" + str(c[1]) == _prev_thing)
		if dot > float(c[3]) - (HYSTERESIS_DOT if sticky else 0.0):
			found.append([dot + (HYSTERESIS_DOT if sticky else 0.0), c])
	found.sort_custom(func(x, y): return x[0] > y[0])
	for f in found:
		var c: Array = f[1]
		if line_of_sight(c[2], origin):
			_prev_thing = str(c[0]) + ":" + str(c[1])
			return {"type": c[0], "id": c[1]}
	_prev_thing = ""
	return {}


func _is_night() -> bool:
	var h := minutes / 60.0
	return h >= 20.0 or h < 6.0


# ---------- actions ----------

func _roll(p: float) -> bool:
	if not debug_rolls.is_empty():
		return bool(debug_rolls.pop_front())
	return rng.randf() < p


func _lines(k: String) -> Dictionary:
	if offers.has(k):
		return offers[k]
	var base := "foule" if k.begins_with("foule_") else ("police" if k.begins_with("police") else k)
	return EXTRA_LINES.get(base, EXTRA_LINES["foule"])


func attack() -> String:
	# Clic gauche : coup de poing sur n'importe qui. Retourne "hit" ou "miss".
	if not _can_act():
		return ""
	attack_count += 1
	player.punch()
	var k := _look_target(HIT_DIST)
	if k == "":
		return "miss"
	if ko.has(k):
		return "miss"                      # déjà au sol
	hits[k] = int(hits.get(k, 0)) + 1
	world.hit_npc(k, player.global_position)
	GameSettings.play_sfx("hit")
	if koable(k) and int(hits[k]) >= KO_HITS:
		_knock_out(k)
		return "ko"
	var L: Dictionary = _lines(k)
	if epilogue and (k == "yanis" or k == "mtp_malo"):
		ui.toast("Yanis : « Hé ! Pas aujourd'hui, s'il te plaît. »", 3.0)
		return "hit"
	var cop := k.begins_with("police")
	var angry := true if cop else _roll(ANGER_CHANCE)
	var armed := false if cop else _roll(KNIFE_CHANCE)
	if armed:
		angry = true
	if cop:
		camp.police["assaults"] = int(camp.police["assaults"]) + 1
		camp.add_heat(zone, Balance.HEAT_HIT_COP)
		if not camp.has_decision("hit_police"):
			camp.decide("hit_police", day, "Tu as frappé un policier : il veut t'arrêter.")
		if not npc_ai.has(k):
			ui.toast(str(L["angry"]), 3.5)
			GameSettings.play_sfx("nope")
	elif armed:
		if str(L["knife"]) != "":
			ui.toast(str(L["knife"]), 3.5)
		GameSettings.play_sfx("nope")
	elif angry and not npc_ai.has(k):
		ui.toast(str(L["angry"]), 3.5)
		GameSettings.play_sfx("nope")
	else:
		ui.toast(_gull(str(L["hit"])), 3.0)
	if k == "ines" or k == "nino":
		var f: Dictionary = camp.friends[k]
		f["locked_until"] = day + 2
		if k == "ines":
			f["trust"] = maxi(0, int(f["trust"]) - 1)
		if not camp.has_decision("hit_" + k):
			camp.decide("hit_" + k, day, "Tu as frappé %s." % ("Inès" if k == "ines" else "Nino"))
	if angry:
		if cop:
			_anger(k, false, false, true)      # hors scène, un agent frappé t'arrête : pas de tir
		else:
			_anger(k, armed)
	return "hit"


# ---------- coups : un passant finit KO, on peut le porter ----------

func search_chance() -> float:
	# Plus le quartier est chaud, plus un agent à qui tu parles avec de la weed sur toi te fouille.
	return clampf(lerpf(Balance.SEARCH_CHANCE_MIN, Balance.SEARCH_CHANCE_MAX, camp.heat_of(zone) / 100.0) * smoke_search_factor(), 0.0, 0.95)


func koable(k: String) -> bool:
	# seuls les passants tombent KO (les personnages de l'histoire et la police non)
	return k.begins_with("foule_") or k.begins_with("pieton_")


func _knock_out(k: String) -> void:
	_calm(k)
	hits[k] = 0
	ko[k] = KO_SECONDS
	world.set_ko(k, true)
	GameSettings.play_sfx("hurt")
	camp.police["assaults"] = int(camp.police["assaults"]) + 1
	if not camp.has_decision("ko_passant"):
		camp.decide("ko_passant", day, "Tu as mis un passant KO.")
	ui.toast("KO. [%s] : le porter." % GameSettings.key_text("interact"), 4.0)
	if _police_witness(world.actor(k).global_position, "Patrouille : « Hé ! Qu'est-ce que vous lui avez fait ?! »"):
		camp.add_heat(zone, Balance.HEAT_KO)


func _police_witness(at: Vector3, line: String) -> bool:
	# Un agent qui voit la scène (même règle de vue que la zone au sol) vient t'arrêter.
	var seen := false
	for key in ["police_1", "police_2"]:
		var a: Node3D = world.actor(key)
		if a == null or not a.is_visible_in_tree() or npc_ai.has(key):
			continue
		if police_can_see(key, at, ARREST_SIGHT * 2.0):
			_anger(key, false, false, true)
			seen = true
	if seen:
		GameSettings.play_sfx("siren")
		ui.toast(line, 5.0)
	return seen


func ko_near() -> String:
	# Corps au sol devant le joueur, à portée de main.
	var best := ""
	var bd := CARRY_REACH
	var fwd: Vector3 = player.look_dir()
	fwd.y = 0.0
	for k in ko:
		if k == carried_body:
			continue
		var a: Node3D = world.actor(k)
		if a == null or not a.is_visible_in_tree():
			continue
		var to: Vector3 = a.global_position - player.global_position
		to.y = 0.0
		if to.length() < bd and (to.length() < 0.6 or fwd.normalized().dot(to.normalized()) > 0.3):
			bd = to.length()
			best = k
	return best


func carry(k: String) -> bool:
	if carried_body != "" or not ko.has(k):
		return false
	carried_body = k
	player.carrying = true
	GameSettings.play_sfx("click")
	ui.toast("Tu le charges sur ton épaule. [%s] : le déposer." % GameSettings.key_text("interact"), 4.0)
	return true


func drop_carried() -> bool:
	if carried_body == "":
		return false
	var k := carried_body
	carried_body = ""
	player.carrying = false
	var fwd: Vector3 = player.look_dir()
	fwd.y = 0.0
	var at: Vector3 = find_free_position(player.global_position + fwd.normalized() * 0.9)
	world.lay_down(k, at)
	GameSettings.play_sfx("click")
	return true


func _update_ko(delta: float) -> void:
	for k in ko.keys():
		ko[k] = float(ko[k]) - delta
		if float(ko[k]) > 0.0:
			continue
		if k == carried_body:
			drop_carried()
		ko.erase(k)
		world.set_ko(k, false)
		var a: Node3D = world.actor(k)
		if a != null and a.global_position.distance_to(player.global_position) < 15.0:
			ui.toast("Passant : « Aïe… ma tête… »", 3.5)
	if carried_body != "":
		var n: Node3D = world.actor(carried_body)
		if n == null:
			carried_body = ""
			player.carrying = false
			return
		# sur l'épaule : allongé en travers, derrière la tête du joueur
		var yaw: float = player.rotation.y
		var back := Vector3(sin(yaw), 0.0, cos(yaw))
		n.rotation = Vector3(-PI / 2.0, yaw + PI / 2.0, 0.0)
		var shoulder: Vector3 = player.global_position + Vector3(0, 1.35, 0) + back * 0.3
		n.global_position = shoulder - n.global_transform.basis.y * 0.85
		# un agent qui te voit porter quelqu'un vient t'arrêter
		_carry_watch -= delta
		if _carry_watch <= 0.0:
			_carry_watch = 0.5
			if _arrest_cd <= 0.0:
				for key in ["police_1", "police_2"]:
					if not npc_ai.has(key) and police_can_see(key, player.global_position, ARREST_SIGHT):
						_police_witness(player.global_position, "Patrouille : « Posez cette personne ! Tout de suite ! »")
						camp.add_heat(zone, Balance.HEAT_CARRY)
						break


var _carry_watch := 0.0


func _anger(key: String, armed: bool, gun := false, arrest := false, breach := false) -> void:
	var st: Dictionary = npc_ai.get(key, {"armed": false, "gun": false, "arrest": false, "t": ANGER_SECONDS, "cd": 0.6})
	st["armed"] = bool(st["armed"]) or armed
	st["gun"] = bool(st["gun"]) or gun
	if bool(st["gun"]):
		st["arrest"] = false
	elif arrest:
		st["arrest"] = true
		st["catch"] = 0.0
	st["door_t"] = float(st.get("door_t", 0.0))
	st["breach"] = breach or bool(st.get("breach", false))
	st["t"] = 40.0 if st["gun"] else ANGER_SECONDS
	npc_ai[key] = st
	world.set_angry(key, true, st["armed"], st["gun"])
	world.rennes.hostile[key] = true


func _calm(key: String) -> void:
	_cop_ammo.erase(key)
	if npc_ai.has(key):
		npc_ai.erase(key)
		world.rennes.hostile.erase(key)
		world.calm_npc(key)


func _calm_all() -> void:
	for k in npc_ai.keys():
		_calm(k)


func _zone_clamp(n: Node3D, np: Vector3) -> Vector3:
	# Garde le personnage dans son quartier.
	var zid := Transit.zone_at(n.global_position)
	if zid == "gares":
		if bool(camp.door["open"]) and np.z < -0.4 and absf(np.x) < 0.7:
			# porte ouverte : on peut entrer dans le studio par la porte
			np.z = clampf(np.z, -6.5, 8.6)
			np.x = clampf(np.x, -2.9, 2.9)
		elif bool(camp.door["open"]) and n.position.z < -0.4:
			np.z = clampf(np.z, -6.5, 8.6)
			np.x = clampf(np.x, -2.9, 2.9)
		else:
			np.x = clampf(np.x, -20.0, 20.0)
			np.z = clampf(np.z, -0.4, 8.6)
	elif zid != "":
		var z: Dictionary = Transit.ZONES[zid]
		var o: Vector3 = z["origin"]
		var r: Rect2 = z["rect"]
		np.x = clampf(np.x, o.x + r.position.x + 1.0, o.x + r.end.x - 1.0)
		np.z = clampf(np.z, r.position.y + 1.0, r.end.y - 1.0)
	np.y = 0.0
	return np


const DOOR_KEEP_CLEAR := 0.85     # distance au seuil d'une boutique en deçà de laquelle un personnage hostile s'écarte
var _shop_doors: Array = []


# ---------- patrouilles : rondes sur le pilote de la vie de rue ----------

const PATROL_ROUTES := {
	# trottoir nord de Gares jusqu'au parvis de la gare : arrêts pour regarder autour, demi-tours en pivot
	"police_1": [[Vector3(-8.0, 0, 1.3), PI / 2.0], [Vector3(2.5, 0, 1.2), -1.0], [Vector3(9.0, 0, 1.5), -PI / 2.0], [Vector3(13.6, 0, 2.6), -PI / 2.0], [Vector3(4.0, 0, 1.4), -1.0]],
	"police_2": [[Vector3(-6.8, 0, 1.0), PI / 2.0], [Vector3(3.7, 0, 0.9), -1.0], [Vector3(10.2, 0, 1.1), -PI / 2.0], [Vector3(14.2, 0, 3.4), -PI / 2.0], [Vector3(5.2, 0, 1.0), -1.0]],
}


func spawn_pedestrian(key: String, kind: String, pos: Vector3, yaw: float, profile: String, routine: Array, opts := {}) -> Node3D:
	# Passant piloté par la vie de rue : modèle humain animé, corps qui bloque le joueur (couche 2), routine.
	var zid := Transit.zone_at(pos)
	var parent: Node = world.rennes.roots.get(zid, world)
	var n: Node3D = world.rennes._person(parent, pos, Color(0.5, 0.5, 0.55), yaw, kind, key)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 0.28
	shp.height = 1.75
	cs.shape = shp
	cs.position.y = 0.875
	body.add_child(cs)
	body.collision_layer = 2
	body.collision_mask = 0
	n.add_child(body)
	world.rennes.extras[key] = n
	life.adopt(key, n, profile, routine, opts)
	return n


func _adopt_patrols() -> void:
	for pt in world.rennes.patrol:
		var k: String = pt["key"]
		if not PATROL_ROUTES.has(k):
			continue
		var r: Array = []
		for st in PATROL_ROUTES[k]:
			var task := {"to": st[0], "act": "look", "dur": Vector2(2.0, 4.5), "label": "ronde"}
			if float(st[1]) != -1.0:
				task["face"] = float(st[1])
			else:
				task["dur"] = Vector2(0.0, 0.6)
			r.append(task)
		pt["life"] = true
		life.adopt(k, pt["node"], "patrouille", r, {"zone": "gares", "start": 1 if k == "police_1" else 2})


func _shop_door_near(p: Vector3) -> Vector3:
	if _shop_doors.is_empty():
		for poi in world.map_pois:
			if poi["kind"] == "shop":
				_shop_doors.append(poi["door"])
	for d in _shop_doors:
		var dv: Vector3 = d
		if Vector2(p.x - dv.x, p.z - dv.z).length() < DOOR_KEEP_CLEAR:
			return dv
	return Vector3.INF


func _wall_blocks(a: Vector3, b: Vector3) -> bool:
	# Porte du studio fermée : personne ne passe, personne ne frappe ni ne tire à travers le mur.
	if bool(camp.door["open"]):
		return false
	var in_a := a.z < -1.1 and absf(a.x) < 3.1 and a.z > -7.0
	var in_b := b.z < -1.1 and absf(b.x) < 3.1 and b.z > -7.0
	return in_a != in_b


func _update_npcs(delta: float) -> void:
	# Personnages en colère : ils poursuivent le joueur et le frappent (0,5 cœur, couteau 2 cœurs) ou tirent (pistolet 2 cœurs).
	for key in npc_ai.keys():
		var st: Dictionary = npc_ai[key]
		var n: Node3D = world.actor(key)
		if n == null:
			npc_ai.erase(key)
			continue
		st["t"] = float(st["t"]) - delta
		var to: Vector3 = player.global_position - n.global_position
		to.y = 0.0
		var dist := to.length()
		var gun: bool = bool(st["gun"])
		var arrest: bool = bool(st["arrest"])
		var real_dist := dist
		# Policier : il ne poursuit que ce qu'il voit ; sinon il se dirige vers la dernière position connue.
		var sees := true
		if key.begins_with("police"):
			sees = cop_sees_player(n)
			if sees or not st.has("last_seen"):
				st["last_seen"] = player.global_position
			if sees:
				st["lost"] = 0.0
			else:
				st["lost"] = float(st.get("lost", 0.0)) + delta
				to = (st["last_seen"] as Vector3) - n.global_position
				to.y = 0.0
				dist = to.length()
		if float(st["t"]) <= 0.0 or real_dist > (30.0 if (gun or arrest) else 20.0):
			_calm(key)
			continue
		if world.is_staggered(key):
			continue
		var blocked := _wall_blocks(n.global_position, player.global_position)
		var stop := 6.0 if gun else (1.2 if arrest else NPC_REACH)
		# Le joueur est dans le studio : l'agent passe par la porte (et l'enfonce si elle est fermée).
		var move_to := to
		var move_dist := dist
		if (arrest or gun) and player.global_position.z < -1.1 and player.global_position.z > -7.0 and absf(player.global_position.x) < 3.1 and n.position.z > -1.5:
			move_to = Vector3(0.0, 0.0, -1.5) - n.global_position
			move_to.y = 0.0
			move_dist = move_to.length()
			if gun:
				stop = 0.3      # armé : il va d'abord à la porte, puis ses balles passent par l'ouverture
			if blocked and bool(st.get("breach", false)) and n.position.z > -0.9 and absf(n.position.x) < 1.3 and not bool(camp.door["locked"]):
				# porte fermée mais pas verrouillée : l'agent l'ouvre. Verrouillée, elle reste fermée : il ne peut ni l'ouvrir ni la franchir.
				st["door_t"] = float(st.get("door_t", 0.0)) + delta
				if float(st["door_t"]) >= DOOR_BREACH_SECONDS:
					camp.door["open"] = true
					world.set_door(true)
					GameSettings.play_sfx("hit")
					ui.toast("Patrouille : « Police ! On entre ! »", 3.0)
					blocked = false
		if dist > 0.01:
			n.rotation.y = atan2(-to.x, -to.z)
		if move_dist > stop and float(st.get("reload", 0.0)) <= 0.0:
			var np: Vector3 = n.position + move_to.normalized() * (NPC_SPEED + (0.3 if gun else 0.0)) * delta
			if blocked and np.z < -0.8 and n.position.z > -1.0:
				np.z = -0.8
			n.position = _zone_clamp(n, np)
		else:
			# arrivé à portée : il ne reste pas planté dans l'embrasure d'une boutique (porte de 1,30 m),
			# sinon le joueur ne peut plus ni sortir ni entrer
			var dp := _shop_door_near(n.global_position)
			if dp != Vector3.INF:
				var away := n.global_position - dp
				away.y = 0.0
				if away.length() < 0.01:
					away = Vector3.RIGHT
				n.position = _zone_clamp(n, n.position + away.normalized() * NPC_SPEED * delta)
		if arrest:
			# Il faut qu'il reste collé à toi ARREST_HOLD secondes : en courant, tu t'en sors.
			if dist <= ARREST_CONTACT and not blocked and sees:
				var before := float(st.get("catch", 0.0))
				st["catch"] = before + delta
				if before <= 0.0:
					ui.toast("Patrouille : « Je vous tiens ! »\nÉcarte-toi vite !", 2.5)
				if float(st["catch"]) >= ARREST_HOLD:
					_arrest()
					return
			else:
				st["catch"] = maxf(0.0, float(st.get("catch", 0.0)) - delta * 2.0)
			continue
		if gun:
			if float(st.get("reload", 0.0)) > 0.0:
				# rechargement : l'agent reste sur place et ne tire pas
				st["reload"] = float(st["reload"]) - delta
				if float(st["reload"]) <= 0.0:
					_cop_ammo[key] = COP_MAG
			elif dist <= GUN_RANGE and sees:
				st["cd"] = float(st["cd"]) - delta
				if float(st["cd"]) <= 0.0:
					st["cd"] = GUN_COOLDOWN
					world.npc_lunge(key, player.global_position, true)
					GameSettings.play_sfx("shot")
					if key.begins_with("police"):
						_alert_cops(key)
					if _fire_clear(n):
						damage(GUN_DAMAGE, key, true)
					var left: int = int(_cop_ammo.get(key, COP_MAG)) - 1
					_cop_ammo[key] = left
					if left <= 0:
						_start_reload(key, st)
		elif dist <= NPC_REACH and not blocked and sees:
			st["cd"] = float(st["cd"]) - delta
			if float(st["cd"]) <= 0.0:
				st["cd"] = NPC_COOLDOWN
				world.npc_lunge(key, player.global_position)
				damage(KNIFE_DAMAGE if st["armed"] else PUNCH_DAMAGE, key)


# ---------- perception policière et états de poursuite ----------

var pursuit := "none"                 # none | chase (Poursuivi) | search (Recherché)
var search_seconds := Balance.COP_SEARCH_SECONDS
var _pursuit_t := 0.0


func cop_sees_player(cop: Node3D) -> bool:
	# Vue réelle : portée (réduite si accroupi), champ de vision devant l'agent, et ligne de vue dégagée jusqu'à la tête ou au torse.
	# Un comptoir, un mur ou une porte opaque coupe la vue ; le verre non. Indépendant de la pression policière de l'histoire.
	var eye: Vector3 = cop.global_position + Vector3(0, 1.6, 0)
	var flat := Vector3(player.global_position.x - eye.x, 0.0, player.global_position.z - eye.z)
	var rng_d: float = Balance.COP_VIEW_DIST_CROUCH if player.crouching else Balance.COP_VIEW_DIST
	if flat.length() > rng_d:
		return false
	if flat.length() > 1.5:
		var fwd := Vector3(-sin(cop.rotation.y), 0.0, -cos(cop.rotation.y))   # le modèle regarde -Z ; rotation.y = atan2(-x, -z)
		if fwd.dot(flat.normalized()) < Balance.COP_VIEW_COS:
			return false
	# tête et torse réels du personnage (pose animée, accroupi compris) : ce que l'agent peut apercevoir
	for pt in [player.head_point(), player.chest_point()]:
		if _clear_view(eye, pt, player):
			return true
	return false


func _clear_view(from: Vector3, to: Vector3, ignore: Node) -> bool:
	var space := player.get_world_3d().direct_space_state
	var origin := from
	for i in range(4):
		var q := PhysicsRayQueryParameters3D.create(origin, to, 1, [ignore.get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return true
		var col: Object = hit["collider"]
		var pane: Node = (col as Node).get_parent() if col is Node else null
		if pane != null and pane.has_meta("glass_x") and not glass_opaque(pane):
			origin = hit["position"] + (to - origin).normalized() * 0.1
			continue
		return false
	return false


func glass_opaque(pane: Node) -> bool:
	# Une fenêtre du studio derrière des volets ou des rideaux fermés ne laisse pas passer le regard.
	var sx: float = float(pane.get_meta("glass_x"))
	if not world.window_panes.has(sx):
		return false
	return not camp.shutters_open or camp.curtains_closed


func _set_pursuit(state: String) -> void:
	if pursuit == state:
		return
	pursuit = state
	pursuit_changed.emit(state)


func _update_pursuit(delta: float) -> void:
	var cops: Array = []
	for k in npc_ai:
		if str(k).begins_with("police"):
			cops.append(k)
	if cops.is_empty():
		if pursuit == "search":
			ui.toast("Vous les avez semés.", 4.0)
		if pursuit != "none":
			_pursuit_t = 0.0
			_set_pursuit("none")
		return
	var any_sees := false
	for k in cops:
		if float(npc_ai[k].get("lost", 0.0)) <= 0.0:
			any_sees = true
	if any_sees:
		_pursuit_t = 0.0
		_set_pursuit("chase")
		return
	_pursuit_t += delta
	if _pursuit_t >= Balance.COP_LOSE_SIGHT_S:
		_set_pursuit("search")
	if _pursuit_t >= Balance.COP_LOSE_SIGHT_S + search_seconds:
		for k in cops:
			_calm(k)
		ui.toast("Vous les avez semés.", 4.0)
		_pursuit_t = 0.0
		_set_pursuit("none")


# ---------- tirs : vitres brisées, policiers qui se couvrent ----------

func _start_reload(key: String, st: Dictionary) -> void:
	st["reload"] = COP_RELOAD_S
	var mot: NpcMotion = world.motion_of.get(key)
	if mot != null:
		mot.play_full("ual_pistol_reload")
	GameSettings.play_sfx("reload")
	ui.toast("Policier : « Je recharge ! Couvre-moi ! »", 2.0)


func cop_ammo(key: String) -> int:
	return int(_cop_ammo.get(key, COP_MAG))


func _fire_clear(shooter: Node3D) -> bool:
	# Trajectoire de la balle : le verre se brise et la balle continue, un mur ou une porte l'arrête.
	var origin := shooter.global_position + Vector3(0, 1.3, 0)
	var target := player.global_position + Vector3(0, 1.1, 0)
	var space := player.get_world_3d().direct_space_state
	for i in range(4):
		var q := PhysicsRayQueryParameters3D.create(origin, target, 1, [player.get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return true
		var col: Object = hit["collider"]
		var pane: Node = (col as Node).get_parent() if col is Node else null
		if pane != null and pane.has_meta("glass_x"):
			var sx: float = float(pane.get_meta("glass_x"))
			if world.break_window(sx):
				camp.windows_broken = world.broken_windows.duplicate()
				ui.toast("La vitre vole en éclats.", 2.0)
			origin = hit["position"] + (target - origin).normalized() * 0.12
			continue
		return false
	return false


func _alert_cops(shooter: String) -> void:
	# Un policier tire : les autres qui voient la scène (ou l'agent qui tire) dégainent et tirent aussi.
	var from: Node3D = world.actor(shooter)
	if from == null:
		return
	for k in ["police_1", "police_2"]:
		if k == shooter:
			continue
		var o: Node3D = world.actor(k)
		if o == null or not o.is_visible_in_tree():
			continue
		if npc_ai.has(k) and bool(npc_ai[k]["gun"]):
			continue
		var d := Vector2(o.global_position.x - from.global_position.x, o.global_position.z - from.global_position.z).length()
		if d > 30.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(from.global_position + Vector3(0, 1.3, 0), o.global_position + Vector3(0, 1.3, 0), 1, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		var sees := hit.is_empty() or d < 4.0
		if not sees:
			var hc: Object = hit["collider"]
			sees = hc is Node and (hc as Node).get_parent() == o       # seul son propre corps les sépare
		if sees:
			_anger(k, false, true, false, true)
			ui.toast("Policier : « Il a tiré ! Feu ! »", 2.5)


# ---------- police : soupçons, fouille, arrestation ----------

func _check_arrest(delta: float) -> void:
	# Weed en main devant une patrouille : elle te repère et essaie de t'arrêter.
	_arrest_cd = maxf(0.0, _arrest_cd - delta)
	var hot_job := camp.contract_hot() and _rob.is_empty() and str(camp.contracts["active"].get("phase", "go")) == "go"
	if epilogue or not _can_act() or _arrest_cd > 0.0 or (not hot_job and (player.held_id != "brume" or inventory.count("brume") <= 0)):
		_sight_t = 0.0
		return
	var seen := false
	for key in ["police_1", "police_2"]:
		var a: Node3D = world.actor(key)
		if a == null or npc_ai.has(key) or not a.is_visible_in_tree():
			continue
		if police_can_see(key, player.global_position, ARREST_SIGHT * police_sight_factor()):
			seen = true
	if seen:
		_sight_t += delta
	else:
		_sight_t = 0.0
	if _sight_t >= ARREST_SECONDS:
		_sight_t = 0.0
		_arrest_cd = 60.0
		camp.police["suspicion"] = int(camp.police["suspicion"]) + 1
		camp.add_heat(zone, Balance.HEAT_SEEN_WEED)
		if not camp.has_decision("police_saw_weed"):
			camp.decide("police_saw_weed", day, "Une patrouille t'a vu avec de la weed en main.")
		for key in ["police_1", "police_2"]:
			_anger(key, false, false, true)
		GameSettings.play_sfx("siren")
		if hot_job:
			ui.toast("Patrouille : « Vous, là ! C'est quoi, ce carton ? Ne bougez pas ! »\nSème-les, ou le colis est perdu.", 8.0)
		else:
			ui.toast("Patrouille : « Vous, là ! Qu'est-ce que vous tenez ? Ne bougez pas ! »\nRange ta weed et éloigne-toi, ou ils t'arrêteront.", 8.0)


const VISION_RAYS := 96              # rayons du champ de vue dessiné au sol (même calcul que la détection)
const VISION_H := 1.3                # hauteur des rayons : buste de l'agent vers buste du joueur
const VISION_EDGE := 0.09


func police_can_see(key: String, point: Vector3, radius: float) -> bool:
	# Ce que l'agent voit, au sol comme pour la détection : à portée, et aucun mur entre lui et le point
	# (les vitres laissent passer le regard). La zone dessinée au sol est exactement l'ensemble de ces points.
	var cop: Node3D = world.actor(key)
	if cop == null:
		return false
	var flat := Vector2(point.x - cop.global_position.x, point.z - cop.global_position.z)
	if flat.length() > radius:
		return false
	if flat.length() < 0.05:
		return true
	var from := Vector3(cop.global_position.x, cop.global_position.y + VISION_H, cop.global_position.z)
	var to := Vector3(point.x, cop.global_position.y + VISION_H, point.z)
	return _clear_view(from, to, player)


func vision_reach(key: String, angle: float, radius: float) -> float:
	# Distance jusqu'où l'agent voit dans une direction (premier mur opaque, ou la portée).
	var cop: Node3D = world.actor(key)
	if cop == null:
		return 0.0
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var from := Vector3(cop.global_position.x, cop.global_position.y + VISION_H, cop.global_position.z)
	var to := from + dir * radius
	var space := player.get_world_3d().direct_space_state
	var origin := from
	for i in range(4):
		var q := PhysicsRayQueryParameters3D.create(origin, to, 1, [player.get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return radius
		var col: Object = hit["collider"]
		var pane: Node = (col as Node).get_parent() if col is Node else null
		if pane != null and pane.has_meta("glass_x") and not glass_opaque(pane):
			origin = hit["position"] + dir * 0.1
			continue
		var hp: Vector3 = hit["position"]
		return Vector2(hp.x - from.x, hp.z - from.z).length()
	return radius


func _build_police_rings() -> void:
	# Champ de vue au sol autour de chaque patrouilleur, coupé par les murs : là où il te verrait.
	for key in ["police_1", "police_2"]:
		var cop: Node3D = world.actor(key)
		if cop == null:
			continue
		var root := MeshInstance3D.new()
		root.name = "VisionPolice"
		root.top_level = true
		root.mesh = ArrayMesh.new()
		root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dm := _ring_material(0.10)
		var em := _ring_material(0.55)
		cop.add_child(root)
		_rings[key] = {"root": root, "disc": dm, "edge": em, "r": NEAR_AWARE, "t": 0.0, "reach": PackedFloat32Array()}
	# zones devant les fenêtres du studio (où un agent qui passe voit le plant si volets et rideaux sont ouverts)
	for sx in [-1.9, 1.9]:
		var zn := MeshInstance3D.new()
		var zm := BoxMesh.new()
		zm.size = Vector3(1.8, 0.004, 4.5)
		zn.mesh = zm
		var zmat := _ring_material(0.16)
		zmat.albedo_color = Color(1.0, 0.2, 0.15, 0.16)
		zn.material_override = zmat
		zn.position = Vector3(sx, 0.09, 1.75)
		zn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zn.visible = false
		world.add_child(zn)
		_window_zones.append(zn)


func _ring_material(alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.75, 0.2, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 1
	return m


func _update_police_rings() -> void:
	# La taille du cercle = ce qui attire l'attention de l'agent :
	#  - weed en main : 9 m (il te repère de loin et veut t'interpeller), rouge ;
	#  - sinon : 2,5 m seulement (il ne remarque que ce qui est tout près), ambre.
	# Devant les fenêtres du studio, une zone rouge apparaît quand le plant est visible de la rue.
	var danger: bool = player.held_id == "brume" and inventory.count("brume") > 0
	var exposed: bool = camp.shutters_open and not camp.curtains_closed and camp.growing_count("studio") > 0 and not epilogue
	for z in _window_zones:
		z.visible = exposed and zone == "gares"
	var target_r := ARREST_SIGHT if danger else NEAR_AWARE
	for key in _rings:
		var r: Dictionary = _rings[key]
		var cop: Node3D = world.actor(key)
		var root: MeshInstance3D = r["root"]
		root.visible = cop != null and cop.is_visible_in_tree() and not npc_ai.has(key) and not epilogue
		if not root.visible:
			continue
		r["r"] = lerpf(float(r["r"]), target_r, 0.12)
		var col := Color(1.0, 0.2, 0.15) if danger else Color(1.0, 0.75, 0.2)
		(r["disc"] as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.11 if danger else 0.06)
		(r["edge"] as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.65 if danger else 0.4)
		r["t"] = float(r["t"]) - get_process_delta_time()
		if float(r["t"]) <= 0.0:
			r["t"] = 0.08
			_rebuild_vision(key)


func _rebuild_vision(key: String) -> void:
	# Éventail de rayons : chaque bord s'arrête au premier mur, comme le regard de l'agent.
	var r: Dictionary = _rings[key]
	var cop: Node3D = world.actor(key)
	var root: MeshInstance3D = r["root"]
	var rad := float(r["r"])
	var reach := PackedFloat32Array()
	reach.resize(VISION_RAYS)
	for i in range(VISION_RAYS):
		reach[i] = vision_reach(key, TAU * float(i) / float(VISION_RAYS), rad)
	r["reach"] = reach
	r["center"] = cop.global_position
	root.global_transform = Transform3D(Basis.IDENTITY, Vector3(cop.global_position.x, cop.global_position.y + 0.085, cop.global_position.z))
	var fan := PackedVector3Array()
	var edge := PackedVector3Array()
	for i in range(VISION_RAYS):
		var j := (i + 1) % VISION_RAYS
		var a0 := TAU * float(i) / float(VISION_RAYS)
		var a1 := TAU * float(j) / float(VISION_RAYS)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var p0: Vector3 = d0 * reach[i]
		var p1: Vector3 = d1 * reach[j]
		fan.append_array([Vector3.ZERO, p1, p0])
		var q0: Vector3 = d0 * maxf(0.0, reach[i] - VISION_EDGE)
		var q1: Vector3 = d1 * maxf(0.0, reach[j] - VISION_EDGE)
		edge.append_array([q0, p1, p0, q0, q1, p1])
	var am := ArrayMesh.new()
	for pts in [fan, edge]:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, r["disc"])
	am.surface_set_material(1, r["edge"])
	root.mesh = am


func vision_covers(key: String, point: Vector3) -> bool:
	# Le point est-il dans la zone dessinée au sol ? (sert aux tests : dessin = détection)
	if not _rings.has(key) or (_rings[key]["reach"] as PackedFloat32Array).is_empty():
		return false
	var r: Dictionary = _rings[key]
	var c: Vector3 = r["center"]
	var v := Vector2(point.x - c.x, point.z - c.z)
	var ang := fposmod(atan2(v.y, v.x), TAU)
	var f := ang / TAU * float(VISION_RAYS)
	var i := int(floor(f)) % VISION_RAYS
	var j := (i + 1) % VISION_RAYS
	var reach: PackedFloat32Array = r["reach"]
	var lim := lerpf(reach[i], reach[j], f - floor(f))
	return v.length() <= lim


func _check_window_spy(delta: float) -> void:
	# Un agent qui longe la façade voit le plant à travers une fenêtre dégagée (volets ouverts ET rideaux ouverts).
	_spy_cd = maxf(0.0, _spy_cd - delta)
	if epilogue or not _can_act() or _spy_cd > 0.0 or camp.growing_count("studio") == 0:
		_spy_t = 0.0
		return
	if not camp.shutters_open or camp.curtains_closed:
		_spy_t = 0.0
		return
	var spotter := ""
	for key in ["police_1", "police_2"]:
		var a: Node3D = world.actor(key)
		if a == null or npc_ai.has(key) or not a.is_visible_in_tree():
			continue
		var p := a.global_position
		if p.z > -0.5 and p.z < 4.0 and (absf(p.x - 1.9) < 0.9 or absf(p.x + 1.9) < 0.9):
			spotter = key
	if spotter == "":
		_spy_t = 0.0
		return
	_spy_t += delta
	if _spy_t < WINDOW_SPY_SECONDS:
		return
	_spy_t = 0.0
	_spy_cd = 60.0
	camp.police["suspicion"] = int(camp.police["suspicion"]) + 1
	# Première fois (ou même jour que l'avertissement) : l'agent ralentit et regarde, rien de plus. Le joueur est prévenu
	# de ce qu'il doit faire. Il n'intervient que s'il revoit le plant un autre jour.
	var warned := int(camp.police.get("spy_warned_day", 0))
	if warned == 0 or warned == day:
		camp.police["spy_warned_day"] = day
		spy_warnings += 1
		_attend(spotter, 3.0, "")
		GameSettings.play_sfx("nope")
		ui.toast("Un agent a ralenti devant ta fenêtre et regarde à l'intérieur. Ferme les rideaux (ou les volets) quand un plant pousse : la prochaine fois, il ne se contentera pas de regarder.", 9.0)
		return
	if not camp.has_decision("police_saw_plant"):
		camp.decide("police_saw_plant", day, "Un agent a vu ton plant par la fenêtre du studio.")
	_anger(spotter, false, false, true, true)        # il entre pour t'arrêter (pas de tir hors scène)
	GameSettings.play_sfx("siren")
	ui.toast("Policier : « C'est quoi ça, chez vous ?! Plus un geste ! »", 5.0)


func _update_chase_music() -> void:
	var on := false
	for key in npc_ai:
		var st: Dictionary = npc_ai[key]
		if bool(st["arrest"]) or bool(st["gun"]):
			on = true
			break
	if on == _chase_on:
		return
	_chase_on = on
	GameSettings.set_chase_music(on)
	if not on and not _chase_arrested and not finished and not dying and not epilogue:
		ui.toast("Tu as semé la police. Pour l'instant.", 4.0)
	_chase_arrested = false


func _arrest() -> void:
	if carried_body != "":
		drop_carried()
	_chase_arrested = true
	_arrest_plant = false
	for k in npc_ai:
		if bool(npc_ai[k].get("breach", false)) and camp.pot["state"] != "empty":
			_arrest_plant = true
	_calm_all()
	var carried := inventory.count("brume")
	for k2 in ["police_1", "police_2"]:
		var cp: Node3D = world.actor(k2)
		if cp != null and cp.global_position.distance_to(player.global_position) < 4.0:
			stage.face_player(k2, 6.0, "g_take")
	var txt := "« Vous aviez %d unité(s) sur vous. Vous nous suivez. »\nGarde à vue, amende, et la marchandise saisie." % carried
	_arrest_contract = camp.contract_hot()
	if _arrest_contract:
		var robbed: bool = (Contracts.DEFS[camp.contract_id()] as Dictionary).has("rob")
		txt = "« %s Vous nous suivez. »\nGarde à vue, amende%s." % [
			"Le braquage, c'était vous. On a tout vu." if robbed else "Et ce carton, il est à qui ? On va l'ouvrir ensemble.",
			", et le butin rendu" if robbed else ", et le colis saisi"]
	if _arrest_plant:
		txt = "« On a vu votre culture par la fenêtre. Vous nous suivez. »\nGarde à vue, amende, et le plant détruit."
	open_dialog("Arrestation", txt, [{"label": "Suivre sans résister.", "do": "arrest_go"}], false)


func _arrest_sequence() -> void:
	camp.police["arrests"] = int(camp.police["arrests"]) + 1
	camp.decide("police_arrest", day, "Arrêté avec de la weed sur toi : garde à vue.")
	busy = true
	player.controls_enabled = false
	await ui.fade_to(1.0, 0.7)
	camp.reconcile(inventory.count("brume"), day)
	camp.take(camp.total_qty(), -1)
	_sync_stock()
	var plant_lost := _arrest_plant
	if _arrest_plant:
		camp.pot = {"state": "empty", "yield": 0, "ready_at": 0.0, "ingredients": [], "care": 0, "care_day": 0}
		_arrest_plant = false
		_sync_world()
	camp.money -= ARREST_FINE
	var contract_fine := 0
	if _arrest_contract:
		_arrest_contract = false
		contract_fine = Contracts.ROB_FINE if Contracts.DEFS[camp.contract_id()].has("rob") else 0
		camp.money -= contract_fine
		_contract_drop()
	_add_minutes(ARREST_MINUTES)
	player.global_position = Vector3(0.0, 0.05, 0.6)
	player.velocity = Vector3.ZERO
	player.rotation.y = PI
	_refresh()
	await ui.fade_to(0.0, 0.7)
	busy = false
	_release_controls()
	money_changed.emit(camp.money, -ARREST_FINE - contract_fine)
	ui.toast("Garde à vue : trois heures perdues, %s d'amende, ta weed est saisie%s. Tu es relâché devant chez toi." % [Campaign.fmt(ARREST_FINE), " et ton plant détruit" if plant_lost else ""], 9.0)


func _search(_key: String) -> void:
	_search_cop = _key
	_attend(_key, 4.0, "g_hand_out")
	stage.onlookers(player.global_position, 12.0, 8.0)
	open_dialog("Fouille", "« Contrôle. Videz vos poches. »",
		[{"label": "Te laisser fouiller.", "do": "search_go"}], false)


func damage(amount: float, _source := "", shot := false) -> void:
	if finished or dying or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	health_changed.emit(health)
	ui.flash_damage()
	GameSettings.play_sfx("hurt")
	Pad.rumble_hit(amount, shot)
	if health <= 0.0:
		Pad.rumble(1.0, 1.0, 0.9)       # mort : longue secousse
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
	camp.after_sleep()                       # reposé, mais l'estomac s'est vidé pendant la nuit
	world.set_time(minutes)
	ui.toast(toast_text, 5.0)
	_last_clock_min = -1


func _die() -> void:
	if carried_body != "":
		drop_carried()
	if fitting_open:
		player.apply_outfit(camp.wardrobe_worn)
		_fitting_exit()
	dying = true
	busy = true
	player.controls_enabled = false
	await ui.fade_to(1.0, 0.7)
	var lost := death_penalty()
	camp.money -= lost
	if camp.contract_hot():
		_contract_drop()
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
	_release_controls()
	respawned.emit()


func sleep() -> String:
	# Dormir dans le lit : on passe la nuit (nuit uniquement), vie restaurée, matin suivant.
	if not _is_night() and not camp.daily_all_done(day):
		_rest_menu()
		return "toosoon"
	_sleep_sequence()
	return "sleep"


func ask_sleep() -> String:
	# Le lit demande confirmation : ouvrir ce menu ou répondre « Pas maintenant » n'écrit rien.
	if not _is_night() and not camp.daily_all_done(day):
		_rest_menu()
		return "toosoon"
	open_dialog("Dormir", "Te coucher et dormir jusqu'à demain 07:00 ? La partie sera sauvegardée au réveil.",
		[{"label": "Dormir.", "do": "sleep_go"}, {"label": "Pas maintenant.", "do": "close"}])
	return "sleep_ask"


func _rest_menu() -> void:
	# Pas sommeil : on peut quand même attendre, pour ne jamais rester bloqué (plante qui pousse, rendez-vous, nuit).
	var ch: Array = [{"label": "Attendre 1 heure.", "do": "rest:60"}]
	var now := Campaign.abs_time(day, minutes)
	if camp.pot["state"] == "growing" and now < float(camp.pot["ready_at"]):
		var left := int(ceil(float(camp.pot["ready_at"]) - now))
		ch.append({"label": "Attendre que la plante soit prête (%d h %02d)." % [left / 60, left % 60], "do": "rest:%d" % left})
	if not _is_night():
		var to_night := int(ceil(20.0 * 60.0 - minutes))
		if to_night > 0:
			ch.append({"label": "Attendre la nuit (20 h).", "do": "rest:%d" % to_night})
	ch.append({"label": "Pas maintenant.", "do": "close"})
	open_dialog("Se reposer", "Tu n'as pas sommeil, mais tu peux t'allonger et laisser le temps passer.", ch)


func _rest(mins: float) -> void:
	busy = true
	player.controls_enabled = false
	await ui.fade_to(1.0, 0.4)
	_add_minutes(mins)
	camp.rest_up(mins / 60.0 * Balance.REST_FATIGUE_PER_HOUR * (1.5 if camp.has_gear("literie") else 1.0))
	_refresh()
	await get_tree().create_timer(0.2).timeout
	await ui.fade_to(0.0, 0.4)
	busy = false
	_release_controls()
	ui.toast("Le temps a passé. Il est %02d:%02d." % [int(minutes) / 60, int(minutes) % 60], 4.0)


const WAKE_POS := RESPAWN_POS        # à côté du lit, face à la pièce
var last_wake_save := ""             # "ok", "fail", "skip" (pas d'emplacement, épilogue, fin de partie)


func _sleep_sequence() -> void:
	# Ordre : bilan du soir → fin du sommeil → conséquences de la nuit (une seule fois) → joueur au réveil → écriture → confirmation.
	if recap_enabled and not finished:
		await _evening_recap()
	busy = true
	player.controls_enabled = false
	await ui.fade_to(1.0, 0.8)
	_wake_up("Tu as bien dormi. 07:00. Vie restaurée.")      # passe le jour une seule fois (loyer, messages, demandes, plante)
	_place_at_wake()
	_refresh()
	clock_changed.emit(day, minutes)
	_check_debt_end()          # une fin déclenchée par la nuit s'enregistre elle-même : c'est cet état final qui est écrit
	await get_tree().physics_frame
	await get_tree().create_timer(0.4).timeout
	await ui.fade_to(0.0, 0.8)
	busy = false
	if finished:
		last_wake_save = "skip"
		slept.emit()
		return
	_release_controls()
	_wake_save()
	slept.emit()


func _place_at_wake() -> void:
	player.global_position = find_free_position(WAKE_POS)
	player.velocity = Vector3.ZERO
	player.rotation.y = PI / 2.0
	player.set_pitch(0.0)


func _wake_save() -> void:
	if SaveManager.active_slot < 1 or epilogue:
		last_wake_save = "skip"
		return
	var err := save_game()
	if err == "":
		last_wake_save = "ok"
		ui.show_saved()
		return
	last_wake_save = "fail"
	GameSettings.play_sfx("nope")
	open_dialog("Sauvegarde", "La sauvegarde du réveil a échoué : %s
Ta sauvegarde précédente est intacte." % err,
		[{"label": "Réessayer.", "do": "wake_save"}, {"label": "Continuer sans sauvegarder.", "do": "close"}])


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
	if carried_body != "":
		return "drop" if drop_carried() else ""
	var kn := ko_near()
	if kn != "":
		return "carry" if carry(kn) else ""
	var th := _look_thing()
	if th.is_empty():
		return "smoke" if _can_smoke() and smoke() else ""
	player.gesture("ual_interact")             # vue extérieure : le personnage tend la main
	match th["type"]:
		"pickup":
			return pickup(th["id"])
		"spot":
			return _use_spot(th["id"])
		"extra":
			return talk_extra(th["id"])
	var k: String = th["id"]
	if k == "malo":
		camp.malo_meet(day)
		if malo_page.carried() and not npc_ai.has(k):
			malo_page.give_back()
			return "malo_page"
	if k == "malo" and bool(camp.malo["meet_pending"]) and not npc_ai.has(k):
		_malo_meeting_scene()
		return "malo_meet"
	if camp.demands.has(k) and camp.demands[k]["state"] == "accepted":
		return start_sale(k)
	if k == "malo" and not npc_ai.has(k):
		var rec := malo_page.recall_line()
		if rec != "":
			_attend("malo", 4.0)
			ui.toast(rec, 6.0)
			_malo_gesture("g_notebook", "notebook")
			return "malo_souvenir"
	if npc_ai.has(k):
		ui.toast("Il est furieux : il ne veut rien entendre.", 3.0)
		return "talk"
	if camp.demands.has(k) and camp.demands[k]["state"] == "done":
		ui.toast("C'est réglé pour aujourd'hui. Reviens demain.", 3.5)
	elif camp.accepted_key() == "":
		npc_say(k, "\n(Ouvre ton téléphone : [%s])" % GameSettings.key_text("toggle_phone"))
	else:
		ui.toast("Tu n'as pas accepté sa proposition.", 4.0)
	GameSettings.play_sfx("click")
	return "talk"


# ---------- départ, épilogue et fins ----------

func _snapshot_depart() -> void:
	if SaveManager.active_slot > 0:
		save_game()
		SaveManager.snapshot(SaveManager.active_slot)


func _train_gate() -> String:
	if epilogue:
		return ""
	if not camp.last_evening(day, minutes):
		ui.toast("Aucun billet : Yanis t'attend à la date convenue. Reviens la veille au soir.", 5.0)
		return "train_no"
	open_dialog("Quais", "Le TGV pour Montpellier est à quai. Une fois à bord, tu ne reviens pas : ta partie est sauvegardée juste avant le départ.",
		[{"label": "Partir maintenant.", "do": "train_go"}, {"label": "Rester encore un peu.", "do": "close"}])
	return "train"


func _start_epilogue() -> void:
	if epilogue:
		return
	_snapshot_depart()                              # la partie d'avant le départ ne sera jamais écrasée
	camp.departure["train_taken"] = true
	camp.departure["ending"] = camp.ending_id()
	epilogue = true
	busy = true
	player.controls_enabled = false
	_calm_all()
	if phone_open:
		toggle_phone()
	await ui.fade_to(1.0, 0.8)
	var z: Dictionary = Transit.ZONES["montpellier"]
	player.global_position = (z["origin"] as Vector3) + (z["arrive"] as Vector3)
	player.velocity = Vector3.ZERO
	player.rotation.y = float(z["yaw"])
	player.set_pitch(0.0)
	minutes = float(Balance.EPILOGUE_MINUTES)
	world.set_time(minutes)
	clock_changed.emit(day, minutes)
	_update_zone()
	epi = {"step": "arrive", "attempt": 0, "warmth": 0, "music": ""}
	epi_stage.reset()
	_epi_photo_tex = null
	_refresh()
	await ui.fade_to(0.0, 0.8)
	busy = false
	epilogue_started.emit()
	_epi_arrival()


func _epi_release() -> void:
	_release_controls()


# ---------- découvert maximal : fin de partie « abandon » ----------

const DEBT_END_TEXT := "Tu as renoncé à partir plein Sud."


var debt_end_enabled := true      # les tests qui ne portent pas sur la dette le coupent (leurs amendes dépassent −200 €)


func _check_debt_end() -> void:
	if not debt_end_enabled:
		return
	if camp.overdraft_breached and camp.debt_end.is_empty() and not finished and not epilogue:
		_debt_game_over()


func _debt_game_over() -> void:
	# Une seule fois par partie : le bilan est enregistré dans l'emplacement, la simulation s'arrête.
	camp.overdraft_breached = false
	camp.debt_end = {"day": day, "balance_c": camp.money_c}
	finished = true
	_calm_all()
	if phone_open:
		phone_open = false
		ui.show_phone(false)
	if dialog_open:
		_close_dialog()
	if SaveManager.active_slot >= 1:
		save_game()
	_show_debt_bilan()


func _show_debt_bilan() -> void:
	var bal: int = int(camp.debt_end.get("balance_c", camp.money_c))
	finished = true
	_card("FIN — Abandon", "%s\n\nSolde final : %s (jour %d)." % [DEBT_END_TEXT, Campaign.fmt_cents(bal), int(camp.debt_end.get("day", day))], "", ["Menu principal"],
		func(_i): go_to_menu())


func confirm_purchase(title: String, label: String, cost: int, on_yes: Callable) -> void:
	# Affiche le prix et le solde après achat, et prévient quand l'achat ferait passer sous le découvert maximal.
	var after: int = camp.money_c - cost * 100
	var txt := "%s\nPrix : %s\nSolde après achat : %s" % [label, Campaign.fmt(cost), Campaign.fmt_cents(after)]
	if camp.would_breach(cost):
		txt += "\n⚠ Sous −200 € : l'achat met fin à la partie."
	_pending_purchase = on_yes
	open_dialog(title, txt, [{"label": "Acheter", "do": "buy_confirm"}, {"label": "Annuler", "do": "buy_cancel"}])


var _pending_purchase := Callable()


func _card(title: String, text: String, photo: String, buttons: Array, cb: Callable, photo_tex: Texture2D = null) -> void:
	card_open = true
	_card_cb = cb
	player.controls_enabled = false
	_set_mouse(false)
	ui.show_card(title, text, photo, buttons, photo_tex)


func _on_card(i: int) -> void:
	if not card_open:
		return
	var cb := _card_cb
	card_open = false
	ui.hide_card()
	if cb.is_valid():
		cb.call(i)
	if not card_open:
		_release_controls()          # rien d'autre n'a pris la main : le joueur la retrouve


func _play_cards(list: Array, final: Callable, idx := 0) -> void:
	if idx >= list.size():
		final.call()
		return
	var c: Dictionary = list[idx]
	if c.has("sfx"):
		GameSettings.play_sfx(str(c["sfx"]))
	if c.has("before"):
		(c["before"] as Callable).call()
	_card(str(c.get("title", "")), str(c.get("text", "")), str(c.get("photo", "")), [str(c.get("btn", "Continuer"))],
		func(_i): _play_cards(list, final, idx + 1), c.get("tex", null))


func _epi_arrival() -> void:
	# Yanis agit (il court, fait signe, s'approche) ; le texte ne garde que sa parole.
	var tone := camp.tone()
	var y: Node3D = world.actor("yanis")
	if y != null:
		var near: Vector3 = player.global_position + (y.global_position - player.global_position).normalized() * 1.2
		match tone:
			"high":
				stage.walk_to("yanis", near, 4.0)
			"mid":
				stage.face_player("yanis", 5.0, "g_wave")
			_:
				stage.face_player("yanis", 5.0)
				var ym: NpcMotion = world.motion_of.get("yanis")
				if ym != null:
					ym.nod()
	var txt: String = {
		"high": "« T'es là ! T'es vraiment là ! »",
		"mid": "« Enfin ! Je commençais à parler tout seul. »",
		"low": "« Tu es {venu|venue}. Je n'étais plus sûr que tu viendrais. »"}[tone]
	open_dialog("Montpellier · gare Saint-Roch", txt,
		[{"label": "Le serrer dans tes bras.", "do": "epi:arrive:warm"}, {"label": "« Tu as grossi, le Sud te réussit. »", "do": "epi:arrive:joke"}], false)


func _epi_do(step: String, arg: String) -> void:
	match step:
		"arrive":
			epi["warmth"] = int(epi["warmth"]) + (1 if arg == "warm" else 0)
			epi["step"] = "meal"
			ui.toast("Yanis : « Viens, j'ai réservé en terrasse. » Suis-le jusqu'aux tables.", 6.0)
		"meal":
			if arg.ends_with("_warm"):
				epi["warmth"] = int(epi["warmth"]) + 1
			_epi_meal(int(arg))
		"photo_fail":
			_epi_take(int(arg))
		"photo_third":
			_epi_third()
		"music":
			_epi_music(arg)
		"chair":
			_epi_chair(arg)


func _epi_meal(n: int) -> void:
	var mem := "le premier soir où vous avez parlé de partir dans le Sud"
	if not camp.memories.is_empty():
		mem = str(camp.memories[0])
	match n:
		0, 1:
			stage.gesture("yanis", "g_wave")
			open_dialog("La terrasse", "« Je commande pour nous deux. Fais-moi confiance. »",
				[{"label": "Le laisser faire.", "do": "epi:meal:2"}, {"label": "« Tu as toujours eu mauvais goût. »", "do": "epi:meal:2"}], false)
		2:
			var ymm: NpcMotion = world.motion_of.get("yanis")
			if ymm != null:
				ymm.nod()
			open_dialog("La terrasse", "« Tu te souviens de %s ? »" % mem,
				[{"label": "En rire aux larmes.", "do": "epi:meal:3"}, {"label": "« Merci d'avoir attendu. »", "do": "epi:meal:3_warm"}], false)
		3:
			if not bool(yanis_chair.state().get("mtp", false)) and yanis_chair.mtp_dialog():
				return                   # il montre d'abord la chaise qu'il t'avait montrée au téléphone
			open_dialog("La terrasse", "« Mon balcon : si je sors une chaise, je ne peux plus ouvrir la porte. Mais regarde, avec deux chaises, ça passe, à condition de rentrer le ventre. »",
				[{"label": "Prendre la chaise de gauche.", "do": "epi:meal:4"}, {"label": "Promettre de ne jamais ouvrir cette porte.", "do": "epi:meal:4"}], false)
		4:
			epi["step"] = "beach"
			epi_stage.meal_end()       # il se lève et part devant, vers le trépied
			_epi_release()
			ui.toast("Yanis : « Allez, la mer ! J'ai pris le trépied. » Direction la plage, au bout de la place.", 7.0)


func _mtp_prompt(id: String) -> Array:
	var step: String = str(epi.get("step", ""))
	match id:
		"mtp_terrasse":
			return ["interact", "S'attabler avec Yanis"] if step == "meal" else ["", ""]
		"mtp_photo":
			return ["interact", "Lancer le retardateur"] if step == "beach" else ["", ""]
		"mtp_car":
			return ["interact", "Monter dans la voiture de Yanis"] if step == "car" else ["", ""]
		"mtp_chaise":
			return ["interact", "S'asseoir sur le balcon"] if step == "balcony" else ["", ""]
	return ["", ""]


func _mtp_spot(id: String) -> String:
	var step: String = str(epi.get("step", ""))
	match id:
		"mtp_terrasse":
			if step == "meal":
				_epi_meal_start()
				return "terrasse"
		"mtp_photo":
			if step == "beach":
				_epi_photo()
				return "photo"
		"mtp_car":
			if step == "car":
				_epi_car()
				return "car_yanis"
		"mtp_chaise":
			if step == "balcony":
				_epi_balcony_scene()
				return "chaise"
	return ""


func _epi_meal_start() -> void:
	# Yanis tire une chaise pour toi et s'assoit en face, puis la conversation commence
	if bool(epi.get("seated", false)):
		_epi_meal(1)
		return
	epi["seated"] = true
	busy = true
	player.controls_enabled = false
	await epi_stage.meal_intro()
	busy = false
	_epi_meal(1)


func _epi_take(n: int) -> void:
	# essais ratés du retardateur, joués sur la plage ; la carte montre la photo vraiment prise
	busy = true
	player.controls_enabled = false
	var tex: ImageTexture = await epi_stage.photo_take(n)
	await epi_stage.wait(0.8)
	busy = false
	var texts := ["Yanis lance le retardateur et part trop tard. Sur la photo : tes genoux, du sable, et Yanis, flou, à mi-course.",
		"Deuxième essai. Yanis glisse sur le sable en courant. Sur la photo : tu ris, il est par terre."]
	_card("Photo %d" % n, texts[n - 1], "failed%d" % n, ["On recommence !"], func(_i):
		epi["attempt"] = n
		epi_stage.after_photo()
		_epi_release(), tex)


func _epi_photo() -> void:
	var a := int(epi["attempt"])
	if a == 0:
		stage.gesture("yanis", "g_beckon")
		open_dialog("La plage", "« Retardateur, dix secondes. Place-toi à gauche. Non, l'autre gauche. »", [{"label": "Te placer et sourire.", "do": "epi:photo_fail:1"}], false)
	elif a == 1:
		open_dialog("La plage", "« Celle-là, c'est la bonne, je le sens. Je cours moins vite cette fois. »", [{"label": "Se mettre en place.", "do": "epi:photo_fail:2"}], false)
	else:
		open_dialog("La plage", "« Dernier essai. Cette fois, je pars au premier bip. »", [{"label": "Se mettre en place.", "do": "epi:photo_third"}], false)


func _epi_third() -> void:
	# troisième essai, joué sur la plage : la photo réussie… puis, selon la fin, Malo
	var id := int(camp.departure["ending"])
	busy = true
	player.controls_enabled = false
	_epi_photo_tex = await epi_stage.photo_take(3)
	await epi_stage.wait(1.4)
	match id:
		1:
			await epi_stage.malo_scene(1)
			busy = false
			_play_cards([{"title": "", "text": epi_stage.memories_text()},
				{"title": "La photo", "text": "Prise quelques secondes avant.", "photo": "ok", "tex": _epi_photo_tex}],
				func(): _show_ending(1))
			ui.fade_to(0.0, 0.8)           # l'écran noir laisse place aux cartes (fond opaque)
		2:
			await epi_stage.malo_scene(2)
			busy = false
			_play_cards([{"title": "", "text": "Yanis est tombé à ta place, en te tenant la manche. « Pas toi. Pas aujourd'hui. »"},
				{"title": "", "text": epi_stage.memories_text()}],
				func(): _epi_balcony())
			ui.fade_to(0.0, 0.8)
		_:
			busy = false
			epi["step"] = "car"
			epi_stage.after_photo()
			_epi_release()
			ui.toast("Personne n'a regardé la photo. Yanis : « On rentre ? Ma voiture est là-bas. »", 7.0)


func _epi_car() -> void:
	open_dialog("La voiture de Yanis", "« À toi l'honneur : choisis la musique. »",
		[{"label": "La radio locale, fenêtres ouvertes.", "do": "epi:music:radio"}, {"label": "Sa playlist d'il y a dix ans.", "do": "epi:music:playlist"},
			{"label": "Rien : le bruit de la mer suffit.", "do": "epi:music:silence"}], false)


func _epi_music(kind: String) -> void:
	epi["music"] = kind
	var tone := camp.tone()
	var m: String = {"radio": "Une chanson de plage grésille, un animateur annonce vingt-huit degrés. Yanis chante faux.",
		"playlist": "Dès les premières notes, vous hurlez les paroles. Il y a dix ans dans l'habitacle.", "silence": "Le vent, la mer, un goéland. Personne n'a besoin de parler."}[kind]
	var photo_text: String = {
		"high": "Vous êtes serrés l'un contre l'autre, ridicules, heureux. La photo est enfin réussie. Il l'a déjà mise en fond d'écran.",
		"mid": "Vous êtes de profil, un peu flous, mais ensemble. La photo est enfin réussie.",
		"low": "Vous êtes côte à côte, encore un peu raides, mais vous riez. Le silence d'avant ne tient pas devant la mer. « On va réapprendre », dit Yanis."}[tone]
	_play_cards([
		{"title": "Le retour", "text": "Vitres baissées, l'odeur du sel et du goudron chaud. " + m},
		{"title": "", "text": "Au feu rouge, Yanis te tend son téléphone sans un mot."},
		{"title": "La photo", "text": photo_text, "photo": "ok", "tex": _epi_photo_tex}],
		func(): _show_ending(3))


func _epi_balcony() -> void:
	_play_cards([{"title": "Quelques jours plus tard", "text": "Le soleil descend sur Montpellier. Sur le balcon, il y a maintenant deux chaises."}], func():
		_epi_balcony_move())


func _epi_balcony_move() -> void:
	busy = true
	await ui.fade_to(1.0, 0.6)
	world.rennes.extras["mtp_malo"].visible = false
	world.rennes.extras["yanis"].visible = false        # il n'est plus là
	var o: Vector3 = Transit.ZONES["montpellier"]["origin"]
	player.global_position = o + Vector3(-19.0, 0.3, -12.2)
	player.velocity = Vector3.ZERO
	var chair_to: Vector3 = (o + Vector3(-21.0, 0.6, -12.0)) - player.look_origin()     # on arrive face à la chaise vide
	player.rotation.y = atan2(-chair_to.x, -chair_to.z)
	player.set_pitch(atan2(chair_to.y, Vector2(chair_to.x, chair_to.z).length()))
	minutes = 19.0 * 60.0 + 30.0
	world.set_time(minutes)
	epi["step"] = "balcony"
	_refresh()
	await ui.fade_to(0.0, 0.6)
	busy = false
	_epi_release()
	ui.toast("Tu es sur le balcon évoqué dans son tout premier message.", 6.0)


func _epi_balcony_scene() -> void:
	var lead := "Deux chaises. La verte, au coussin rayé, est celle qu'il t'avait montrée au téléphone la veille d'un loyer. Une seule est occupée." if yanis_chair.shown() 		else "Deux chaises. Une seule est occupée."
	open_dialog("Le balcon", lead + " La porte s'ouvre sans difficulté, maintenant : il n'y a plus personne pour la bloquer.",
		[{"label": "T'asseoir sur ta chaise.", "do": "epi:chair:mine"}, {"label": "Poser la main sur l'autre chaise.", "do": "epi:chair:other"}], false)


func _epi_chair(which: String) -> void:
	var tg := "Tu t'assois face à la mer. Le dossier d'à côté reste vide, tourné vers le même horizon." if which == "mine" else "Le bois est encore tiède. Tu restes longtemps comme ça, la main sur le dossier."
	_play_cards([{"title": "", "text": tg}], func(): _show_ending(2))


func _show_ending(id: int) -> void:
	epi["step"] = "end"
	camp.departure["ending"] = id
	SaveManager.record_ending(id)
	var data := {
		1: ["FIN 1 — La dernière photo", "Le protagoniste meurt. Il avait %s, un ami, et une photo prise quelques secondes avant." % Campaign.fmt(camp.money)],
		2: ["FIN 2 — À ta place", "Yanis est mort pour toi. Sur le balcon évoqué dans son tout premier message, il y a deux chaises. Une seule est occupée."],
		3: ["FIN 3 — Plein Sud", ("Tu as %s" % Campaign.fmt(camp.money)) + ", un ami, une vue sur la mer. Il y a deux chaises sur le balcon, et tout le monde peut ouvrir la porte, avec un peu d'adresse."]}
	_card(data[id][0], data[id][1], "", ["Menu principal", "Reprendre avant le départ"], func(i):
		if i == 0:
			go_to_menu()
		else:
			resume_before_departure())
	ending_reached.emit(id)


func resume_before_departure() -> void:
	# Recharge la partie telle qu'elle était juste avant le départ (le fichier d'emplacement n'a pas bougé).
	if SaveManager.active_slot > 0:
		var info := SaveManager.read_slot(SaveManager.active_slot)
		if info["status"] == "ok":
			SaveManager.current_data = info["data"]
	get_tree().paused = false
	Chargement.go(get_tree(), "res://scenes/main.tscn")


func _door_use() -> String:
	var d: Dictionary = camp.door
	var keys := inventory.count("cles") > 0
	if bool(d["locked"]):
		if keys:
			d["locked"] = false
			ui.toast("Tu déverrouilles la porte avec tes clés.", 3.0)
			GameSettings.play_sfx("click")
		else:
			ui.toast("La porte est verrouillée. Il te faut les clés du studio.", 3.5)
			GameSettings.play_sfx("nope")
		_refresh()
		return "door"
	if bool(d["open"]):
		_door_do("close")
		return "door"
	if keys:
		open_dialog("Porte du studio", "La porte est fermée.", [{"label": "L'ouvrir.", "do": "door:open"},
			{"label": "La fermer à clé (personne n'entre).", "do": "door:lock"}, {"label": "Laisser.", "do": "close"}])
	else:
		_door_do("open")
	return "door"


func _door_swing_blocked() -> bool:
	# Le battant fermé occupe x de -0,6 à 0,6 sur z = -1,1 : refuser de le fermer sur le joueur.
	var p := player.global_position
	return absf(p.x) < 0.6 + 0.4 and absf(p.z + 1.1) < 0.35 + 0.1


func _door_do(what: String) -> void:
	var d: Dictionary = camp.door
	match what:
		"open":
			d["open"] = true
			ui.toast("Tu ouvres la porte du studio.", 2.5)
		"close":
			if _door_swing_blocked():
				ui.toast("Tu es dans le passage : la porte ne se ferme pas.", 2.5)
				GameSettings.play_sfx("nope")
				return
			d["open"] = false
			ui.toast("Tu fermes la porte du studio.", 2.5)
		"lock":
			d["open"] = false
			d["locked"] = true
			ui.toast("Tu fermes la porte à clé. Personne ne peut entrer, ni tirer à travers le mur.", 4.0)
	world.set_door(bool(d["open"]))
	GameSettings.play_sfx("click")
	_refresh()


func _commissariat() -> void:
	var p: Dictionary = camp.police
	if p["summon_status"] == "pending" and day == int(p["summon_day"]):
		if minutes < float(Balance.SUMMON_HOUR) * 60.0:
			ui.toast("L'accueil : « Votre audition est à partir de %d h. Revenez plus tard. »" % Balance.SUMMON_HOUR, 5.0)
			return
		var lines := camp.police_summon_lines()
		var txt := "L'enquêteur ouvre un dossier. " + (" ".join(lines) if not lines.is_empty() else "Il n'a pas grand-chose pour l'instant.")
		open_dialog("Audition", txt, [{"label": "Tout nier.", "do": "summon:deny"}, {"label": "Coopérer en partie.", "do": "summon:cooperate"},
			{"label": "Demander un avocat (−%s)." % Campaign.fmt(Balance.SUMMON_LAWYER), "do": "summon:lawyer"}], false)
		return
	ui.toast("Accueil : « Aucune convocation pour vous aujourd'hui. »", 4.0)


func _gull(text: String) -> String:
	# Écho de mouette : une mouette invisible répond à certaines répliques.
	if camp.fx_active("mouette", Campaign.abs_time(day, minutes)):
		_gull_count += 1
		if _gull_count % 2 == 1:
			GameSettings.play_sfx("gull")
			return text + "  (Une mouette invisible répond : « Couiiic ! »)"
	return text


func talk_extra(id: String) -> String:
	if high.is_high() and (id.begins_with("foule_") or id.begins_with("pieton_")):
		ui.toast(HIGH_PASSERBY[randi() % HIGH_PASSERBY.size()], 5.0)          # quand tu planes, la rue te répond bizarrement
		return "talk"
	if id.begins_with("police"):
		camp.police_seen += 1
		var greet := "Bonjour" if minutes < 18.0 * 60.0 and minutes >= 6.0 * 60.0 else "Bonsoir"
		if inventory.count("brume") > 0 and not epilogue:
			# de la weed sur toi : le policier te soupçonne, et 1 chance sur 4 de passer à la fouille
			_attend(id, 4.0)
			camp.police["suspicion"] = int(camp.police["suspicion"]) + 1
			ui.toast("Policier : « %s. Vous avez l'air {nerveux|nerveuse}. Qu'est-ce que vous transportez ? »" % greet, 5.0)
			GameSettings.play_sfx("nope")
			if _roll(search_chance()):
				_search(id)
			return "police"
		var lines: Array = []
		match int(camp.police["level"]):
			1:
				lines = ["Policier : « Vous êtes {le jeune|la jeune} de l'autre jour, près du parvis. On se reverra sûrement. »",
					"Policière : « On a votre visage en tête. Soyez sage. »"]
			2:
				lines = ["Policier : « On a discuté avec du monde dans le quartier. Beaucoup de gens parlent de vous. »",
					"Policière : « Une convocation ne devrait plus tarder, restez joignable. »"]
			3:
				lines = ["Policier : « Le dossier avance. Ne quittez pas la ville. »", "Policière : « Vous avez fait le bon choix de venir. Ou pas. »"]
		_attend(id, 3.5, "g_wave")
		if lines.is_empty():
			npc_say(id)                       # ronde ordinaire : chaque agent a sa voix et ses répliques
		else:
			ui.toast(_gull(lines[(camp.police_seen - 1) % lines.size()]), 5.0)
		GameSettings.play_sfx("click")
		return "police"
	if id.begins_with("pieton_"):
		_attend(id, 3.0)
		var rec: String = concert.recall_for(id)
		if rec != "":
			ui.toast(rec, 7.0)
			return "concert_souvenir"
		if not life.is_talking(id) and npc_say(id):
			return "pieton"
		var said: String = {
			"pieton_pressee": "Passante : « Pardon, pardon, mon métro est à quai ! »",
			"pieton_habituee": "Passante : « La 4 essore mal, prenez la 2. »",
			"pieton_client": "Passant : « Je fais vite, j'ai juste une machine. »",
			"pieton_claire": "Passante : « Excusez-moi, on discute… »",
			"pieton_malik": "Passant : « On se connaît ? Ah non. Bonne journée ! »",
			"pieton_fleuriste": "Fleuriste : « Les tulipes sont arrivées ce matin. Quatre euros la botte. »",
			"pieton_hesitant": "Passant : « Je cherche quelque chose pour ma mère… je ne sais jamais quoi prendre. »"}.get(id, "Passant : « Excusez-moi, mon train part. »")
		if life.is_talking(id):
			said = "Passante : « Une seconde, on discute… »" if id == "pieton_claire" else "Passant : « Une seconde, on discute… »"
		ui.toast(said, 4.0)
		GameSettings.play_sfx("click")
		return "pieton"
	if id.begins_with("foule_") and npc_say(id):
		return "foule"
	if id == "yanis":
		ui.toast({"arrive": "Yanis : « Viens, la terrasse est par là ! »", "meal": "Yanis : « Assieds-toi, j'ai commandé pour deux. »", "beach": "Yanis : « Direction la plage, j'ai pris le trépied. »",
			"car": "Yanis : « On rentre ? Je te laisse choisir la musique. »"}.get(str(epi.get("step", "")), "Yanis : « Profite. On a tout le temps, maintenant. »"), 4.0)
		return "yanis"
	if id == "ines":
		_ines_talk()
		return "ines"
	if id == "nino":
		var nl: String = concert.nino_line()
		if nl != "":
			_attend("nino", 3.0)
			ui.toast(nl, 5.0)
			return "nino_concert"
		_nino_talk()
		return "nino"
	return ""


func _ines_talk() -> void:
	var f: Dictionary = camp.friends["ines"]
	f["visit_day"] = day
	if not f["met"]:
		open_dialog("Inès", "Salut ! Tu dois être celui dont on parle. Moi c'est Inès. Ici on s'entraide, mais je compte sur la parole donnée.",
			[{"label": "Content de te rencontrer.", "do": "ines_met:warm"}, {"label": "On verra comment ça se passe.", "do": "ines_met:cool"}])
		return
	var intro := "Inès : « Alors, ça avance ? »"
	if camp.promise_open("ines_rdv") and day == int(_promise_due("ines_rdv")) and minutes < 18.0 * 60.0:
		camp.keep_promise("ines_rdv")
		f["trust"] = int(f["trust"]) + 2
		camp.decide("ines_promise_kept", day, "Tu es {venu|venue} voir Inès comme promis.")
		intro = "Inès : « Tu es {venu|venue} ! Tu as tenu parole, merci. Ça ne m'arrive pas souvent. »"
		_refresh()
	var choices: Array = []
	if day >= int(f["locked_until"]) and int(f.get("last_help", 0)) != day and camp.accepted_key() != "" and str(camp.demands[camp.accepted_key()]["special"]) == "":
		choices.append({"label": "Peux-tu livrer ma demande ? (elle garde 10 %)", "do": "friend_help:ines"})
	if not f["cafe"] and (int(f["trust"]) >= 2 or int(f["helps"]) >= 1):
		choices.append({"label": "On prend un café sur le quai ?", "do": "ines_cafe"})
	if day < int(f["locked_until"]):
		intro = "Inès : « Je t'ai attendu l'autre jour. Laisse-moi quelques jours. »"
	choices.append({"label": "À plus tard.", "do": "close"})
	open_dialog("Inès", intro, choices)


func _nino_talk() -> void:
	var f: Dictionary = camp.friends["nino"]
	f["visit_day"] = day
	if not f["met"]:
		open_dialog("Nino", "Yo ! Nino. Je connais tout le monde ici. Un besoin ? Dis, je gère. Toujours. Enfin… presque toujours.",
			[{"label": "Ça me plaît, ton énergie.", "do": "nino_met:fun"}, {"label": "Tu promets beaucoup.", "do": "nino_met:careful"}])
		return
	var intro := "Nino : « Alors, on fait quoi ? »"
	if camp.promise_open("nino_rdv") and day == int(_promise_due("nino_rdv")):
		camp.keep_promise("nino_rdv")
		camp.decide("nino_promise_kept", day, "Tu es {venu|venue} retrouver Nino comme prévu.")
		intro = "Nino : « T'es là ! J'avais dit que tu viendrais, ils ne me croyaient pas ! »"
		_refresh()
	var choices: Array = []
	if int(f.get("last_help", 0)) != day and camp.accepted_key() != "" and str(camp.demands[camp.accepted_key()]["special"]) == "":
		choices.append({"label": "Peux-tu livrer ma demande ?", "do": "friend_help:nino"})
	if not f["scene"]:
		choices.append({"label": "On regarde la place depuis la terrasse ?", "do": "nino_scene"})
	choices.append({"label": "À plus tard.", "do": "close"})
	open_dialog("Nino", intro, choices)


func _promise_due(id: String) -> int:
	for p in camp.promises:
		if p["id"] == id and p["status"] == "open":
			return int(p["due_day"])
	return -1


# ---------- dialogues ----------

func open_dialog(speaker: String, text: String, choices: Array, cancel := true) -> void:
	if dialog_open:
		return
	_dialog = {"speaker": speaker, "choices": choices, "cancel": cancel}
	dialog_open = true
	_face_speaker(speaker)
	_story_moment(speaker, text)
	player.controls_enabled = false
	_set_mouse(false)
	var labels: Array = []
	for c in choices:
		labels.append(c["label"])
	ui.show_dialog(speaker, _gull(text), labels)


var _malo_idle_t := 6.0
var _attend_until := {}         # clé -> temps (s) jusqu'auquel le PNJ fait face au joueur
var _idle_t := {}               # clé -> compte à rebours du prochain geste d'attente
var _greet_cd := {}             # clé -> prochain salut possible
# Activités d'attente visibles de loin : [geste, accessoire, délai min, délai max]
const IDLE_PROFILES := {
	"laverie": [["g_cross_arms", "", 10.0, 22.0], ["g_phone", "phone", 16.0, 30.0]],
	"arret": [["g_phone", "phone", 8.0, 18.0], ["g_cross_arms", "", 14.0, 26.0]],
	"nora": [["g_phone", "phone", 10.0, 24.0], ["g_shrug", "", 18.0, 34.0]],
	"theo": [["g_cross_arms", "", 10.0, 22.0], ["g_phone", "phone", 14.0, 28.0]],
	"yanis": [["g_phone", "phone", 12.0, 26.0], ["g_cross_arms", "", 16.0, 30.0]],
	"ines": [["g_phone", "phone", 12.0, 26.0], ["g_shrug", "", 20.0, 36.0]],
	"nino": [["g_shrug", "", 12.0, 24.0], ["g_cross_arms", "", 14.0, 28.0]],
	"mtp_malo": [["g_notebook", "notebook", 12.0, 24.0]],
	"lena": [["g_phone", "phone", 10.0, 24.0], ["g_shrug", "", 16.0, 30.0]],
	"yoann": [["g_cross_arms", "", 10.0, 22.0], ["g_phone", "phone", 14.0, 28.0]],
	"sam": [["g_phone", "phone", 12.0, 26.0], ["g_cross_arms", "", 16.0, 30.0]],
	"ruben": [["g_cross_arms", "", 12.0, 24.0], ["g_shrug", "", 18.0, 32.0]],
}
const GREETERS := ["yanis", "ines", "nino", "nora", "theo", "laverie"]


func _attend(key: String, seconds: float, gesture := "") -> void:
	# Le PNJ fait face au joueur un moment et, si demandé, joue un geste (ex. policier qui tend la main).
	if life != null and life.has(key):
		life.hold(key, seconds)       # il finit son pas et s'arrête avant de se tourner vers toi
	var mot: NpcMotion = world.motion_of.get(key)
	if mot == null:
		return
	_attend_until[key] = Time.get_ticks_msec() / 1000.0 + seconds
	if gesture != "" and not mot.is_gesturing():
		mot.hide_all_props()
		mot.play_gesture(gesture)


func _update_idle_activities(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for key in IDLE_PROFILES:
		var mot: NpcMotion = world.motion_of.get(key)
		var n: Node3D = world.actor(key)
		if mot == null or n == null or mot.tree == null or not n.is_visible_in_tree():
			continue
		if player.global_position.distance_to(n.global_position) > 28.0:
			continue
		# salut quand le joueur arrive et qu'il le regarde
		if GREETERS.has(key) and now >= float(_greet_cd.get(key, 0.0)) and not mot.is_gesturing() and not dialog_open and mot.speed < 0.3:
			var to: Vector3 = n.global_position - player.global_position
			if Vector2(to.x, to.z).length() < 7.5 and player.look_dir().dot(to.normalized()) > 0.5:
				_greet_cd[key] = now + 90.0
				_attend(key, 2.5, "g_wave")
				continue
		if mot.is_gesturing() or mot.face_interest or dialog_open or npc_ai.has(key) or mot.speed > 0.3:
			continue
		_idle_t[key] = float(_idle_t.get(key, randf_range(3.0, 12.0))) - delta
		if _idle_t[key] <= 0.0:
			var prof: Array = IDLE_PROFILES[key]
			var pick: Array = prof[randi() % prof.size()]
			_idle_t[key] = randf_range(float(pick[2]), float(pick[3]))
			mot.hide_all_props()
			if str(pick[1]) != "":
				mot.show_prop(str(pick[1]), true)
			if mot.play_gesture(str(pick[0])) and str(pick[1]) != "":
				_hide_prop_when_done(mot, str(pick[1]))


func _hide_prop_when_done(mot: NpcMotion, prop_name: String) -> void:
	await mot.gesture_finished
	if is_instance_valid(mot):
		mot.show_prop(prop_name, false)


func _update_malo_activity(delta: float) -> void:
	# Quand il attend sur le quai, Malo consulte son téléphone de temps en temps (activité visible de loin).
	var mot: NpcMotion = world.motion_of.get("malo")
	var n: Node3D = world.actor("malo")
	if mot == null or n == null or not n.is_visible_in_tree() or mot.tree == null:
		return
	if mot.is_gesturing() or mot.face_interest or dialog_open or npc_ai.has("malo") or mot.speed > 0.3:
		return
	if player.global_position.distance_to(n.global_position) > 30.0:
		return
	_malo_idle_t -= delta
	if _malo_idle_t <= 0.0:
		_malo_idle_t = randf_range(14.0, 28.0)
		_malo_gesture("g_phone", "phone")


func _update_speaker_focus() -> void:
	# Le personnage qui parle écoute le joueur : il se tourne vers lui, le regarde et acquiesce.
	var who := ""
	if dialog_open:
		for k in world.npc_tag:
			if is_instance_valid(world.npc_tag[k]) and str(world.npc_tag[k].text) == ui.dialog_speaker:
				who = k
				break
		if who == "":
			for k in world.motion_of:
				var a: Node3D = world.actor(k)
				if a != null:
					for c in a.get_children():
						if c is Label3D and str(c.text) == ui.dialog_speaker:
							who = k
	for k in world.motion_of:
		var m: NpcMotion = world.motion_of[k]
		var on: bool = (k == who)
		var attending: bool = float(_attend_until.get(k, 0.0)) > Time.get_ticks_msec() / 1000.0
		var mate: Node3D = life.social_target(k) if life != null and not (on or attending) else null   # passants qui se parlent
		world.talking[k] = on or mate != null
		m.talking = on or mate != null
		m.face_interest = on or attending or mate != null
		m.listening = on or attending or mate != null
		m.interest = player if (on or attending) else mate


# ---------- moments de l'histoire : cinématique et voix ----------

var _voice_player: AudioStreamPlayer
var _cine_cam: Camera3D
var _cine_cam_tw: Tween
var voice_key := ""                 # dernière réplique jouée (ou cherchée) : clé du fichier de voix


func _story_moment(speaker: String, text: String) -> void:
	# Un dialogue qui fait avancer l'histoire passe en cinématique ; la réplique est dite si sa voix existe.
	if not Voices.is_story(speaker):
		_cine_end()
		_play_voice(Voices.voice_of(speaker), text)       # toute personne qui parle a sa voix ; la cinématique reste pour l'histoire
		return
	ui.set_cinematic(true)
	_cine_shot(speaker)
	_play_voice(Voices.voice_of(speaker), text)


func _play_voice(voice: String, text: String) -> void:
	if _voice_player == null:
		_voice_player = AudioStreamPlayer.new()
		_voice_player.bus = "Master"
		add_child(_voice_player)
	_voice_player.stop()
	voice_key = ""
	if voice == "":
		return
	var said := Voices.spoken(text, hero_kind)
	if said == "":
		return
	voice_key = Voices.key(voice, said)
	Voices.capture(voice_key, voice, said)
	var st := Voices.stream(voice_key)
	if st != null:
		_voice_player.pitch_scale = voice_pitch
		_voice_player.stream = st
		_voice_player.play()


func say_line(text: String) -> void:
	# Réplique affichée hors dialogue (« Nom : « … » ») : la voix du personnage, si elle existe.
	if dialog_open or _toast_voice_off:
		return
	var who := Voices.speaker_of_line(text)
	if who == "" or Voices.voice_of(who) == "":
		return
	_play_voice(Voices.voice_of(who), text.substr(text.find("«")))


func voice_playing() -> bool:
	return _voice_player != null and _voice_player.playing


func _speaker_node(speaker: String) -> Node3D:
	for key in world.npc_tag:
		var n: Node3D = world.actor(key)
		if n != null and is_instance_valid(world.npc_tag[key]) and str(world.npc_tag[key].text) == speaker:
			return n
	return null


func _cine_shot(speaker: String) -> void:
	# Plan serré sur le visage de celui qui parle, légèrement de biais, avec une lente avancée.
	# Au téléphone (personne à côté), on reste dans les yeux du joueur.
	var n := _speaker_node(speaker)
	if n == null:
		return
	var head: Vector3 = n.global_position + Vector3(0, 1.62, 0)
	var eye: Vector3 = player.look_origin()
	var flat := Vector3(head.x - eye.x, 0.0, head.z - eye.z)
	var dist := flat.length()
	if dist > 6.0 or dist < 0.4:
		return
	var dir := flat / dist
	var right := dir.cross(Vector3.UP).normalized()
	var from := eye + dir * clampf(dist - 1.35, 0.0, dist * 0.6) + right * 0.38 + Vector3(0, -0.04, 0)
	if _cine_cam == null:
		_cine_cam = Camera3D.new()
		world.add_child(_cine_cam)
	_cine_cam.fov = 40.0
	_cine_cam.global_position = from
	_cine_cam.look_at(head + Vector3(0, -0.06, 0), Vector3.UP)
	_cine_cam.make_current()
	if player.viewmodel != null:
		player.viewmodel.visible = false
	if _cine_cam_tw != null and _cine_cam_tw.is_valid():
		_cine_cam_tw.kill()
	_cine_cam_tw = create_tween()
	_cine_cam_tw.tween_property(_cine_cam, "global_position", from + dir * 0.18, 9.0).set_trans(Tween.TRANS_SINE)


func _cine_end_if_idle() -> void:
	if not dialog_open:
		_cine_end()


func _cine_end() -> void:
	if stage != null:
		stage.release_all()
	if _voice_player != null:
		_voice_player.stop()
	if ui.cinematic():
		ui.set_cinematic(false)
	if _cine_cam != null and _cine_cam.current:
		if _cine_cam_tw != null and _cine_cam_tw.is_valid():
			_cine_cam_tw.kill()
		player.cam.make_current()
		if player.viewmodel != null:
			player.viewmodel.visible = player.view_mode == 0


func _face_speaker(speaker: String) -> void:
	# Le regard du joueur se pose sur le visage de celui qui parle (si c'est un personnage proche).
	for key in world.npc_tag:
		var n: Node3D = world.actor(key)
		if n == null or not is_instance_valid(world.npc_tag[key]) or str(world.npc_tag[key].text) != speaker:
			continue
		var head: Vector3 = n.global_position + Vector3(0, 1.62, 0)
		var to: Vector3 = head - player.look_origin()
		if Vector2(to.x, to.z).length() > 6.0:
			return
		var yaw := atan2(-to.x, -to.z)
		var pit := atan2(to.y, Vector2(to.x, to.z).length())
		var y0: float = player.rotation.y
		var p0: float = player.pitch
		var tw := create_tween()
		tw.tween_method(func(k: float):
			player.rotation.y = lerp_angle(y0, yaw, k)
			player.set_pitch(lerpf(p0, pit, k)), 0.0, 1.0, 0.35)
		return


func choose_dialog(i: int) -> void:
	if not dialog_open or i < 0 or i >= _dialog["choices"].size():
		return
	var pick: Dictionary = _dialog["choices"][i]
	# Le curseur reste libre entre deux répliques : on ne recapture la souris (ce qui la recentre) que si la suite n'ouvre plus rien.
	_close_dialog(true)
	_do(str(pick["do"]))
	if not dialog_open:
		_resume_after_dialog()


func _resume_after_dialog() -> void:
	if fitting_open:
		return                                  # la cabine garde la main : curseur libre, joueur figé
	_release_controls()


func _close_dialog(keep_cursor := false) -> void:
	if not dialog_open:
		return
	dialog_open = false
	ui.hide_dialog()
	_cine_end_if_idle.call_deferred()
	if not keep_cursor:
		_resume_after_dialog()


func answer_choice(nid: String, idx: int) -> void:
	var n: Dictionary = camp.notif(nid)
	if n.is_empty() or bool(n.get("answered", true)) or idx < 0 or idx >= n["choices"].size():
		return
	var action := str(n["choices"][idx]["do"])
	if action.begins_with("malo_refund") and camp.money < int(round(float(camp.malo["paid"]) * (1.5 if int(camp.malo["stage"]) >= 2 else 1.0))):
		ui.toast("Tu n'as pas assez pour le rembourser.", 3.5)
		GameSettings.play_sfx("nope")
		return
	camp.answer_notif(nid)
	_do(action)
	_refresh()


func _money_event(before: int) -> void:
	if camp.money != before:
		money_changed.emit(camp.money, camp.money - before)


func _do(action: String) -> void:
	var parts := action.split(":")
	var a: String = parts[0]
	var arg: String = parts[1] if parts.size() > 1 else ""
	var arg2: String = parts[2] if parts.size() > 2 else ""
	var before := camp.money
	match a:
		"close":
			pass
		"dette":
			_dette_choice(arg)
		"shop":
			_shop_buy(arg, int(arg2))
		"street":
			_street_choice(arg, int(arg2))
		"impr":
			_imprevu_choice(arg, arg2, int(parts[3]) if parts.size() > 3 else 0)
		"chair":
			yanis_chair.do(arg)
		"sleep_go":
			_sleep_sequence()
		"wake_save":
			_wake_save()
		"yc":
			if arg == "pick":
				_yc_pick(int(arg2))
			elif _yc.is_empty():
				pass
			else:
				_yc_show()
		"rest":
			_rest(float(arg))
		"search_go":
			if _search_cop != "":
				stage.gesture(_search_cop, "g_take")          # il fouille : le geste se voit
			var carried := inventory.count("brume")
			camp.reconcile(carried, day)
			camp.take(camp.total_qty(), -1)
			_sync_stock()
			camp.money -= SEARCH_FINE
			camp.police["searches"] = int(camp.police["searches"]) + 1
			camp.decide("police_search", day, "Fouillé par la police avec de la weed sur toi.")
			_add_minutes(SEARCH_MINUTES)
			ui.toast("Fouille : %d unité(s) saisie(s), amende de %s, trente minutes perdues." % [carried, Campaign.fmt(SEARCH_FINE)], 8.0)
		"arrest_go":
			_arrest_sequence()
		"contract":
			_contract_do(arg, int(arg2))
		"pc":
			_laptop_do(arg, arg2)
		"hire":
			if camp.hire_courier(arg, day):
				ui.toast("%s livrera désormais tes commandes, chaque matin, avec ton stock (%d %% par vente)." % [Balance.COURIERS[arg]["name"], int(round(float(Balance.COURIERS[arg]["rate"]) * 100.0))], 6.0)
		"grow":
			_grow_do(arg)
		"first_sale":
			_first_sale_seen = true
			try_sell_for("laverie")
			_missions_check.call_deferred()      # première vente faite : Maryse peut écrire
		"door":
			_door_do(arg)
		"ines_met":
			camp.friends["ines"]["met"] = true
			camp.friends["ines"]["trust"] = 1 if arg == "warm" else 0
			camp.decide("ines_met", day, "Rencontre avec Inès.")
			ui.toast("Inès : « Si tu as besoin d'un coup de main, passe me voir. Mais viens quand tu dis que tu viens. »", 6.0)
		"nino_met":
			camp.friends["nino"]["met"] = true
			camp.friends["nino"]["met_day"] = day
			camp.add_notif("concert_invite", "Nino", "Nino", "Demain soir, concert sur l'esplanade Charles-de-Gaulle. Je tiens le bord de scène. Viens pour la dernière chanson, à partir de 20 h : tu vas entendre le quartier chanter.")
			ui.notify_message()
			camp.decide("nino_met", day, "Rencontre avec Nino.")
			ui.toast("Nino : « Dis oui d'abord, on s'organise après ! C'est ma devise. »", 6.0)
		"ines_rdv_yes":
			camp.add_promise("ines_rdv", "ines", day, "Passer voir Inès à République avant 18 h")
			ui.toast("Tu promets à Inès de passer avant 18 h.", 4.0)
		"ines_rdv_no":
			camp.decide("ines_rdv_declined", day, "Tu as refusé le rendez-vous d'Inès.")
		"nino_rdv_yes":
			camp.add_promise("nino_rdv", "nino", day, "Retrouver Nino à Sainte-Anne ce soir")
			ui.toast("Tu dis oui à Nino. On verra bien.", 4.0)
		"nino_rdv_no":
			camp.decide("nino_rdv_declined", day, "Tu as refusé le plan de Nino.")
		"ines_cafe":
			camp.friends["ines"]["cafe"] = true
			camp.friends["ines"]["trust"] = int(camp.friends["ines"]["trust"]) + 1
			camp.decide("ines_cafe", day, "Un café sur le quai avec Inès, sans rien attendre.")
			camp.memories.append("le café sur les quais avec Inès, un jour de pluie fine")
			ui.toast("Vous parlez des quais, de sa sœur au bout de la France, de ce qu'on laisse derrière soi. Aucun billet n'a changé de main. Tu repars plus léger.", 9.0)
		"nino_scene":
			camp.friends["nino"]["scene"] = true
			camp.decide("nino_scene", day, "Un moment sur la terrasse avec Nino, sans rien vendre.")
			camp.memories.append("la terrasse de Sainte-Anne avec Nino, à regarder les gens passer")
			stage.face_player("nino", 8.0, "g_hand_out")
			ui.toast("Nino : « Lui, là ? Espion à la retraite. Elle ? Championne de pétanque. Et le monsieur au chapeau… il fuit sa belle-mère depuis 1998. »", 9.0)
		"friend_help":
			_friend_help(arg)
		"alone_respect":
			camp.left_alone_choice(arg, true, day)
			ui.toast("Tu respectes sa demande. Il ne t'écrira plus pour commander.", 5.0)
		"alone_ignore":
			camp.left_alone_choice(arg, false, day)
			ui.toast("Tu continues.", 4.0)
		"malo_refund", "malo_meet", "malo_promise", "malo_ignore":
			var r := camp.malo_choice(a, day)
			ui.toast(str(r["text"]), 6.0)
		"map":
			call_deferred("open_map", arg)
		"fit_enter":
			call_deferred("enter_fitting")
		"seed_buy":
			_buy_seed(arg)
		"buy_confirm":
			var cb := _pending_purchase
			_pending_purchase = Callable()
			if cb.is_valid():
				cb.call()
		"buy_cancel":
			_pending_purchase = Callable()
		"malo_page_rire":
			malo_page.laugh()
		"malo_m":
			var r2 := camp.malo_meeting(arg, day)
			ui.toast(("Malo : " if str(r2["text"]).begins_with("«") else "") + str(r2["text"]), 7.0)
			if arg == "mock":
				stage.onlookers(player.global_position, 12.0, 6.0)     # les passants se retournent
			var mm: NpcMotion = world.motion_of.get("malo")
			if mm != null:
				match arg:
					"apology":
						mm.nod()
						_malo_gesture("g_notebook", "notebook")
					"explain":
						mm.nod()
					"mock":
						mm.shake_head()
						mm.look_away(1.4)
		"malo_ret":
			var r4 := camp.malo_return_choice(arg, day)
			if not r4["ok"]:
				ui.toast(str(r4["text"]), 3.5)
				GameSettings.play_sfx("nope")
			else:
				var txts := {"pay": "« Affaire classée. »", "sorry": "« Je note. Je ne promets rien. »",
					"defy": "« Très bien. Je note aussi ça. »", "walk": ""}
				if world.motion_of.has("malo"):
					match arg:
						"pay":
							_malo_gesture("g_count_money", "")
						"sorry":
							world.motion_of["malo"].look_away(1.2)
						"defy":
							_malo_gesture("g_notebook", "notebook")
				ui.toast(str(txts.get(arg, "")), 8.0)
		"police_witness":
			camp.customers["laverie"]["trust"] = clampf(float(camp.customers["laverie"]["trust"]) + (6.0 if arg == "thanks" else -10.0), 0.0, 100.0)
			camp.decide("police_witness_reply_" + arg, day, "Ta réponse à Loïc après son interrogatoire : %s." % ("merci" if arg == "thanks" else "reproche"))
			ui.toast("Loïc : « %s »" % ("Entre nous, ça reste ici." if arg == "thanks" else "Je fais ce que je peux, hein."), 5.0)
		"police_inc":
			_add_minutes(10.0 if arg == "run" else 20.0)
			if arg == "run":
				camp.customers["laverie"]["trust"] = maxf(0.0, float(camp.customers["laverie"]["trust"]) - 5.0)
			ui.toast("La patrouille te laisse partir, pour cette fois. Ils ont noté ton visage.", 7.0)
		"police_witness":
			camp.customers["laverie"]["trust"] = clampf(float(camp.customers["laverie"]["trust"]) + (6.0 if arg == "thanks" else -10.0), 0.0, 100.0)
			camp.decide("police_witness_reply_" + arg, day, "Ta réponse à Loïc après son interrogatoire : %s." % ("merci" if arg == "thanks" else "reproche"))
			ui.toast("Loïc : « %s »" % ("Entre nous, ça reste ici." if arg == "thanks" else "Je fais ce que je peux, hein."), 5.0)
		"police_inc":
			_add_minutes(10.0 if arg == "run" else 20.0)
			if arg == "run":
				camp.customers["laverie"]["trust"] = maxf(0.0, float(camp.customers["laverie"]["trust"]) - 5.0)
			ui.toast("La patrouille te laisse partir, pour cette fois. Ils ont noté ton visage.", 7.0)
		"police_ctrl":
			var carried := inventory.count("brume")
			var res := camp.police_control(carried, day)
			if arg == "lie" and carried >= Balance.CONTROL_CARRY:
				camp.money -= Balance.CONTROL_FINE
				res["fine"] = int(res["fine"]) + Balance.CONTROL_FINE
			if int(res["seized"]) > 0:
				camp.take(int(res["seized"]), -1)
				_sync_stock()
			_add_minutes(float(res["minutes"]))
			ui.toast("Contrôle : amende de %s%s. Quarante-cinq minutes perdues." % [Campaign.fmt(int(res["fine"])), (", %d unités saisies" % int(res["seized"])) if int(res["seized"]) > 0 else ""], 8.0)
		"summon":
			var rs := camp.police_summon_resolve(arg, day)
			_add_minutes(float(rs["minutes"]))
			ui.toast("%s Amende : %s. Tu sors du commissariat deux ou trois heures plus tard." % [rs["text"], Campaign.fmt(int(rs["fine"]))], 10.0)
		"plant_go":
			_plant_go(arg)
		"plant_one":
			_plant_second(arg)
		"confide_yes":
			camp.confide(day)
			ui.toast("Yanis : « … Ne bouge pas. Dis-moi à quoi il ressemble. »\nTu lui décris l'écharpe verte et le carnet qu'il ne quitte jamais.", 9.0)
		"confide_no":
			camp.decide("silent_yanis", day, "Tu n'as rien dit à Yanis des menaces de Malo.")
			ui.toast("Tu dis que tout va bien.\nYanis : « D'accord. Je te crois… à moitié. »", 6.0)
		"depart_yes":
			camp.accept_departure(day)
			_snapshot_depart()
			ui.toast("Date fixée : jour %d. Ta partie est sauvegardée. La veille au soir, tu auras une dernière soirée libre." % int(camp.departure["day"]), 8.0)
		"depart_no":
			camp.decline_departure(day)
			ui.toast("Tu préfères continuer encore un peu.\nYanis : « J'attends. Mais pas éternellement. »", 7.0)
		"train_go":
			_start_epilogue()
		"epi":
			_epi_do(arg, arg2)
		"nr_hire":
			if camp.nourrice_hire(arg, day):
				ui.toast("%s accepte de garder ton stock. %s prélevés chaque semaine." % [Balance.NOURRICES[arg]["keeper"], Campaign.fmt(int(Balance.NOURRICES[arg]["weekly"]))], 6.0)
			else:
				ui.toast("Pas assez d'argent pour la mise en place.", 3.5)
				GameSettings.play_sfx("nope")
		"nr_dep":
			camp.reconcile(inventory.count("brume"), day)
			var n := camp.nourrice_deposit(arg, int(arg2), day)
			_sync_stock()
			ui.toast("Tu déposes %d unité(s)." % n if n > 0 else "Rien à déposer (stock vide, capacité pleine ou service suspendu).", 3.5)
		"nr_wd":
			var want := mini(int(arg2), inventory.room("brume"))
			var got := camp.nourrice_withdraw(arg, want, day)
			_sync_stock()
			ui.toast("Tu récupères %d unité(s)." % got if got > 0 else "Rien à récupérer (ou ton sac est plein).", 3.5)
	_money_event(before)
	_refresh()


func _friend_help(who: String) -> void:
	var k := camp.accepted_key()
	if k == "" or str(camp.demands[k]["special"]) != "":
		return
	camp.reconcile(inventory.count("brume"), day)
	var qty := int(camp.demands[k]["qty"])
	if camp.total_qty() < qty:
		ui.toast("Il te faut %d unités pour que %s puisse livrer." % [qty, "Inès" if who == "ines" else "Nino"], 3.5)
		GameSettings.play_sfx("nope")
		return
	var now := Campaign.abs_time(day, minutes)
	var f: Dictionary = camp.friends[who]
	var msg := ""
	if who == "ines":
		camp.demands[k]["accepted_at"] = now - 8.0
		var res := camp.complete(k, now, day)
		var fee := int(round(float(res["gain"]) * 0.10))
		camp.money -= fee
		f["helps"] = int(f["helps"]) + 1
		f["trust"] = int(f["trust"]) + 1
		f["last_help"] = day
		f["locked_until"] = day + 1
		msg = "Inès : « Livré, à l'heure, sans histoire. »\n+%s (−%s pour elle)." % [Campaign.fmt(int(res["gain"])), Campaign.fmt(fee)]
		_deliver_effects(k, res, false)
	else:
		var helps := int(f["helps"])
		if helps == 0:
			# première mission : Nino dit oui avant de savoir s'il pourra assurer, et c'est la galère
			var lost := camp.take(mini(2, maxi(0, camp.total_qty() - qty)), -1)
			var lost_n := 0
			for p in lost:
				lost_n += int(p["qty"])
			camp.demands[k]["accepted_at"] = now - 100.0
			var res2 := camp.complete(k, now, day)
			msg = "Nino a pris le mauvais bus, perdu %d unité(s) dans un caniveau et livré avec 100 minutes de retard : +%s. « Je gère ! »" % [lost_n, Campaign.fmt(int(res2["gain"]))]
			camp.decide("nino_galere", day, "Nino a raté sa première livraison (retard et perte).")
			_deliver_effects(k, res2, false)
		else:
			camp.demands[k]["accepted_at"] = now - 5.0
			var res3 := camp.complete(k, now, day)
			camp.money += 15
			camp.ingredients["phare"] = int(camp.ingredients.get("phare", 0)) + 1
			msg = "Nino : « Livré pile à l'heure. Le client a laissé un pourboire pour toi, et je t'ai pris un sachet de Northern Lights. Tu vois ? Je gère ! »\n+15 €, 1 graine de Northern Lights."
			camp.decide("nino_fiable", day, "Nino s'est montré étonnamment fiable.")
			_deliver_effects(k, res3, false)
		f["helps"] = int(f["helps"]) + 1
		f["last_help"] = day
	_sync_stock()
	ui.toast(msg, 9.0)
	GameSettings.play_sfx("sale")


func seed_shop_zone_name() -> String:
	return Transit.station_name(Balance.SEED_SHOP_ZONE)


func _plant_menu() -> void:
	if not camp.has_any_seed():
		open_dialog("Bac de culture", "Tu n'as plus de graines. Passe à la boutique de graines à %s pour en acheter." % seed_shop_zone_name(),
			[{"label": "Voir sur la carte", "do": "map:" + str(Balance.SEED_SHOP_ZONE)}, {"label": "Fermer", "do": "close"}])
		return
	var ch: Array = []
	if camp.classic_seeds > 0:
		ch.append({"label": "Weed classique (×%d) · vente %s l'unité" % [camp.classic_seeds, Campaign.fmt(Variants.PRICE_CLASSIC)], "do": "plant_go:"})
	for i in Variants.INGREDIENTS:
		if int(camp.ingredients.get(i, 0)) > 0:
			ch.append({"label": "%s (×%d) · vente %s l'unité : %s" % [Variants.INGREDIENTS[i]["name"], camp.ingredients[i], Campaign.fmt(Variants.sale_price_of(i)), Variants.INGREDIENTS[i]["effect"]], "do": "plant_one:" + i})
	ch.append({"label": "Pas maintenant.", "do": "close"})
	open_dialog("Bac de culture", "Choisis la graine à planter (une seule graine est consommée). Prête dans %d jours." % int(Balance.GROW_MINUTES / 1440.0), ch)


# ---------- magasin de vêtements : comptoir, cabine d'essayage ----------

const Wardrobe := preload("res://scripts/wardrobe.gd")
var fitting_open := false
var _fit_worn: Dictionary = {}        # tenue en cours d'essayage (pas encore validée)
var _fit_entry: Dictionary = {}       # tenue portée à l'entrée de la cabine : « Annuler » la restaure
var _fit_slot := "haut"
var _fit_back := {}


func _clothes_counter() -> void:
	open_dialog("Vendeuse · Fil & Aiguille", "« Bonjour. Tout est à l'essai en cabine, du T-shirt à %s. Prenez votre temps. »" % Campaign.fmt(Wardrobe.max_price()),
		[{"label": "Essayer des vêtements (cabine)", "do": "fit_enter"}, {"label": "Partir.", "do": "close"}])


func enter_fitting() -> bool:
	if fitting_open or not _can_act() and not dialog_open:
		return false
	if dialog_open:
		_close_dialog(true)
	fitting_open = true
	_fit_entry = camp.wardrobe_worn.duplicate()
	_fit_worn = camp.wardrobe_worn.duplicate()
	_fit_slot = "haut"
	_fit_back = {"pos": player.global_position, "yaw": player.rotation.y, "view": player.view_mode}
	player.controls_enabled = false
	player.global_position = world.rennes.FIT_POS
	player.velocity = Vector3.ZERO
	player.rotation.y = PI                       # face à la caméra de la cabine
	player.set_pitch(0.0)
	player.set_fitting(true, world.rennes.FIT_CAM)
	_set_mouse(false)
	_fit_refresh()
	return true


func _fit_refresh() -> void:
	var items: Array = []
	for id in Wardrobe.ids_in(_fit_slot):
		var it: Dictionary = Wardrobe.ITEMS[id]
		items.append({"id": id, "name": it["name"], "price": it["price"], "owned": camp.owns_clothing(id), "selected": _fit_worn[_fit_slot] == id})
	var sel: String = _fit_worn[_fit_slot]
	var owned := camp.owns_clothing(sel)
	var price := Wardrobe.price_of(sel)
	var info := "%s\n" % Wardrobe.name_of(sel)
	if owned:
		info += "Déjà à toi. Solde : %s." % Campaign.fmt_cents(camp.money_c)
	else:
		info += "Prix : %s · Solde : %s · après achat : %s" % [Campaign.fmt(price), Campaign.fmt_cents(camp.money_c), Campaign.fmt_cents(camp.money_c - price * 100)]
	var hint := "%s / %s : tourner · %s : retour" % [GameSettings.key_text("move_left"), GameSettings.key_text("move_right"), GameSettings.key_text("ui_cancel") if Pad.pad_active() else "Échap"]
	ui.show_fitting({"slot": _fit_slot, "items": items, "info": info, "sel_owned": owned, "buy_text": "Acheter · %s" % Campaign.fmt(price), "hint": hint})


func fitting_select(id: String) -> void:
	if not fitting_open or not Wardrobe.ITEMS.has(id) or Wardrobe.ITEMS[id]["slot"] != _fit_slot:
		return
	_fit_worn[_fit_slot] = id
	player.apply_outfit(_fit_worn)
	GameSettings.play_sfx("click")
	if id != str(_fit_entry.get(_fit_slot, "")) and camp.mission_at("cabine") != "":
		_mission_done_step("vetements", "Essayé : %s. Montre-toi maintenant à la vendeuse." % Wardrobe.ITEMS[id]["name"])
	_fit_refresh()


func fitting_slot(slot: String) -> void:
	if fitting_open and Wardrobe.SLOTS.has(slot):
		_fit_slot = slot
		_fit_refresh()


func fitting_buy() -> void:
	if not fitting_open or dialog_open:
		return
	var id: String = _fit_worn[_fit_slot]
	if camp.owns_clothing(id):
		return
	confirm_purchase("Cabine d'essayage", Wardrobe.name_of(id), Wardrobe.price_of(id), func(): _buy_clothing_now(id))


func _buy_clothing_now(id: String) -> void:
	if camp.owns_clothing(id) or not Wardrobe.ITEMS.has(id):
		return                                  # double validation : un seul débit
	var before := camp.money
	if camp.buy_clothing(id):
		GameSettings.play_sfx("click")
		ui.toast("Acheté : %s (−%s)." % [Wardrobe.name_of(id), Campaign.fmt(Wardrobe.price_of(id))], 3.0)
		_money_event(before)
		_refresh()
	if fitting_open:
		_fit_refresh()


func fitting_validate() -> void:
	if not fitting_open or dialog_open:
		return
	var kept := {}
	var left: Array = []
	for sl in Wardrobe.SLOTS:
		var id: String = _fit_worn[sl]
		if camp.owns_clothing(id):
			kept[sl] = id
		else:
			kept[sl] = _fit_entry[sl]            # article essayé mais pas acheté : remis en rayon
			left.append(Wardrobe.name_of(id))
	camp.wardrobe_worn = kept
	player.apply_outfit(kept)
	_fitting_exit()
	if left.is_empty():
		ui.toast("Tenue validée.", 3.0)
	else:
		ui.toast("Tenue validée. Remis en rayon (non achetés) : %s." % ", ".join(left), 5.0)


func fitting_cancel() -> void:
	if not fitting_open or dialog_open:
		return
	player.apply_outfit(camp.wardrobe_worn)
	_fitting_exit()
	ui.toast("Tu reprends ta tenue.", 2.5)


func _fitting_exit() -> void:
	fitting_open = false
	ui.hide_fitting()
	player.set_fitting(false, Vector3.ZERO)
	player.global_position = world.rennes.FIT_POS + Vector3(0, 0, 1.9)
	player.rotation.y = PI
	_release_controls()
	_emit_interaction(true)


func _on_fitting_action(kind: String, arg: String) -> void:
	match kind:
		"slot":
			fitting_slot(arg)
		"select":
			fitting_select(arg)
		"buy":
			fitting_buy()
		"validate":
			fitting_validate()
		"cancel":
			fitting_cancel()


# ---------- boutique de graines ----------

func _seed_shop() -> void:
	var ch: Array = []
	for id in [Variants.CLASSIC_ID] + Variants.INGREDIENTS.keys():
		ch.append({"label": "%s : graine %s · récolte vendue %s l'unité (en poche : %d)" % [Variants.seed_name(id), Campaign.fmt(Variants.seed_price(id)), Campaign.fmt(Variants.sale_price_of(id)), camp.seed_count(id)],
			"do": "seed_buy:" + id})
	ch.append({"label": "Voir sur la carte", "do": "map:" + str(Balance.SEED_SHOP_ZONE)})
	ch.append({"label": "Partir.", "do": "close"})
	open_dialog("Graineterie des Quais", "Le vendeur : « Quelle variété ? Le prix de la graine n'est pas celui de la récolte. » Solde : %s." % Campaign.fmt_cents(camp.money_c), ch)


func _buy_seed(id: String) -> void:
	confirm_purchase("Graineterie des Quais", "Une graine : %s" % Variants.seed_name(id), Variants.seed_price(id), func(): _buy_seed_now(id))


func _buy_seed_now(id: String) -> void:
	var before := camp.money
	if camp.buy_seed(id):
		money_changed.emit(camp.money, camp.money - before)
		ui.toast("Graine achetée : %s (−%s)." % [Variants.seed_name(id), Campaign.fmt(before - camp.money)], 3.0)
		GameSettings.play_sfx("click")
	else:
		ui.toast("Achat impossible.", 2.5)
		GameSettings.play_sfx("nope")
	_refresh()
	_seed_shop.call_deferred()


# ---------- carte ----------

func open_map(highlight := "") -> void:
	# « Voir sur la carte » : ouvre la carte agrandie sur le lieu utile du quartier demandé (ex. la graineterie).
	var sel := ""
	for p in world.map_pois:
		if p["zone"] == highlight and p["kind"] == "shop":
			sel = p["id"]
			break
	if highlight == str(Balance.SEED_SHOP_ZONE):
		sel = "graineterie"
	open_map_full(sel)


var _plans := {}
var _phys0 := 0
var _route_pts := PackedVector3Array()
var _route_t := 0.0


func _register_metro_pois() -> void:
	for key in world.spots:
		var k := str(key)
		if k.begins_with("metro_"):
			var z := k.substr(6)
			var pt: Vector3 = world.spots[k]["point"]
			world.add_poi(k, z, "Métro %s" % Transit.station_name(z), "Station de métro · ligne%s %s" % ["s" if Transit.lines_at(z).size() > 1 else "", " et ".join(Transit.lines_at(z))], "metro", Vector3(pt.x, 0.0, pt.z))


func map_plan(z: String) -> MapPlan:
	# Plan praticable du quartier, mesuré une fois sur les collisions (après l'installation de la physique).
	if z == "" or not Transit.ZONES.has(z):
		return null
	if not _plans.has(z):
		if Engine.get_physics_frames() < _phys0 + 2:
			return null
		var pl := MapPlan.new()
		var ex: Array = [player.get_rid()]
		if world.door_body != null:
			ex.append(world.door_body.get_rid())        # la porte du studio, ouverte ou fermée, reste un passage
		# Les personnes qui restent à leur place (Loïc, les clients) comptent comme obstacles : le tracé les contourne.
		# La patrouille et les passants bougent : ils ne figent pas le plan.
		for k in world.rennes.extras:
			if str(k).begins_with("police") or str(k).begins_with("foule_") or str(k).begins_with("pieton_"):
				for c in (world.rennes.extras[k] as Node).get_children():
					if c is StaticBody3D:
						ex.append((c as StaticBody3D).get_rid())
		pl.build(player.get_world_3d().direct_space_state, z, ex, 3)
		_plans[z] = pl
	return _plans[z]


func map_pois_here() -> Array:
	return world.map_pois.filter(func(p): return p["zone"] == zone)


func map_target_poi() -> Dictionary:
	return world.poi(camp.map_target) if camp.map_target != "" else {}


func map_route_legs() -> Array:
	var tg := map_target_poi()
	if tg.is_empty() or tg["zone"] == zone:
		return []
	return Transit.route(zone, str(tg["zone"]))


func map_target_leg_poi() -> String:
	# repère vers un autre quartier : on guide d'abord jusqu'à la bouche de métro d'ici
	var tg := map_target_poi()
	if not tg.is_empty() and tg["zone"] != zone and not world.poi("metro_" + zone).is_empty():
		return "metro_" + zone
	return ""


func _route_dest() -> Vector3:
	var tg := map_target_poi()
	if tg.is_empty():
		return Vector3.INF
	if tg["zone"] == zone:
		var sp := _mission_spot_point(str(tg["id"]))
		if sp != Vector3.INF and _inside_poi(str(tg["id"])):
			return sp
		return tg["door"]
	var m: Dictionary = world.poi("metro_" + zone)
	return m["door"] if not m.is_empty() else Vector3.INF


func map_route_points() -> PackedVector3Array:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _route_t > 0.25:
		_route_t = now
		_route_pts = PackedVector3Array()
		var dest := _route_dest()
		var pl := map_plan(zone)
		if dest != Vector3.INF and pl != null:
			_route_pts = pl.path(player.global_position, dest)
	return _route_pts


func map_distance() -> float:
	var pts := map_route_points()
	if pts.size() >= 2:
		return MapPlan.path_length(pts)
	var dest := _route_dest()
	if dest == Vector3.INF:
		return -1.0
	return Vector2(dest.x - player.global_position.x, dest.z - player.global_position.z).length()


func map_guidance() -> String:
	var tg := map_target_poi()
	if tg.is_empty():
		return ""
	var d := map_distance()
	var mid := camp.mission_active()
	var mstep := camp.mission_step(mid)
	if not mstep.is_empty() and mstep["poi"] == tg["id"]:
		if tg["zone"] == zone and _inside_poi(str(tg["id"])):
			return "Mission : %s" % mstep["text"]
		var g := _guidance_core(tg, d)
		return "Mission : %s\n%s" % [mstep["text"], g]
	var cst := camp.contract_step()
	if not cst.is_empty() and _contract_poi(str(cst["target"])) == tg["id"]:
		return "Contrat : %s\n%s" % [contract_text(), _guidance_core(tg, d)]
	return _guidance_core(tg, d)


func _guidance_core(tg: Dictionary, d: float) -> String:
	if tg["zone"] == zone:
		if d >= 0.0 and d < 2.5:
			return "Tu es devant : %s." % tg["name"]
		return "%s · %d m" % [tg["name"], int(round(maxf(d, 0.0)))]
	var legs := map_route_legs()
	var zn := Transit.station_name(str(tg["zone"]))
	if legs.is_empty():
		return "%s est à %s : pas de liaison en métro d'ici." % [tg["name"], zn]
	return "%s (%s) : métro %s à %d m. %s" % [tg["name"], zn, Transit.station_name(zone), int(round(maxf(d, 0.0))), Transit.route_text(legs)]


func _recommended_ride(options: Array) -> int:
	var legs := map_route_legs()
	if legs.is_empty():
		return -1
	for i in range(options.size()):
		var o: Dictionary = options[i]
		if o["mode"] == "metro" and o["line"] == legs[0]["line"] and o["dest"] == legs[0]["to"]:
			return i
	return -1


func _discover(z: String, announce: bool) -> void:
	if z == "" or not Transit.ZONES.has(z) or camp.map_discovered.has(z):
		return
	camp.map_discovered.append(z)
	if announce:
		var names: Array = []
		for p in world.map_pois:
			if p["zone"] == z and p["kind"] == "shop":
				names.append(p["name"])
		ui.toast("Nouveau quartier sur ta carte : %s.%s" % [Transit.station_name(z), (" Commerces : %s." % ", ".join(names)) if not names.is_empty() else ""], 6.0)


# ---------- début de partie : Loïc, première vente, première sortie ----------

var _first_sale_seen := false       # la première vente se joue une fois, en scène
var _first_sale_running := false


func _loic_buzz() -> void:
	await get_tree().create_timer(2.5).timeout
	if not finished:
		GameSettings.play_sfx("phone")
		ui.notify_message()
		_refresh()


func _first_sale_scene() -> void:
	# Joué, pas raconté : une patrouille traverse la rue au ralenti, Loïc la suit des yeux, puis tend la main.
	if _first_sale_running:
		return
	_first_sale_running = true
	busy = true
	player.controls_enabled = false
	var loic := "laverie"
	ui.set_cinematic(true)
	_cine_shot("Loïc")
	stage.patrol_pass(Vector3(-32.0, 0.0, 3.3), Vector3(32.0, 0.0, 3.3), 11.0)
	stage.look_at(loic, Vector3(-14.0, 1.0, 3.3), 3.6, true)
	await stage.wait(1.2)
	await stage.say("Loïc", "« Attends… »", 2.4)
	await stage.look_at(loic, Vector3(14.0, 1.0, 3.3), 2.6, true)
	stage.face_player(loic, 6.0, "g_hand_out")
	busy = false
	_first_sale_running = false
	open_dialog("Loïc", "« Bon. Personne ne nous a vus. C'est la première et la dernière fois que je flippe comme ça, promis. »",
		[{"label": "« Tranquille. Range ça vite. »", "do": "first_sale"}], false)


func minimap_ready() -> bool:
	# La minicarte apparaît à la première sortie du studio : au réveil, l'écran reste simple.
	return bool(camp.opening["outside"])


# ---------- faim et fatigue ; commerces du quartier (achats au comptoir) ----------

var _starve_t := 0.0
var _needs_shown := ""
var _needs_warned := {"faim": false, "fatigue": false}
var _shop_name := ""
var _shop_zone := ""

const SHOPS := {
	"cafe": {"text": "Le comptoir sent le café brûlé. Les conversations baissent d'un ton quand tu entres.", "items": [
		{"name": "Un café noir", "price": 3, "fatigue": 25.0, "faim": 5.0},
		{"name": "Un croque-monsieur", "price": 7, "faim": 35.0},
		{"name": "Écouter les conversations", "price": 0, "rumor": true}]},
	"epicerie": {"text": "Des cageots, une caisse enregistreuse, un gérant qui compte la monnaie deux fois.", "items": [
		{"name": "Un sandwich", "price": 5, "faim": 30.0},
		{"name": "Des fruits", "price": 3, "faim": 15.0, "heal": 0.5},
		{"name": "Une boisson énergisante", "price": 4, "fatigue": 30.0}]},
	"boulangerie": {"text": "Odeur de pain chaud. Une file de trois personnes, qui se tait en te voyant.", "items": [
		{"name": "Une baguette", "price": 2, "faim": 20.0},
		{"name": "Un pain au chocolat", "price": 3, "faim": 15.0},
		{"name": "Un jambon-beurre", "price": 5, "faim": 35.0}]},
	"pharmacie": {"text": "Lumière blanche, comptoir en verre. La pharmacienne te regarde un peu trop longtemps.", "items": [
		{"name": "Des vitamines", "price": 8, "fatigue": 20.0},
		{"name": "Des pansements", "price": 6, "heal": 2.0},
		{"name": "Un antidouleur", "price": 10, "heal": 3.0}]},
	"librairie": {"text": "Des piles de livres, une odeur de papier. Le libraire lève à peine les yeux.", "items": [
		{"name": "Un roman noir", "price": 9, "fatigue": 12.0, "collect": "roman_noir"},
		{"name": "Le journal du quartier", "price": 2, "rumor": true, "collect": "journal_quartier"}]},
}
const SHOP_RUMORS := [
	"« Les flics ont fait deux descentes cette semaine, du côté de la gare. »",
	"« Il paraît qu'un gars du quartier s'est fait racketter. Il n'a rien dit à personne. »",
	"« Dylan a de nouveaux amis. Je ne sais pas si c'est bon signe. »",
	"« Quelqu'un a vu un fourgon sans plaques rôder du côté de République. »",
	"« Les loyers montent. Ceux qui ne suivent pas, on ne les revoit plus. »",
	"« Le gérant de l'épicerie dort avec une batte sous le comptoir. Il en parle trop. »",
]


func _profile_view() -> Dictionary:
	# La fiche du joueur : statut, réputation par quartier, compétences, logement, tenue, souvenirs.
	var reps: Array = []
	for z in ["gares", "cdg", "republique", "sainte_anne"]:
		reps.append({"zone": Transit.station_name(z), "label": Campaign.rep_label(camp.rep_of(z)), "v": camp.rep_of(z)})
	var sk: Array = []
	for id in Progress.SKILLS:
		var xp := int(camp.skills[id])
		sk.append({"name": Progress.SKILLS[id]["name"], "level": Progress.level(xp), "xp": xp, "next": Progress.next_threshold(xp), "text": Progress.SKILLS[id]["text"]})
	var home: Array = []
	for id in ["serrure", "rideaux_epais", "literie", "cuisine"]:
		if camp.has_gear(id):
			home.append(str(Balance.SHOP[id]["name"]))
	var outfit: Array = []
	for tag in ["discret", "respect", "suspect"]:
		var n := camp._tag_extra(tag)
		if n > 0:
			outfit.append("%s ×%d" % [{"discret": "discret", "respect": "respectable", "suspect": "suspect"}[tag], n])
	var coll: Array = []
	for id in camp.collection:
		coll.append(str(Progress.COLLECTION[id]["name"]))
	return {"status": Progress.status(camp.rep_sum()), "rep": reps, "skills": sk, "home": home, "outfit": outfit, "collection": coll, "collection_total": Progress.COLLECTION.size(), "appart": bool(camp.grow["appart"])}


func _gain_skill(id: String, n := 1) -> void:
	if camp.skill_xp(id, n):
		ui.toast("%s : niveau %d. %s" % [Progress.SKILLS[id]["name"], camp.skill_level(id), Progress.SKILLS[id]["text"]], 7.0)


func _unlock(id: String) -> void:
	if camp.unlock(id):
		ui.toast("Souvenir ajouté : %s (fiche du téléphone)." % Progress.COLLECTION[id]["name"], 6.0)


const STREET_UNLOCK := {"vol:0": "billet_vieille", "rencontre:0": "sac_inconnu", "renseignement:0": "carte_voisine"}
const STREET_SKILL := {"altercation:1": "persuasion", "controle:0": "discretion", "renseignement:0": "discretion", "renseignement:1": "discretion", "vol:0": "debrouille", "rencontre:1": "persuasion"}


# ---------- événements de rue : environ un par jour, jamais deux fois le même de suite ----------

var _street_t := 0.0


func _check_street_event() -> void:
	if day < 2 or int(camp.street["day"]) == day or finished or epilogue or busy or _menus_open() or not _rob.is_empty():
		_street_t = 0.0 if int(camp.street["day"]) == day else _street_t
		return
	var hour := minutes / 60.0
	if hour < 9.0 or hour >= 21.0 or _inside_poi("studio") or camp.last_evening(day, minutes) or str(camp.opening["dette"]) == "offered":
		return
	_street_t += 0.5
	if _street_t < 75.0 + float((day * 37) % 60):          # entre 75 s et 135 s dehors, libre, avant qu'il arrive quelque chose
		return
	_street_t = 0.0
	camp.street["seq"] = int(camp.street["seq"]) + 1
	var id := StreetEvents.pick(camp.act, camp.heat_of(zone), str(camp.street["last"]), day * 131 + int(camp.street["seq"]))
	if id == "":
		return
	camp.street["day"] = day
	camp.street["last"] = id
	_street_dialog(id)


func _street_dialog(id: String) -> void:
	var e: Dictionary = StreetEvents.EVENTS[id]
	var ch: Array = []
	var i := 0
	for c in e["choices"]:
		ch.append({"label": str(c["label"]), "do": "street:%s:%d" % [id, i]})
		i += 1
	GameSettings.play_sfx("nope")
	open_dialog(str(e["title"]), str(e["text"]), ch, false)


func _street_choice(id: String, idx: int) -> void:
	if not StreetEvents.EVENTS.has(id) or idx < 0 or idx >= (StreetEvents.EVENTS[id]["choices"] as Array).size():
		return
	var c: Dictionary = StreetEvents.EVENTS[id]["choices"][idx]
	var fx: Dictionary = c["fx"]
	var said := str(c["after"])
	if bool(fx.get("control", false)):
		var carried := inventory.count("brume")
		if carried >= Balance.CONTROL_CARRY:
			camp.take(Balance.CONTROL_SEIZE, -1)
			_sync_stock()
			said = "L'agent fouille ton sac. Il en sort des sachets, regarde son collègue, et en saisit %d. « On se reverra. »" % Balance.CONTROL_SEIZE
			camp.add_heat(zone, 20)
			camp.add_rep(zone, -4)
		else:
			said = "L'agent examine tes papiers sans un mot, te rend le tout. « Circulez. » Ton cœur met longtemps à se calmer."
			camp.add_rep(zone, 1)
	if fx.has("money"):
		camp.money += int(fx["money"])
	if fx.has("rep"):
		camp.add_rep(zone, int(fx["rep"]))
	if fx.has("heat"):
		if int(fx["heat"]) > 0:
			camp.add_heat(zone, int(fx["heat"]))
		else:
			camp.heat[zone] = maxi(0, camp.heat_of(zone) + int(fx["heat"]))
	if fx.has("health"):
		health = clampf(health + float(fx["health"]), 1.0, MAX_HEALTH)         # jamais mortel : un coup fait mal, pas plus
		health_changed.emit(health)
	if bool(fx.get("ignore", false)):
		camp.street["ignored"] = int(camp.street["ignored"]) + 1
		camp.decide("evt_%s_ignore" % id, day, "Tu es passé sans aider.")
	else:
		camp.decide("evt_%s_%d" % [id, idx], day, "Tu as agi.")
	if said != "":
		ui.toast(said, 8.0)
	var sk := "%s:%d" % [id, idx]
	if STREET_SKILL.has(sk) and not (bool(fx.get("control", false)) and inventory.count("brume") >= Balance.CONTROL_CARRY):
		_gain_skill(str(STREET_SKILL[sk]))
	if STREET_UNLOCK.has(sk):
		_unlock(str(STREET_UNLOCK[sk]))
	SessionLog.write("rue", "%s : choix %d (%s)" % [id, idx, zone])


func _update_needs() -> void:
	if finished or epilogue or player == null:
		return
	var faim := float(camp.needs["faim"])
	var fat := float(camp.needs["fatigue"])
	var key := "%d/%d" % [int(ceil(faim / 20.0)), int(ceil(fat / 20.0))]
	if key != _needs_shown:
		_needs_shown = key
		ui.set_needs(faim, fat)
	player.needs_mult = (0.88 if faim < Balance.NEED_CRITICAL else 1.0) * (0.85 if fat < Balance.NEED_CRITICAL else 1.0)
	for n in ["faim", "fatigue"]:
		var v := float(camp.needs[n])
		if v < Balance.NEED_LOW and not bool(_needs_warned[n]):
			_needs_warned[n] = true
			ui.toast("Tu as faim : une boulangerie, une épicerie, un café…" if n == "faim" else "La fatigue te rattrape : un café, des vitamines, ou rentre te reposer.", 6.0)
		elif v >= Balance.NEED_LOW + 10.0:
			_needs_warned[n] = false
	if faim <= 0.0 and not busy and not _menus_open():
		_starve_t += 0.5                       # ce rappel tombe deux fois par seconde réelle = une demi-minute de jeu
		if _starve_t >= Balance.STARVE_MINUTES:
			_starve_t = 0.0
			if health > 1.0:
				health = maxf(1.0, health - 0.5)
				health_changed.emit(health)
				ui.toast("Le ventre vide te fait tourner la tête. Tu perds des forces.", 4.0)
	else:
		_starve_t = 0.0


func _shop_open(id: String) -> String:
	var sf := _storefront(id)
	if sf.is_empty() or not SHOPS.has(str(sf["type"])):
		return ""
	_shop_name = str(sf["name"])
	_shop_zone = str(sf["zone"])
	_shop_dialog(str(sf["type"]))
	return "shop"


func _shop_dialog(type: String) -> void:
	var d: Dictionary = SHOPS[type]
	var ch: Array = []
	var i := 0
	for it in d["items"]:
		var label := str(it["name"])
		if int(it["price"]) > 0:
			label += " (%d €)" % camp.price_with_rep(_shop_zone, int(it["price"]))
		ch.append({"label": label, "do": "shop:%s:%d" % [type, i]})
		i += 1
	ch.append({"label": "Ressortir.", "do": "close"})
	open_dialog(_shop_name, "%s Solde : %s." % [str(d["text"]), Campaign.fmt(camp.money)], ch)


func _shop_buy(type: String, idx: int) -> void:
	if not SHOPS.has(type) or idx < 0 or idx >= (SHOPS[type]["items"] as Array).size():
		return
	var it: Dictionary = SHOPS[type]["items"][idx]
	var price := camp.price_with_rep(_shop_zone, int(it["price"]))
	if price > 0:
		if camp.would_breach(price):
			ui.toast("Tu ne peux pas te le permettre sans passer sous ton découvert.", 4.0)
			_shop_dialog(type)
			return
		camp.money -= price
		GameSettings.play_sfx("sale")
		_gain_skill("debrouille")
	if it.has("collect"):
		_unlock(str(it["collect"]))
	var said := PackedStringArray()
	if it.has("faim"):
		camp.eat(float(it["faim"]))
		said.append("Ton ventre se calme.")
		if high.munchies:
			high.eat_snack()
			said.append("La fringale est passée.")
	if it.has("fatigue"):
		camp.rest_up(float(it["fatigue"]))
		said.append("Tu te sens un peu moins vidé.")
	if it.has("heal"):
		health = minf(MAX_HEALTH, health + float(it["heal"]))
		health_changed.emit(health)
		said.append("Tu te sens mieux.")
	if bool(it.get("rumor", false)):
		said.append(SHOP_RUMORS[(day + idx * 2 + int(minutes / 60.0)) % SHOP_RUMORS.size()])
	if not said.is_empty():
		ui.toast(" ".join(said), 6.0)
	_update_needs()
	SessionLog.write("achat", "%s : %s" % [type, str(it["name"])])
	_shop_dialog(type)


func _imprevu_choice(verdict: String, key: String, amount: int) -> void:
	# Coup dur récurrent : on paie, ou on refuse et la rue s'en souvient. Chaque refus a sa conséquence.
	if verdict == "pay" and key != "dette":
		amount = maxi(1, int(round(float(amount) * (1.0 - 0.06 * float(camp.skill_level("persuasion"))))))      # tu négocies
	if verdict == "pay":
		if camp.would_breach(amount):
			ui.toast("Tu n'as pas de quoi payer sans passer sous ton découvert. Tu dois refuser.", 5.0)
			verdict = "refuse"
		else:
			camp.money -= amount
			camp.decide("imprevu_%s" % key, day, "Tu as payé (%s)." % Campaign.fmt(amount))
			ui.toast("Tu paies %s. Ça évite les ennuis, pas les regards." % Campaign.fmt(amount), 5.0)
			_gain_skill("persuasion")
	if verdict == "refuse":
		camp.decide("imprevu_%s" % key, day, "Tu as refusé de payer.")
		match key:
			"racket":
				_unlock("mot_racket")
				camp.add_heat("gares", 20)
				for sx in world.window_panes.keys():
					if world.break_window(float(sx)):
						camp.windows_broken = world.broken_windows.duplicate()
						break
				ui.toast("Dans la nuit, une vitre de ton studio explose. Ils ont laissé un mot : « La prochaine fois. »", 7.0)
			"amende":
				camp.add_heat("gares", 15)
				ui.toast("L'amende reste impayée. Un agent a noté ton nom à la gare.", 6.0)
			_:
				if camp.pot["state"] == "growing":
					camp.pot["care"] = maxi(0, int(camp.pot["care"]) - 1)
				camp.add_heat("gares", 10)
				ui.toast("Sans eau chaude, le studio devient humide. Ta plante en souffre, et le propriétaire s'est mis à poser des questions.", 7.0)
	SessionLog.write("coup_dur", "%s : %s" % [key, verdict])


# ---------- le coup dur du premier jour : une dette qui n'est pas la tienne ----------

const DETTE_HOUR := 17.0           # le premier soir, quand le joueur n'est occupé par rien d'autre
const DETTE_EUROS := 120
const DETTE_WEED := 8


func _check_dette() -> void:
	# Une seule fois, le jour 1 (jamais sur une ancienne partie déjà avancée), sans rien interrompre.
	if day != 1 or str(camp.opening["dette"]) != "" or minutes < DETTE_HOUR * 60.0 or _menus_open() or epilogue:
		return
	camp.opening["dette"] = "offered"
	_dette_dialog()


func _dette_dialog() -> void:
	open_dialog("Dylan",
		"Le type qui avait ton studio avant toi me devait %d €. Il a disparu, le bail est à ton nom : la dette aussi. Je suis devant ton immeuble. Tu règles maintenant, ou on s'arrange autrement. Ce soir, personne ne me demandera rien." % DETTE_EUROS,
		[{"label": "Je paie %d €." % DETTE_EUROS, "do": "dette:pay"},
		{"label": "Je te donne de la weed (%d unités)." % DETTE_WEED, "do": "dette:weed"},
		{"label": "Je ne te dois rien. Tu te trompes de personne.", "do": "dette:refuse"}], false)


func _dette_choice(kind: String) -> void:
	match kind:
		"pay":
			if camp.would_breach(DETTE_EUROS):
				ui.toast("Ça te ferait passer sous le découvert autorisé : la partie s'arrêterait là.", 5.0)
				_dette_dialog()
				return
			camp.money -= DETTE_EUROS
			camp.decide("dette_dylan", day, "Tu as payé la dette de l'ancien locataire.")
			_unlock("recu_dylan")
			ui.toast("Dylan prend l'argent sans compter. « Voilà. Rien de personnel. » Il ne te quitte pas des yeux jusqu'au coin de la rue.", 7.0)
		"weed":
			if inventory.count("brume") < DETTE_WEED:
				ui.toast("Tu n'as pas assez de weed sur toi (%d unités). Récolte le bac du studio, ou choisis autre chose." % DETTE_WEED, 6.0)
				_dette_dialog()
				return
			camp.take(DETTE_WEED, -1)
			_sync_stock()
			camp.decide("dette_dylan", day, "Tu as payé la dette en weed : Dylan sait ce que tu as.")
			_unlock("sachet_dylan")
			ui.toast("Dylan soupèse le sachet, hoche la tête. « Il y en a d'autres comme toi dans le quartier. On se reparlera. »", 7.0)
		_:
			camp.add_heat("gares", 20)
			var broke := false
			for sx in world.window_panes.keys():
				if world.break_window(float(sx)):
					camp.windows_broken = world.broken_windows.duplicate()
					broke = true
					break
			camp.decide("dette_dylan", day, "Tu as refusé de payer : Dylan a brisé une vitre.")
			_unlock("tesson")
			ui.toast(("Dylan sourit. « Comme tu veux. » Quelques secondes plus tard, une vitre de ton studio vole en éclats. La rue a vu. La police aussi, peut-être." if broke else "Dylan sourit. « Comme tu veux. » Il s'éloigne lentement. La rue a tout vu."), 8.0)
	camp.opening["dette"] = kind
	SessionLog.write("coup_dur", "dette de Dylan : %s" % kind)


func _check_first_outing() -> void:
	if bool(camp.opening["outside"]) or (zone == "gares" and _inside_poi("studio")):
		return
	camp.opening["outside"] = true
	ui.toast("Dehors. La carte du quartier s'affiche ([%s] : la masquer ou l'afficher)." % GameSettings.key_text("toggle_map"), 6.0)
	_refresh()


# ---------- contrats de quartier : plus c'est dangereux, plus ça paie ----------

const CONTRACT_ZONES := ["gares", "cdg", "republique", "sainte_anne"]
const CONTRACT_SPOT_POI := {"laverie_gerante": "laverie"}   # point d'interaction -> lieu de la carte


# ---------- montée en production : ordinateur, matériel, plants, livreurs ----------

const GROW_NAMES := {"studio": "Bacs du studio", "placard": "Placard de culture", "appart": "Appartement de République"}


func _setup_appart() -> void:
	# Porte de l'appartement de culture à République : à côté d'une devanture du quartier (repère inscrit une fois loué).
	if not world.spots.has("appart_rep"):
		for sf in world.storefronts:
			if sf["zone"] == "republique":
				var d: Vector3 = sf["door"]
				var p: Vector3 = sf["point"]
				world.spots["appart_rep"] = {"point": p + Vector3(1.4, 0.0, 0.0), "dot": 0.85}
				_appart_door = d + Vector3(1.4, 0.0, 0.0)
				break
	if bool(camp.grow["appart"]) and _appart_door != Vector3.INF:
		world.add_poi("appart_rep", "republique", "Appartement de culture", "Ton appartement de culture · 4 plants", "home", _appart_door)


var _appart_door := Vector3.INF


func _laptop_menu() -> void:
	var lines: Array = ["Solde : %s." % Campaign.fmt(camp.money)]
	lines.append("Plants : %d emplacement(s) au total." % camp.total_slots())
	if camp.power_cost() > 0:
		lines.append("Électricité : %s par semaine%s." % [Campaign.fmt(camp.power_cost()), " (courant coupé : facture impayée)" if bool(camp.grow["power_cut"]) else ""])
	if not camp.grow["couriers"].is_empty():
		lines.append("Livreurs : %s." % ", ".join(camp.grow["couriers"].keys().map(func(k): return str(Balance.COURIERS[k]["name"]))))
	open_dialog("Ordinateur", "\n".join(lines), [{"label": "Boutique en ligne (matériel)", "do": "pc:shop"}, {"label": "Production", "do": "pc:prod"},
		{"label": "Comptes", "do": "pc:bank"}, {"label": "Fermer", "do": "close"}])


func _laptop_do(what: String, item: String) -> void:
	match what:
		"bank":
			open_phone_tab("bank")
		"shop":
			var ch: Array = []
			for id in Balance.SHOP:
				var it: Dictionary = Balance.SHOP[id]
				var why := camp.shop_can_buy(id)
				ch.append({"label": "%s : %s%s" % [it["name"], Campaign.fmt(int(it["price"])), "" if why == "" else " (%s)" % why], "do": "pc:buy:%s" % id})
			ch.append({"label": "Retour", "do": "pc:menu"})
			open_dialog("Boutique en ligne", "Livraison discrète au studio, le lendemain matin. Le gros matériel et les locaux, eux, ne s'achètent pas en ligne : il faut des contacts.", ch)
		"buy":
			var why := camp.shop_can_buy(item)
			if why != "":
				ui.toast(why, 3.0)
				GameSettings.play_sfx("nope")
				_laptop_do("shop", "")
				return
			var before := camp.money
			camp.shop_buy(item)
			_money_event(before)
			_sync_world()
			ui.toast("Commandé : %s. %s" % [Balance.SHOP[item]["name"], Balance.SHOP[item]["note"]], 6.0)
			GameSettings.play_sfx("sale")
			_laptop_do("shop", "")
		"prod":
			var now := Campaign.abs_time(day, minutes)
			var lines: Array = ["Bac principal : %s." % ("vide" if camp.pot["state"] == "empty" else ("prêt" if camp.pot_ready(now) else "en croissance"))]
			for loc in ["studio", "placard", "appart"]:
				if camp.slot_count(loc) > 0:
					lines.append("%s : %d plant(s), %d en croissance, %d prêt(s), %d unités chacun." % [GROW_NAMES[loc], camp.slot_count(loc), camp.growing_count(loc) - (1 if loc == "studio" and camp.pot["state"] != "empty" else 0), camp.ready_count(loc, now), camp.slot_yield(loc)])
			lines.append("Qualité des récoltes : %d/100." % camp.slot_quality())
			open_dialog("Production", "\n".join(lines), [{"label": "Retour", "do": "pc:menu"}])
		"menu":
			_laptop_menu()


func _grow_menu(loc: String) -> bool:
	if camp.slot_count(loc) <= 0:
		return false
	_grow_loc = loc
	var now := Campaign.abs_time(day, minutes)
	var empty := camp.slot_count(loc) - (camp.growing_count(loc) - (1 if loc == "studio" and camp.pot["state"] != "empty" else 0))
	var txt := "%d plant(s) : %d prêt(s) à récolter, %d emplacement(s) vide(s). %d graine(s) classique(s) en poche." % [camp.slot_count(loc), camp.ready_count(loc, now), empty, camp.classic_seeds]
	if bool(camp.grow["power_cut"]) and loc != "studio":
		txt += "\nCourant coupé : rien ne pousse tant que la facture n'est pas payée."
	open_dialog(GROW_NAMES[loc], txt, [{"label": "Récolter ce qui est prêt", "do": "grow:harvest"}, {"label": "Planter les emplacements vides", "do": "grow:plant"}, {"label": "Fermer", "do": "close"}])
	return true


var _grow_loc := "studio"


func _grow_do(what: String) -> void:
	var now := Campaign.abs_time(day, minutes)
	match what:
		"harvest":
			camp.reconcile(inventory.count("brume"), day)
			var got := camp.harvest_all(_grow_loc, now, day, inventory.room("brume"))
			_sync_stock()
			if got > 0:
				ui.toast("Récolte : %d unités, rangées dans ton sac." % got, 5.0)
				GameSettings.play_sfx("click")
			elif camp.ready_count(_grow_loc, now) > 0:
				ui.toast("Sac plein : range de la weed dans l'armoire avant de récolter.", 4.0)
			else:
				ui.toast("Rien n'est prêt.", 3.0)
		"plant":
			var n := camp.plant_all(_grow_loc, now)
			ui.toast("%d plant(s) lancé(s) : prêts dans deux jours." % n if n > 0 else ("Plus de graines classiques : passe à la graineterie." if camp.classic_seeds <= 0 else "Tout est déjà planté."), 4.0)
	_sync_world()
	_refresh()


# ---------- goûter sa weed ----------

const CLIENT_SMOKE_CHANCE := 0.65     # souvent, le client goûte sur place avant de donner son avis
var client_smoking := ""
var client_smoke_enabled := true      # tests : désactivable (l'avis arrive alors tout de suite)
const HIGH_PASSERBY := ["Passant : « Toi… t'as vu les nuages ? Ils nous jugent. »", "Passante : « Tu brilles un peu, non ? C'est joli. »", "Passant : « Mec. Mec. Le bitume, il respire. »", "Passante : « T'as les yeux tout rouges. Tu pleures ? Moi aussi, des fois. »", "Passant : « Si t'es un pigeon, cligne deux fois. »"]


func _client_smoke(k: String, review: String) -> void:
	var a: Node3D = world.actor(k)
	client_smoking = k
	stage.face_player(k, 7.0)
	await get_tree().create_timer(0.8).timeout
	if not is_instance_valid(a):
		return
	_smoke_puff(a.global_position + Vector3(0, 1.75, 0))
	high.set_red_eyes(a, true, 60.0)
	await get_tree().create_timer(2.2).timeout
	var mot: NpcMotion = world.motion_of.get(k)
	if mot != null:
		mot.nod()
	await get_tree().create_timer(1.5).timeout
	client_smoking = ""
	ui.toast(_gull(review), 8.0)


func _can_smoke() -> bool:
	return player.held_id == "brume" and inventory.count("brume") > 0 and not epilogue and carried_body == ""


func smoke() -> bool:
	# Une unité du lot choisi : ses effets dépendent de la variété.
	if not _can_smoke():
		return false
	camp.reconcile(inventory.count("brume"), day)
	var parts: Array = camp.take(1, camp.selected_lot)
	_sync_stock()
	var ings: Array = parts[0]["ings"] if not parts.is_empty() else []
	var strain := High.strain_of(ings)
	high.start(strain, ings)
	player.gesture("ual_interact")
	_smoke_puff(player.global_position + Vector3(0, 1.7, 0))
	var p: Dictionary = High.PROFILES[strain]
	ui.toast("Tu goûtes ta %s.\n+ %s\n− %s" % [p["name"], p["bonus_txt"], p["revers_txt"]], 7.0)
	GameSettings.play_sfx("click")
	return true


func _smoke_puff(at: Vector3) -> void:
	var fx := CPUParticles3D.new()
	fx.one_shot = true
	fx.amount = 18
	fx.lifetime = 2.2
	fx.explosiveness = 0.6
	fx.direction = Vector3(0, 1, 0)
	fx.spread = 25.0
	fx.initial_velocity_min = 0.2
	fx.initial_velocity_max = 0.5
	fx.gravity = Vector3(0, 0.15, 0)
	fx.scale_amount_min = 0.15
	fx.scale_amount_max = 0.35
	var m := SphereMesh.new()
	m.radius = 0.1
	m.height = 0.2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.92, 0.95, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	fx.mesh = m
	world.add_child(fx)
	fx.global_position = at
	fx.emitting = true
	get_tree().create_timer(3.0).timeout.connect(fx.queue_free)


func _food_store(id: String) -> bool:
	var sf := _storefront(id)
	return not sf.is_empty() and str(sf["type"]) in ["boulangerie", "epicerie", "cafe"]


func _snack_at(id: String) -> bool:
	if not high.munchies or not _food_store(id):
		return false
	if not camp.can_pay(High.SNACK_PRICE):
		ui.toast("Pas de quoi te payer un en-cas.", 3.0)
		return false
	var before := camp.money
	camp.money -= High.SNACK_PRICE
	_money_event(before)
	high.eat_snack()
	ui.toast("Tu dévores un pain au chocolat. Le meilleur de ta vie. Fringale calmée.", 5.0)
	GameSettings.play_sfx("sale")
	return true


func smoke_search_factor() -> float:
	# yeux rouges : un agent se méfie davantage ; « calme » compense, « parano » aggrave
	if not high.is_high():
		return 1.0
	var f := 1.5
	if high.has_bonus("calme"):
		f *= 0.4
	return f


func police_sight_factor() -> float:
	if high.has_bonus("discret"):
		return 0.7
	if high.has_revers("parano"):
		return 1.3
	return 1.0


# ---------- conversations : une voix et 5 répliques par PNJ ----------

var _talk_count := {}
var _toast_voice_off := false


var _said_memory := {}
var ambiance: Node
var traffic: Node


func _talk_context() -> Dictionary:
	return {"hour": minutes / 60.0, "dette": str(camp.opening["dette"]), "heat": camp.heat_of(zone), "act": camp.act,
		"malo_grave": camp.malo_grave(), "windows": camp.windows_broken.size(), "customers": camp.customers, "ignored": int(camp.street["ignored"])}


func npc_next_line(id: String) -> String:
	var e := NpcTalk.entry(id)
	if e.is_empty():
		return ""
	var mem := NpcMemory.pick(id, _talk_context(), _said_memory)
	if mem != "":
		return mem                            # il évoque ce qui s'est passé avant de reprendre sa routine
	var i := int(_talk_count.get(id, 0))
	_talk_count[id] = i + 1
	return str(e["lines"][i % e["lines"].size()])


func npc_say(id: String, suffix := "") -> bool:
	# Réplique suivante du PNJ (elles tournent), dite avec sa voix à lui.
	var e := NpcTalk.entry(id)
	if e.is_empty():
		return false
	var line := npc_next_line(id)
	var rumor := rumor_for(id)
	if rumor != "":
		line = rumor
	_attend(id, 3.5)
	_toast_voice_off = true                  # sa voix à lui, pas la voix générique du toast
	ui.toast("%s : « %s »%s" % [e["label"], line, suffix], 5.0)
	_toast_voice_off = false
	_play_voice(str(e["voice"]), "« %s »" % line)
	GameSettings.play_sfx("click")
	return true


# ---------- rythme des journées : bilan du soir, moments forts annoncés ----------

var recap_enabled := true               # tests : désactivable (le bilan attend un clic)
var recap_text := ""
var _recap_open := false
var _reminded := {}                    # « id:jour » -> true : rappel une heure avant déjà donné
const EVENT_SPOTS := {"malo_page": Vector3(19.4, 0.0, 6.8), "concert": Vector3(211.0, 0.0, -4.0)}
const RUMORS := {
	"concert": ["Il paraît qu'il y a un concert à Charles-de-Gaulle ce soir !", "Ce soir, concert sur l'esplanade. Tout le quartier y va."],
	"malo_page": ["Le type au carnet, sur le parvis… il note tout le monde, ce matin.", "Fais gaffe, le gars à l'écharpe verte est au parvis aujourd'hui."],
}


func _hour_text(h: float) -> String:
	var hh := int(h) % 24
	var mm := int(round((h - floor(h)) * 60.0))
	return "%d h %02d" % [hh, mm] if mm > 0 else "%d h" % hh


func evening_recap_text() -> String:
	# Bilan de la journée : argent, ventes, plants, police, moment marquant, et ce qui attend demain.
	var st: Dictionary = camp.day_stats
	var diff: int = camp.money - int(st.get("start_money", camp.money))
	var lines: Array = []
	lines.append("Argent : %s%s aujourd'hui · solde %s." % ["+" if diff >= 0 else "", Campaign.fmt(diff), Campaign.fmt(camp.money)])
	lines.append("Ventes : %d · chiffre du jour : %s." % [int(st.get("sales", 0)), Campaign.fmt(camp.earned_today)])
	var now := Campaign.abs_time(day, minutes)
	var growing := camp.growing_count("studio") + camp.growing_count("placard") + camp.growing_count("appart")
	var ripe := (1 if camp.pot_ready(now) else 0) + camp.ready_count("studio", now) + camp.ready_count("placard", now) + camp.ready_count("appart", now)
	lines.append("Plants : %d en culture, %d prêt(s) à récolter." % [growing, ripe])
	var hot: Array = []
	for z in camp.heat:
		if int(camp.heat[z]) >= 20:
			hot.append("%s : %s" % [Transit.station_name(str(z)), Campaign.heat_label(int(camp.heat[z]))])
	lines.append("Police : %s." % (", ".join(hot) if not hot.is_empty() else "le quartier est calme"))
	var mark := ""
	for d in camp.decisions:
		if int(d["day"]) == day:
			mark = str(d["text"])
	if mark != "":
		lines.append("Le moment de la journée : %s" % mark)
	var tomorrow: Array = []
	for e in camp.announce_tomorrow(day):
		tomorrow.append("%s (%s, %s–%s)" % [e["title"], e["where"], _hour_text(float(e["from_h"])), _hour_text(float(e["to_h"]))])
	if camp.rent_due_day == day + 1 and str(camp.rent_status) != "paid":
		tomorrow.append("le loyer part demain soir (%s)" % Campaign.fmt(camp.rent_total()))
	if not camp.contracts["offers"].is_empty():
		tomorrow.append("%d contrat(s) en attente dans tes messages" % camp.contracts["offers"].size())
	lines.append("Demain : %s." % ("; ".join(tomorrow) if not tomorrow.is_empty() else "rien de prévu, à toi de jouer"))
	return "\n".join(lines)


func _evening_recap() -> void:
	recap_text = evening_recap_text()
	_recap_open = true
	_card("Jour %d · le bilan du soir" % day, recap_text, "", ["Dormir"], func(_i): _recap_open = false)
	while _recap_open:
		await get_tree().process_frame


func _update_strong_moments() -> void:
	# Moments forts du jour : repère sur la carte avec l'horaire, rappel une heure avant.
	var today := camp.events_on(day)
	var ids: Array = []
	for e in today:
		var id := "evt_%s" % e["id"]
		ids.append(id)
		if EVENT_SPOTS.has(e["id"]) and world.poi(id).is_empty():
			world.add_poi(id, str(e["zone"]), "%s · %s–%s" % [e["title"], _hour_text(float(e["from_h"])), _hour_text(float(e["to_h"]))], "Moment fort du jour", "event", EVENT_SPOTS[e["id"]])
		var key := "%s:%d" % [e["id"], day]
		var m := fposmod(minutes, 1440.0)
		var start := float(e["from_h"]) * 60.0
		if not _reminded.has(key) and m >= start - 60.0 and m < start:
			_reminded[key] = true
			ui.toast("Dans une heure : %s (%s, %s)." % [e["title"], e["where"], _hour_text(float(e["from_h"]))], 7.0)
			GameSettings.play_sfx("phone")
	var left: Array = []
	for p in world.map_pois:
		if str(p["id"]).begins_with("evt_") and not ids.has(p["id"]):
			continue
		left.append(p)
	world.map_pois = left
	world.set_concert_poster(today.any(func(e): return e["id"] == "concert") or camp.upcoming_events(day + 1).any(func(e): return e["id"] == "concert" and int(e["day_from"]) == day + 1))


func rumor_for(id: String) -> String:
	# Les passants parlent du moment fort du jour (une fois sur trois).
	if not (id.begins_with("foule_") or id.begins_with("pieton_")):
		return ""
	var today := camp.events_on(day)
	if today.is_empty() or (int(_talk_count.get(id, 0)) % 3) != 1:
		return ""
	for e in today:
		if RUMORS.has(e["id"]):
			var r: Array = RUMORS[e["id"]]
			return str(r[(day + id.length()) % r.size()])
	return ""


func _nearest_cop() -> String:
	var best := "police_1"
	var bd := INF
	for k in ["police_1", "police_2"]:
		var a: Node3D = world.actor(k)
		if a != null and a.global_position.distance_to(player.global_position) < bd:
			bd = a.global_position.distance_to(player.global_position)
			best = k
	return best


func _contracts_new_day() -> void:
	var id := camp.contract_pick(day)
	if id == "":
		return
	var res := _contract_targets(id)
	if res.is_empty():
		return
	camp.contract_offer(id, day, res[0], res[1], res[2])
	ui.notify_message()


func _storefront(id: String) -> Dictionary:
	for sf in world.storefronts:
		if sf["id"] == id:
			return sf
	return {}


func _contract_targets(id: String) -> Array:
	# Tire les devantures visées par chaque étape (une autre que la précédente, dans un autre quartier si possible).
	var r := RandomNumberGenerator.new()
	r.seed = day * 131 + int(camp.contracts["seq"])
	var targets: Array = []
	var names: Array = []
	var zones: Array = []
	var prev_zone := ""
	for st in Contracts.steps_of(id):
		var tg := str(st["target"])
		if tg.begins_with("spot:"):
			var sid := tg.trim_prefix("spot:")
			var p: Dictionary = world.poi(str(CONTRACT_SPOT_POI.get(sid, sid)))
			targets.append(tg)
			names.append(str(p.get("name", sid)))
			zones.append(Transit.station_name(str(p.get("zone", "gares"))))
			prev_zone = str(p.get("zone", ""))
			continue
		var types := tg.trim_prefix("store:").split(",")
		var cands: Array = []
		var elsewhere: Array = []
		for sf in world.storefronts:
			if types.has(sf["type"]) and CONTRACT_ZONES.has(sf["zone"]) and not targets.has(sf["id"]):
				cands.append(sf)
				if sf["zone"] != prev_zone:
					elsewhere.append(sf)
		if prev_zone != "" and not elsewhere.is_empty():
			cands = elsewhere
		if cands.is_empty():
			return []
		var pick: Dictionary = cands[r.randi() % cands.size()]
		targets.append(pick["id"])
		names.append(pick["name"])
		zones.append(Transit.station_name(str(pick["zone"])))
		prev_zone = str(pick["zone"])
	return [targets, names, zones]


func _contract_poi(target: String) -> String:
	# Lieu de la carte d'une cible. Une devanture n'est inscrite sur la carte que tant qu'un contrat la vise.
	if target.begins_with("spot:"):
		var sid := target.trim_prefix("spot:")
		return str(CONTRACT_SPOT_POI.get(sid, sid))
	var sf := _storefront(target)
	if sf.is_empty():
		return ""
	world.add_poi(target, sf["zone"], sf["name"], "Devanture · contrat en cours", "shop", sf["door"])
	return target


func contract_sync() -> void:
	# Repère de la carte sur l'étape du contrat (une mission de découverte garde la priorité) ;
	# les devantures qui ne sont plus visées quittent la carte.
	var st := camp.contract_step()
	var keep := ""
	if not st.is_empty() and str(camp.contracts["active"].get("phase", "go")) == "go":
		keep = _contract_poi(str(st["target"]))
		if keep != "" and camp.mission_active() == "":
			camp.map_target = keep
	var left: Array = []
	for p in world.map_pois:
		if str(p["id"]).begins_with("vitrine_") and p["id"] != keep:
			if camp.map_target == p["id"]:
				camp.map_target = ""
			continue
		left.append(p)
	world.map_pois = left
	_route_t = -1.0


func contract_text() -> String:
	var st := camp.contract_step()
	if st.is_empty():
		return ""
	var a: Dictionary = camp.contracts["active"]
	if str(a.get("phase", "go")) == "hold":
		return "Vide la caisse : reste devant (%d s)." % int(ceil(float(_rob.get("t", 0.0))))
	if str(a.get("phase", "go")) == "escape":
		return "L'alarme hurle. Éloigne-toi d'au moins %d m sans te faire prendre." % int(Contracts.DEFS[str(a["id"])]["rob"]["escape_m"])
	return str(st["text"])


func _contract_target_spot() -> String:
	var st := camp.contract_step()
	if st.is_empty():
		return ""
	var tg := str(st["target"])
	return tg.trim_prefix("spot:") if tg.begins_with("spot:") else tg


func _contract_verb(spot_id: String) -> String:
	# Libellé de l'action si ce point d'interaction est la cible de l'étape en cours, sinon « ».
	if spot_id == "" or spot_id != _contract_target_spot() or not _rob.is_empty():
		return ""
	if str(camp.contracts["active"].get("phase", "go")) != "go":
		return ""
	var pid := str(CONTRACT_SPOT_POI.get(spot_id, ""))
	if pid != "" and not _inside_poi(pid):
		return ""
	return str(camp.contract_step().get("verb", "Agir"))


func _contract_spot(id: String) -> String:
	if _contract_verb(id) == "":
		return ""
	var cid := camp.contract_id()
	var def: Dictionary = Contracts.DEFS[cid]
	if def.has("rob"):
		var sf := _storefront(id)
		open_dialog("Braquage", "%s. Une fois lancé, plus de retour : %d secondes devant la caisse, puis l'alarme, puis la police%s." % [
			sf.get("name", "La boutique"), int(def["rob"]["seconds"]), " armée" if bool(def["rob"]["armed"]) else ""],
			[{"label": "Y aller", "do": "contract:rob:0"}, {"label": "Pas maintenant", "do": "close"}])
		return "contract"
	_contract_step_done(str(camp.contract_step()["done"]))
	return "contract"


func _contract_step_done(text: String) -> void:
	var title := Contracts.title_of(camp.contract_id())
	var pay := camp.contract_advance()
	if pay >= 0:
		money_changed.emit(camp.money, pay)
		ui.toast("%s\nContrat rempli : %s (+%s)." % [text, title, Campaign.fmt(pay)], 8.0)
		GameSettings.play_sfx("sale")
	else:
		ui.toast(text, 7.0)
		GameSettings.play_sfx("click")
	contract_sync()
	_refresh()


func _contract_do(kind: String, oid: int) -> void:
	match kind:
		"accept":
			if camp.contract_accept(oid, day):
				ui.toast("Contrat accepté : %s.\n%s" % [Contracts.title_of(camp.contract_id()), contract_text()], 7.0)
				GameSettings.play_sfx("click")
				contract_sync()
			else:
				camp.contract_decline(oid)
				ui.toast("Un contrat à la fois : termine celui en cours. Offre laissée de côté.", 5.0)
				GameSettings.play_sfx("nope")
		"decline":
			camp.contract_decline(oid)
			ui.toast("Offre déclinée.", 2.5)
		"rob":
			_rob_start()


func _rob_start() -> void:
	var a: Dictionary = camp.contracts["active"]
	if a.is_empty():
		return
	var def: Dictionary = Contracts.DEFS[str(a["id"])]
	var sf := _storefront(_contract_target_spot())
	if sf.is_empty():
		return
	a["phase"] = "hold"
	_rob = {"t": float(def["rob"]["seconds"]), "point": sf["point"], "tick": -1}
	camp.police["suspicion"] = int(camp.police["suspicion"]) + (2 if bool(def["rob"]["armed"]) else 1)
	camp.add_heat(str(sf["zone"]), Balance.HEAT_ROB)
	camp.decide("braquage_%d" % int(a["oid"]), day, "Braquage : %s (%s)." % [sf["name"], Transit.station_name(str(sf["zone"]))])
	GameSettings.play_sfx("nope")
	ui.toast("Toi : « La caisse ! Vite ! »\nReste devant la caisse.", 3.0)


func _update_contract(delta: float) -> void:
	var a: Dictionary = camp.contracts["active"]
	if a.is_empty():
		_rob = {}
		return
	if not _rob.is_empty():
		var p: Vector3 = _rob["point"]
		if Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length() > 4.0 or dying:
			# parti avant la fin : rien dans les poches, mais l'alarme est déjà partie
			_rob = {}
			camp.contract_fail()
			_rob_alarm(Contracts.DEFS.get(str(a["id"]), {}).get("rob", {}).get("armed", false))
			ui.toast("Tu as lâché la caisse à moitié vide. L'alarme hurle quand même : file !", 6.0)
			contract_sync()
			return
		if busy or dialog_open:
			return
		_rob["t"] = float(_rob["t"]) - delta
		var left := int(ceil(float(_rob["t"])))
		if left != int(_rob["tick"]) and left > 0:
			_rob["tick"] = left
			ui.toast("Tu vides la caisse… %d s" % left, 1.2)
		if float(_rob["t"]) <= 0.0:
			a["phase"] = "escape"
			a["origin"] = [p.x, p.z]
			a["rob_zone"] = zone
			_rob = {}
			_rob_alarm(bool(Contracts.DEFS[str(a["id"])]["rob"]["armed"]))
			ui.toast("C'est dans le sac. L'alarme se déclenche : éloigne-toi d'au moins %d m sans te faire prendre." % int(Contracts.DEFS[str(a["id"])]["rob"]["escape_m"]), 7.0)
		return
	if str(a.get("phase", "go")) == "escape" and not _chase_on and not busy:
		var o: Array = a.get("origin", [0.0, 0.0])
		var far := Vector2(player.global_position.x - float(o[0]), player.global_position.z - float(o[1])).length() >= float(Contracts.DEFS[str(a["id"])]["rob"]["escape_m"])
		if far or zone != str(a.get("rob_zone", zone)):
			var pay := camp.contract_complete()
			money_changed.emit(camp.money, pay)
			ui.toast("Personne derrière toi. Dans une cage d'escalier, tu comptes le butin : %s." % Campaign.fmt(pay), 8.0)
			GameSettings.play_sfx("sale")
			contract_sync()
			_refresh()


func _rob_alarm(armed: bool) -> void:
	GameSettings.play_sfx("siren")
	for k in ["police_1", "police_2"]:
		if world.actor(k) == null:
			continue
		if armed:
			_anger(k, false, true, false, false)
		else:
			_anger(k, false, false, true)


func _contract_drop() -> void:
	# Contrat perdu (arrestation, blessure grave) : le butin ou le colis ne revient pas.
	_rob = {}
	camp.contract_fail()
	contract_sync()


# ---------- missions de découverte ----------

func _inside_poi(id: String) -> bool:
	var p: Dictionary = world.poi(id)
	if p.is_empty() or (p["inside"] as Rect2).size == Vector2.ZERO:
		return false
	var gp := player.global_position
	return (p["inside"] as Rect2).has_point(Vector2(gp.x, gp.z)) and Transit.zone_at(gp) == p["zone"]


func _mission_spot_point(poi_id: String) -> Vector3:
	var st := camp.mission_step(camp.mission_active())
	if st.is_empty() or st["poi"] != poi_id or not world.spots.has(str(st["spot"])):
		return Vector3.INF
	var pt: Vector3 = world.spots[str(st["spot"])]["point"]
	return Vector3(pt.x, 0.0, pt.z)


func mission_sync() -> void:
	# Le téléphone et la carte suivent la même étape : le repère de la carte est le lieu de l'étape en cours.
	var id := camp.mission_active()
	var st := camp.mission_step(id)
	if not st.is_empty():
		camp.map_target = str(st["poi"])
	_route_t = -1.0


func _missions_check() -> void:
	# Première mission : proposée après la première vente (facultative) ; les suivantes au réveil.
	if not camp.missions.has(Missions.ORDER[0]) and not fresh_intro_pending() and camp.first_sale_done():
		camp.mission_offer(Missions.ORDER[0], day)
		mission_sync()
		ui.notify_message()
		_refresh()


func fresh_intro_pending() -> bool:
	return epilogue or finished


func _mission_done_step(id: String, text: String) -> void:
	var finished_now := camp.mission_advance(id, day)
	if finished_now:
		if camp.map_target == str(Missions.steps_of(id)[-1]["poi"]):
			camp.map_target = ""
		ui.toast("%s\nMission terminée : %s." % [text, Missions.title_of(id)], 7.0)
		GameSettings.play_sfx("message")
	else:
		ui.toast(text, 6.0)
		GameSettings.play_sfx("click")
	mission_sync()
	_refresh()


func _mission_spot(id: String) -> String:
	# Retourne "" pour laisser le point d'interaction faire son travail habituel.
	match id:
		"laverie_centrale":
			if not _inside_poi("laverie"):
				return "outside"
			confirm_purchase("Laverie Ker Écume", "Une machine : lavage à 40 °C, 30 min", 3, func():
				var before := camp.money
				camp.money -= 3
				_money_event(before)
				if camp.mission_at("laverie_centrale") == "laverie":
					_mission_done_step("laverie", "La machine n° 2 démarre.\nMaryse : « Viens me voir, près de la centrale ! »")
				else:
					ui.toast("La machine n° 2 démarre. Ton linge sera propre dans 30 minutes.", 5.0)
				_check_debt_end())
			return "laverie_centrale"
		"laverie_gerante":
			if not _inside_poi("laverie"):
				return "outside"
			if camp.mission_at("laverie_gerante") == "laverie":
				var before2 := camp.money
				camp.money += 3
				_money_event(before2)
				open_dialog("Maryse · laverie Ker Écume", "« Voilà, {prenom}, ta première machine est remboursée : 3 €. La centrale prend les pièces et la carte, le séchoir c'est 2 € les 20 minutes. Et si tu cultives un peu, la Graineterie des Quais à République donne des échantillons aux nouveaux. »",
					[{"label": "Merci, Maryse.", "do": "close"}])
				_mission_done_step("laverie", "Première machine remboursée : +3 €.")
				return "maryse"
			open_dialog("Maryse · laverie Ker Écume", "« %s »" % npc_next_line("maryse"),
				[{"label": "À plus tard.", "do": "close"}])
			return "maryse"
		"graineterie":
			if camp.mission_at("graineterie") == "graineterie" and _inside_poi("graineterie"):
				camp.ingredients["mouette"] = int(camp.ingredients.get("mouette", 0)) + 1
				open_dialog("Vendeur · Graineterie des Quais", "« Tenez, un échantillon de Blue Dream, offert. Au studio, ouvre ton bac de culture quand il est vide : tu choisis la variété dans la liste. »",
					[{"label": "Merci.", "do": "close"}])
				_mission_done_step("graineterie", "Échantillon reçu : 1 graine de Blue Dream. Rentre au studio, au bac de culture.")
				return "sample"
		"pot":
			if camp.mission_at("pot") == "graineterie":
				var tip := "Quand le bac est vide, Blue Dream apparaît dans la liste des graines : c'est là que tu choisis ta variété." if camp.pot["state"] != "empty" else "Le bac est vide : choisis Blue Dream dans la liste pour planter ta variété."
				_mission_done_step("graineterie", tip)
		"vetements":
			if camp.mission_at("vetements") == "vetements" and _inside_poi("vetements"):
				var gift := "tshirt_blanc"
				var gift_txt := "Vendeuse : « Et pour vous, un T-shirt blanc, offert. Vous l'essaierez en cabine quand vous voulez. »"
				if camp.owns_clothing(gift):
					var before3 := camp.money
					camp.money += 5
					_money_event(before3)
					gift_txt = "Tu as déjà le T-shirt blanc : elle te rend 5 € sur ton prochain passage, tout de suite."
				else:
					camp.wardrobe_owned.append(gift)
				open_dialog("Vendeuse · Fil & Aiguille", "« Ça vous va très bien, vraiment. » %s" % gift_txt, [{"label": "Merci !", "do": "close"}])
				_mission_done_step("vetements", "Tu t'es montré à la vendeuse.")
				return "shown"
	return ""


# ---------- personnage ----------

func set_hero(kind: String, first_name: String) -> void:
	hero_kind = kind if kind in ["h", "f"] else "h"
	var n := CharacterCreator.clean_name(first_name)
	hero_name = n if n != "" else "Alex"
	player.set_character(hero_kind)
	player.apply_outfit(camp.wardrobe_worn)


func _open_creator_for_old_save() -> void:
	# Sauvegarde d'avant la création du personnage : on choisit apparence et prénom une fois, la progression est gardée.
	if creating_hero or finished:
		return
	creating_hero = true
	player.controls_enabled = false
	_set_mouse(false)
	if creator == null:
		creator = CharacterCreator.new()
		ui.add_child(creator)
		creator.confirmed.connect(_on_hero_created)
	creator.open(hero_kind, "", false)


func _on_hero_created(kind: String, first_name: String) -> void:
	set_hero(kind, first_name)
	SaveManager.current_data["hero"] = {"kind": hero_kind, "name": hero_name}
	creating_hero = false
	_release_controls()
	if SaveManager.active_slot > 0:
		save_game()
	ui.toast("Bienvenue, %s. Ta partie reprend là où tu l'avais laissée." % hero_name, 5.0)
	_refresh()


func toggle_map() -> void:
	GameSettings.map_on = not GameSettings.map_on
	GameSettings.save_soon()
	ui._apply_visibility()


func map_follow(id: String) -> void:
	var p: Dictionary = world.poi(id)
	if p.is_empty():
		return
	camp.map_target = id
	_route_t = -1.0
	GameSettings.play_sfx("click")
	ui.toast("Repère : %s." % p["name"], 3.0)
	if map_open:
		_show_map_full(id)


func map_unfollow() -> void:
	camp.map_target = ""
	_route_t = -1.0
	if map_open:
		_show_map_full("")


func open_map_full(selected := "") -> void:
	if map_open or busy or finished or pause_open or fitting_open or card_open:
		return
	if dialog_open:
		_close_dialog(true)
	if metro_open:
		metro_open = false
		ui.hide_metro()
	if phone_open:
		phone_open = false
		ui.show_phone(false)
	map_open = true
	player.controls_enabled = false
	_set_mouse(false)
	_show_map_full(selected)


func _show_map_full(selected: String) -> void:
	var pois: Array = []
	for z in Transit.ZONES:
		if not camp.map_discovered.has(z) and z != zone:
			continue
		for p in world.map_pois:
			if p["zone"] == z:
				var q: Dictionary = p.duplicate()
				q["zone_name"] = Transit.station_name(z)
				pois.append(q)
	var tg := map_target_poi()
	if not tg.is_empty() and not pois.any(func(q): return q["id"] == tg["id"]):
		var q2: Dictionary = tg.duplicate()
		q2["zone_name"] = Transit.station_name(str(tg["zone"])) + " (à découvrir)"
		pois.append(q2)                      # le lieu suivi reste consultable même si son quartier est encore grisé
	var marks := {}
	if not tg.is_empty():
		marks[str(tg["zone"])] = [{"text": str(tg["name"]), "color": Color("#F5B840")}]
	ui.show_map_full({"zone_name": Transit.station_name(zone), "here": zone, "discovered": camp.map_discovered.duplicate(), "heat": camp.heat.duplicate(),
		"pois": pois, "target": camp.map_target, "selected": selected if selected != "" else camp.map_target,
		"route": map_route_legs(), "highlight": str(tg.get("zone", "")) if not tg.is_empty() and tg["zone"] != zone else "",
		"marks": marks, "guidance": map_guidance()})


func close_map_full() -> void:
	if not map_open:
		return
	map_open = false
	ui.hide_map_full()
	if not busy:
		_release_controls()


func _plant_second(first: String) -> void:
	var ch: Array = [{"label": "Non, ça ira : %s" % Variants.name_of([first]), "do": "plant_go:" + first}]
	for i in Variants.INGREDIENTS:
		if i != first and int(camp.ingredients.get(i, 0)) > 0:
			ch.append({"label": "Ajouter %s : %s" % [Variants.INGREDIENTS[i]["name"], Variants.name_of([first, i])], "do": "plant_go:%s,%s" % [first, i]})
	if ch.size() == 1:
		_plant_go(first)
		return
	open_dialog("Bac de culture", "Un second croisement ? Les résultats sont imprévisibles, et capricieux.", ch)


func _plant_go(csv: String) -> void:
	var ings: Array = []
	for x in csv.split(","):
		if x != "":
			ings.append(x)
	var now := Campaign.abs_time(day, minutes)
	if camp.plant(now, ings):
		ui.toast("Tu plantes %s. %s" % [Variants.name_of(ings), Variants.describe(ings)], 7.0)
		GameSettings.play_sfx("click")
		_sync_world()
	else:
		ui.toast("Impossible de replanter.", 3.0)
		GameSettings.play_sfx("nope")


func _nourrice_menu(site: String) -> void:
	var cfg: Dictionary = Balance.NOURRICES[site]
	var n: Dictionary = camp.nourrices[site]
	n["visit_day"] = day
	if camp.act < 2:
		ui.toast("%s : « Reviens quand tu auras fait ton chemin dans le quartier. »" % cfg["keeper"], 4.0)
		return
	if not n["hired"]:
		open_dialog("%s · %s" % [cfg["keeper"], cfg["name"]],
			"%s Mise en place : %s, puis %s par semaine. Capacité : %d unités. Je ne pose pas de questions, mais je regarde si tu paies." % [cfg["note"], Campaign.fmt(int(cfg["setup"])), Campaign.fmt(int(cfg["weekly"])), int(cfg["capacity"])],
			[{"label": "Engager %s (−%s)" % [cfg["keeper"], Campaign.fmt(int(cfg["setup"]))], "do": "nr_hire:" + site}, {"label": "Pas maintenant.", "do": "close"}])
		return
	var txt := "Stock gardé : %d / %d · Confiance : %d %% · Prochain paiement : jour %d%s" % [camp.nourrice_stock(site), int(cfg["capacity"]), int(n["trust"]), int(n["next_pay"]), " · SERVICE SUSPENDU" if n["suspended"] else ""]
	open_dialog("%s · %s" % [cfg["keeper"], cfg["name"]], txt, [
		{"label": "Déposer 5 unités", "do": "nr_dep:%s:5" % site}, {"label": "Tout déposer", "do": "nr_dep:%s:99" % site},
		{"label": "Récupérer 5 unités", "do": "nr_wd:%s:5" % site}, {"label": "Tout récupérer", "do": "nr_wd:%s:99" % site},
		{"label": "Partir", "do": "close"}])


func _malo_gesture(gesture: String, prop_name: String) -> void:
	# Joue un geste de Malo avec un accessoire dans la main, le range à la fin.
	var mot: NpcMotion = world.motion_of.get("malo")
	if mot == null:
		return
	mot.hide_all_props()
	if prop_name != "":
		mot.show_prop(prop_name, true)
	if not mot.play_gesture(gesture):
		return
	await mot.gesture_finished
	if prop_name != "":
		mot.show_prop(prop_name, false)
	if prop_name == "notebook" and player.global_position.distance_to(mot.actor.global_position) < 12.0:
		GameSettings.play_sfx("carnet")      # le carnet se referme d'un coup sec : on reconnaîtra ce bruit


func _malo_meeting_scene() -> void:
	# Malo finit son geste (téléphone), se tourne vers le joueur, puis la rencontre commence.
	var mot: NpcMotion = world.motion_of.get("malo")
	if mot != null and mot.tree != null:
		mot.face_interest = true
		mot.interest = player
		if mot.is_gesturing():
			mot.abort_gesture()
			mot.hide_all_props()
		busy = true
		await get_tree().create_timer(0.7).timeout
		busy = false
		_malo_gesture("g_notebook", "notebook")
	open_dialog("Malo", "« Alors. Commande de la dernière fois, je t'écoute. Avec les chiffres. »",
		[{"label": "Je suis désolé. Je te le dis en face.", "do": "malo_m:apology"},
			{"label": "J'étais débordé, j'ai mal géré.", "do": "malo_m:explain"},
			{"label": "(Te moquer de son carnet devant les passants)", "do": "malo_m:mock"}], false)


# ---------- effets visuels des mélanges ----------

func _build_fx() -> void:
	var mk := func(color: Color, amount: int, y: float) -> CPUParticles3D:
		var p := CPUParticles3D.new()
		p.amount = amount
		p.lifetime = 1.4
		p.emitting = false
		p.local_coords = false
		p.direction = Vector3.UP
		p.spread = 50.0
		p.initial_velocity_min = 0.2
		p.initial_velocity_max = 0.7
		p.gravity = Vector3(0, 0.1, 0)
		var m := SphereMesh.new()
		m.radius = 0.035
		m.height = 0.07
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		m.material = mat
		p.mesh = m
		p.position = Vector3(0, y, 0)
		player.add_child(p)
		return p
	_fx_trail = mk.call(Color(1.0, 0.95, 0.6), 60, 0.4)
	_fx_spark = mk.call(Color(0.6, 0.8, 1.0), 25, 1.0)
	_fx_light = OmniLight3D.new()
	_fx_light.light_color = Color(1.0, 0.88, 0.55)
	_fx_light.light_energy = 0.9
	_fx_light.omni_range = 6.0
	_fx_light.position = Vector3(0, 1.5, 0)
	_fx_light.visible = false
	player.add_child(_fx_light)


func _update_fx() -> void:
	var now := Campaign.abs_time(day, minutes)
	_fx_trail.emitting = camp.fx_active("comete", now)
	_fx_spark.emitting = camp.fx_active("orage", now)
	_fx_light.visible = camp.fx_active("phare", now)


func _sync_stock() -> void:
	# L'inventaire reflète les lots : on ajoute ou on retire la différence.
	var diff := camp.total_qty() - inventory.count("brume")
	var hands_empty := inventory.selected_id() == ""
	if diff > 0:
		var left := inventory.add("brume", diff)
		if left > 0:
			camp.take(left, -1)
	elif diff < 0:
		inventory.remove("brume", -diff)
	# La weed va dans le sac, jamais d'elle-même dans la main : une patrouille la repère en main,
	# et la vente n'a pas besoin qu'on la tienne. Si elle est tombée dans la case tenue, la main passe à une case vide.
	if hands_empty and inventory.selected_id() == "brume":
		for i in range(Inventory.SIZE):
			if inventory.is_empty(i):
				inventory.select(i)
				break
	if inventory.selected_id() == "":
		for i in range(Inventory.SIZE):
			if not inventory.is_empty(i) and inventory.slots[i]["id"] != "brume":
				inventory.select(i)
				break
	_emit_inventory()


func _use_spot(id: String) -> String:
	var ch := _contract_spot(id)
	if ch != "":
		return ch
	if id.begins_with("vitrine_"):
		return _shop_open(id)
	var mh := _mission_spot(id)
	if mh != "":
		return mh
	if id.begins_with("metro_"):
		return "metro" if open_metro(id.trim_prefix("metro_")) else ""
	if id == "train":
		return _train_gate()
	if id == "door":
		return _door_use()
	if id.begins_with("mtp_"):
		return _mtp_spot(id)
	if id.begins_with("car_"):
		return "car" if open_car(id.trim_prefix("car_")) else ""
	if id == "commissariat":
		_commissariat()
		return "commissariat"
	if id.begins_with("nourrice_"):
		_nourrice_menu(id.trim_prefix("nourrice_"))
		return "nourrice"
	if id.begins_with("bus_"):
		var bz := id.trim_prefix("bus_")
		var info: Dictionary = Transit.BUS_STOPS.get(bz, {})
		ui.toast("Arrêt %s — lignes %s. %s Aucune liaison en bus n'est encore jouable ici." % [Transit.station_name(bz), ", ".join(info.get("lines", [])), info.get("note", "")], 8.0)
		return "bus"
	match id:
		"malo_page":
			return malo_page.pick_up()
		"concert_enceinte":
			return concert.take_speaker()
		"concert_brancher":
			return concert.plug()
		"armoire":
			return "armoire" if open_stash() else ""
		"bacs_studio":
			return "grow" if _grow_menu("studio") else ""
		"placard":
			return "grow" if _grow_menu("placard") else ""
		"appart_rep":
			return "grow" if _grow_menu("appart") else ""
		"bed":
			return ask_sleep()
		"shutters", "shutters_f1", "shutters_f2":
			if camp.shutters_open:
				camp.shutters_open = false
				world.set_shutters(false)
				ui.toast("Tu fermes les volets. Plus personne ne voit l'intérieur.", 3.5)
				GameSettings.play_sfx("click")
				_refresh()
				return "shutters_close"
			camp.shutters_open = true
			world.set_shutters(true)
			var tip := "" if camp.curtains_closed else " Avec un plant dans le bac, pense aux rideaux : la rue voit à l'intérieur."
			ui.toast("Tu ouvres les volets. Les toits de Rennes, la gare au loin, un train qui part." + tip, 7.0 if tip != "" else 5.0)
			GameSettings.play_sfx("click")
			if not bool(camp.opening["loic"]):
				camp.loic_writes(day)
				_loic_buzz.call_deferred()
			_refresh()
			return "shutters"
		"curtains", "curtains_f1", "curtains_f2":
			camp.curtains_closed = not camp.curtains_closed
			world.set_curtains(camp.curtains_closed)
			ui.toast("Tu tires les rideaux." if camp.curtains_closed else "Tu ouvres les rideaux.", 3.0)
			GameSettings.play_sfx("click")
			_refresh()
			return "curtains"
		"laptop":
			_laptop_menu()
			return "laptop"
		"graineterie":
			_seed_shop()
			return "graineterie"
		"vetements":
			_clothes_counter()
			return "vetements"
		"cabine":
			enter_fitting()
			return "cabine"
		"pot":
			var now := Campaign.abs_time(day, minutes)
			if camp.pot_ready(now):
				var h := camp.harvest(now)
				var qty: int = h["qty"]
				var fit := mini(qty, inventory.room("brume"))
				if fit > 0:
					camp.add_lot(h["ings"], int(h["quality"]), fit, day)
					_sync_stock()
				if fit < qty:
					camp.pot = {"state": "ready", "yield": qty - fit, "ready_at": 0.0, "ingredients": h["ings"], "care": int(h["care"]), "care_day": 0}
					ui.toast("Sac plein : %d unité(s) restent dans le bac." % (qty - fit), 4.0)
				else:
					ui.toast("Tu récoltes %d unités : %s (qualité %d), rangées dans ton sac : ne les sors pas devant la police." % [qty, Variants.name_of(h["ings"]), int(h["quality"])], 6.0)
				GameSettings.play_sfx("click")
				_sync_world()
				_refresh()
				return "harvest"
			if camp.pot["state"] == "empty":
				_plant_menu()
				return "plantmenu"
			if camp.water(day):
				ui.toast("Tu arroses : qualité en hausse (%d/%d arrosages)." % [int(camp.pot["care"]), Variants.MAX_CARE], 4.0)
				GameSettings.play_sfx("click")
				_refresh()
				return "water"
			ui.toast("La plante pousse. Un arrosage par jour (%d/%d)." % [int(camp.pot["care"]), Variants.MAX_CARE], 3.5)
			return ""
	return ""


# ---------- remise d'un objet : séquence animée, validée seulement au contact ----------

const SALE_CONTACT_S := 0.66
const SALE_BAG_HOLD_S := 2.2
var _sale_k := ""
var _sale_t := 0.0
var _sale_done_t := -1.0
var _force_sell_target := ""


func sale_in_progress() -> bool:
	return _sale_k != ""


func start_sale(k: String) -> String:
	# Premier E : le client regarde, tend la main ; l'échange (argent, stock) n'a lieu qu'au contact.
	if _sale_k != "":
		return "sale"                         # deuxième E pendant la remise : ignoré (jamais de double vente)
	var mot: NpcMotion = world.motion_of.get(k)
	if mot == null or mot.tree == null:
		return "sale" if try_sell() else "nosale"
	if not _sale_ready(k):
		return "nosale"
	_sale_k = k
	_sale_t = 0.0
	mot.face_interest = true
	mot.interest = player
	mot.listening = true
	mot.hide_all_props()
	mot.play_gesture("g_take")
	GameSettings.play_sfx("click")
	return "sale"


func _sale_ready(k: String) -> bool:
	# Mêmes refus que try_sell, sans effet de bord ni paiement.
	if not _can_act() or not camp.demands.has(k) or camp.demands[k]["state"] != "accepted" or npc_ai.has(k):
		return false
	camp.reconcile(inventory.count("brume"), day)
	return camp.total_qty() >= int(camp.demands[k]["qty"])


func _abort_sale(why: String) -> void:
	var mot: NpcMotion = world.motion_of.get(_sale_k)
	if mot != null:
		mot.abort_gesture()
		mot.show_prop("bag", false)
	_sale_k = ""
	_sale_done_t = -1.0
	if why != "":
		ui.toast(why, 3.0)


func _update_sale(delta: float) -> void:
	if _sale_k == "":
		# le sachet reste un instant dans la main de l'acheteur, puis il le range
		if _sale_done_t >= 0.0:
			_sale_done_t += delta
			if _sale_done_t > SALE_BAG_HOLD_S:
				_sale_done_t = -1.0
				for kk in world.motion_of:
					world.motion_of[kk].show_prop("bag", false)
		return
	var k := _sale_k
	var mot: NpcMotion = world.motion_of.get(k)
	var a: Node3D = world.actor(k)
	if mot == null or a == null or finished or dying or phone_open or pause_open or dialog_open or metro_open or card_open or busy:
		_abort_sale("")
		return
	var dist := Vector2(player.global_position.x - a.global_position.x, player.global_position.z - a.global_position.z).length()
	if npc_ai.has(k) or dist > INTERACT_DIST + 1.0 or not camp.demands.has(k) or camp.demands[k]["state"] != "accepted":
		_abort_sale("Tu t'éloignes : l'échange est annulé, personne n'a rien payé.")
		return
	_sale_t += delta
	if _sale_t < SALE_CONTACT_S:
		return
	# contact : l'objet change de main (le stock du joueur baisse, le sachet apparaît dans la main de l'acheteur)
	_sale_k = ""
	_sale_done_t = 0.0
	mot.show_prop("bag", true)
	if not try_sell_for(k):
		mot.show_prop("bag", false)
		_sale_done_t = -1.0


func try_sell_for(k: String) -> bool:
	# Conclut la vente avec le client k (mêmes règles que try_sell, sans viser).
	if not _can_act() or not camp.demands.has(k) or camp.demands[k]["state"] != "accepted":
		return false
	_force_sell_target = k
	var ok := try_sell()
	_force_sell_target = ""
	return ok


func try_sell() -> bool:
	var k := _force_sell_target if _force_sell_target != "" else _look_target(INTERACT_DIST, true)
	if not _can_act() or k == "" or not camp.demands.has(k) or camp.demands[k]["state"] != "accepted":
		return false
	if npc_ai.has(k):
		ui.toast("Il est trop énervé pour traiter avec toi.", 3.0)
		GameSettings.play_sfx("nope")
		return false
	camp.reconcile(inventory.count("brume"), day)
	var qty := int(camp.demands[k]["qty"])
	if camp.total_qty() < qty:
		ui.toast("Il t'en faut %d unité(s) de weed (tu en as %d)." % [qty, inventory.count("brume")], 4.0)
		GameSettings.play_sfx("nope")
		return false
	if zone == "gares" and camp.police_event1_pending(day):
		# palier 1 : incident public, la mission est interrompue
		camp.police_incident(day, k)
		GameSettings.play_sfx("siren")
		_refresh()
		stage.approach(_nearest_cop(), 3.2, 1.5)
		stage.look_at(k, player.global_position + (world.actor(k).global_position - player.global_position).normalized() * 6.0, 6.0, true)
		open_dialog("Patrouille", "« Contrôle de routine. On vous a vu donner quelque chose à ce monsieur. »",
			[{"label": "« Je lui donnais l'heure. »", "do": "police_inc:calm"}, {"label": "(Prendre la fuite)", "do": "police_inc:run"}], false)
		return false
	if k == "laverie" and not camp.first_sale_done() and not _first_sale_seen:
		_first_sale_scene()
		return false
	var before := camp.money
	var now := Campaign.abs_time(day, minutes)
	var res := camp.complete(k, now, day)         # verrou : la demande ne paie qu'une fois
	if res.is_empty():
		return false
	_sync_stock()
	_deliver_effects(k, res, true)
	_money_event(before)
	message_received.emit()
	_refresh()
	return true


func _deliver_effects(k: String, res: Dictionary, announce: bool) -> void:
	var o: Dictionary = offers[k]
	var stars := "★".repeat(int(res["stars"])) + "☆".repeat(5 - int(res["stars"]))
	camp.add_notif("rep_%s_%d_%d" % [k, day, int(minutes)], o["name"], o["name"], "%s  %s" % [stars, res["review"]])
	var gain := int(res["gain"])
	if high.has_bonus("charisme") and gain > 0:
		var extra := int(round(gain * 0.15))
		camp.money += extra
		gain += extra
	var tg := "Vente conclue : +%s. %s : « %s »" % [Campaign.fmt(gain), o["name"], res["review"]]
	# Les gestes de Malo (carnet, coche) sont joués à l'écran : plus de texte qui les décrit.
	if str(res.get("malo", "")) != "":
		_malo_gesture("g_notebook", "notebook")
	if announce:
		GameSettings.play_sfx("sale")
		if k != "malo" and client_smoke_enabled and world.actor(k) != null and _roll(CLIENT_SMOKE_CHANCE):
			_client_smoke(k, tg)                    # il fume d'abord, il donne son avis après
		else:
			ui.toast(_gull(tg), 8.0)
	if res.get("ask", false):
		ui.notify_message()


# ---------- boucle ----------

func _interaction_now() -> Array:
	if not _can_act():
		return ["", ""]
	if carried_body != "":
		return ["interact", "Déposer le corps"]
	if ko_near() != "":
		return ["interact", "Porter (inconscient)"]
	if _look_thing().is_empty() and _can_smoke():
		return ["interact", "Goûter ta weed"]
	var th := _look_thing()
	if th.is_empty():
		return ["", ""]
	match th["type"]:
		"pickup":
			return ["interact", "Ramasser : %s" % world.pickups[th["id"]]["name"]]
		"spot":
			var cverb := _contract_verb(str(th["id"]))
			if cverb != "":
				return ["interact", cverb]
			if str(th["id"]).begins_with("vitrine_"):
				var sfr := _storefront(str(th["id"]))
				return ["interact", "Entrer chez %s" % str(sfr["name"])] if not sfr.is_empty() and SHOPS.has(str(sfr["type"])) else ["", ""]
			match th["id"]:
				"bed":
					return ["interact", "Dormir" if (_is_night() or camp.daily_all_done(day)) else "Se reposer (attendre)"]
				"shutters", "shutters_f1", "shutters_f2":
					return ["interact", "Fermer les volets" if camp.shutters_open else "Ouvrir les volets"]
				"curtains", "curtains_f1", "curtains_f2":
					return ["interact", "Ouvrir les rideaux" if camp.curtains_closed else "Fermer les rideaux"]
				"laptop":
					return ["interact", "Ordinateur : comptes, boutique, production"]
				"bacs_studio":
					return ["interact", "Bacs supplémentaires"] if camp.slot_count("studio") > 0 else ["", ""]
				"placard":
					return ["interact", "Placard de culture"] if bool(camp.grow["placard"]) else ["", ""]
				"appart_rep":
					return ["interact", "Appartement de culture"] if bool(camp.grow["appart"]) else ["", ""]
				"malo_page":
					return ["interact", "Ramasser la page qui s'envole"]
				"concert_enceinte":
					return ["interact", "Prendre l'enceinte de secours"]
				"concert_brancher":
					return ["interact", "Brancher l'enceinte"]
				"armoire":
					return ["interact", "Ouvrir l'armoire"]
				"graineterie":
					return ["interact", "Demander l'échantillon" if camp.mission_at("graineterie") != "" else "Boutique de graines"]
				"laverie_centrale":
					return ["interact", "Payer une machine (3 €)"] if _inside_poi("laverie") else ["", ""]
				"laverie_gerante":
					return ["interact", "Parler à Maryse"] if _inside_poi("laverie") else ["", ""]
				"vetements":
					return ["interact", "Te montrer à la vendeuse" if camp.mission_at("vetements") != "" else "Parler à la vendeuse"]
				"cabine":
					return ["interact", "Essayer des vêtements"]
				"pot":
					var now := Campaign.abs_time(day, minutes)
					if camp.pot_ready(now):
						return ["interact", "Récolter (%d unités)" % int(camp.pot["yield"])]
					if camp.pot["state"] == "empty":
						return ["interact", "Planter une graine"]
					var left := int(ceil((float(camp.pot["ready_at"]) - now) / 60.0))
					if int(camp.pot["care_day"]) != day and int(camp.pot["care"]) < Variants.MAX_CARE:
						return ["interact", "Arroser (encore %d h)" % left]
					return ["interact", "Plante en croissance (encore %d h)" % left]
			if th["id"] == "door":
				var dk := inventory.count("cles") > 0
				if bool(camp.door["locked"]):
					return ["interact", "Déverrouiller la porte (clés)" if dk else "Porte verrouillée (il faut les clés)"]
				return ["interact", "Fermer la porte" if bool(camp.door["open"]) else "Ouvrir la porte"]
			if th["id"] == "train":
				return ["interact", "Prendre le train pour Montpellier" if camp.last_evening(day, minutes) else "Quais (pas de billet pour l'instant)"]
			if str(th["id"]).begins_with("mtp_"):
				return _mtp_prompt(str(th["id"]))
			if str(th["id"]).begins_with("car_"):
				return ["interact", "Monter dans la voiture"] if camp.owns_car and camp.car_zone == str(th["id"]).trim_prefix("car_") else ["", ""]
			if th["id"] == "commissariat":
				return ["interact", "Entrer au commissariat"]
			if str(th["id"]).begins_with("nourrice_"):
				return ["interact", "Parler à %s" % Balance.NOURRICES[str(th["id"]).trim_prefix("nourrice_")]["keeper"]]
			if str(th["id"]).begins_with("metro_"):
				return ["interact", "Prendre le métro"]
			if str(th["id"]).begins_with("bus_"):
				return ["interact", "Lire les lignes de bus"]
			return ["", ""]
	if th["type"] == "extra":
		if th["id"] == "yanis":
			return ["interact", "Parler à Yanis"]
		if str(th["id"]).begins_with("police"):
			return ["interact", "Saluer la patrouille"]
		if str(th["id"]).begins_with("pieton_"):
			return ["interact", gares.prompt_for(str(th["id"]))]
		return ["interact", "Parler à %s" % ("Inès" if th["id"] == "ines" else "Nino")]
	if th["id"] == "malo" and malo_page.carried():
		return ["interact", "Rendre la page à Malo"]
	if th["id"] == "malo" and bool(camp.malo["meet_pending"]):
		return ["interact", "Parler à Malo (rendez-vous)"]
	var k: String = th["id"]
	if camp.demands.has(k) and camp.demands[k]["state"] == "accepted":
		var qty := int(camp.demands[k]["qty"])
		return ["interact", ("Vendre %d unités" % qty) if inventory.count("brume") >= qty else ("Vendre (il te faut %d weed)" % qty)]
	return ["interact", "Parler"]


func target_display_name() -> String:
	# Prénom du personnage réellement visé : la même cible que l'invite d'interaction (donc masqué par un obstacle, hors de portée ou hors axe).
	if not _can_act():
		return ""
	var th := _look_thing()
	if th.is_empty() or not (th["type"] == "npc" or th["type"] == "extra"):
		return ""
	var k := str(th["id"])
	if k.begins_with("police"):
		return ""
	if offers.has(k):
		return str(offers[k]["name"])
	return {"yanis": "Yanis", "ines": "Inès", "nino": "Nino", "mtp_malo": "Malo"}.get(k, "")


func _emit_interaction(force := false) -> void:
	var nm := target_display_name()
	if force or nm != _target_name:
		_target_name = nm
		target_name_changed.emit(nm)
	var cur := _interaction_now()
	if force or cur[1] != interaction_text:
		interaction_text = cur[1]
		interaction_changed.emit(cur[0], cur[1])


var _stuck_t := 0.0


func _process(delta: float) -> void:
	t += delta
	# Filet de sécurité : rien d'ouvert, rien en cours, mais le joueur ne peut ni bouger ni regarder (contrôles restés coupés
	# ou souris non capturée) pendant les premières secondes d'une partie : on lui rend la main sans passer par Échap.
	if t < 8.0 and not _menus_open() and player != null and (not player.controls_enabled or not mouse_captured or _mouse_lost()) and not get_tree().paused:
		_stuck_t += delta
		if _stuck_t > 0.5:
			_stuck_t = 0.0
			player.controls_enabled = true
			_set_mouse(true)
	else:
		_stuck_t = 0.0
	if not finished:
		playtime += delta
	if not finished and not busy and not epilogue:
		minutes += delta
		camp.needs_tick(delta)                # 1 s réelle = 1 min de jeu : la faim et la fatigue suivent l'horloge
		if minutes >= 1440.0:
			minutes -= 1440.0
			_advance_day()
		var mi := int(minutes)
		if mi != _last_clock_min:
			_last_clock_min = mi
			clock_changed.emit(day, minutes)
			world.set_time(minutes)
			if camp.last_evening(day, minutes) and not bool(camp.departure["evening_toast"]):
				camp.departure["evening_toast"] = true
				ui.toast("Dernière soirée à Rennes. Règle tes promesses, vois qui tu veux, ou prends directement le train (quais de la gare).", 9.0)
			if zone == "gares":
				var ann: String = world.rennes.announcement(minutes)
				if ann != "" and not gares.talk_heard():
					ui.toast(ann, 6.0)        # une conversation entendue de près n'est pas coupée par les haut-parleurs
	_emit_interaction()
	ui.process_pad_focus(delta)
	_update_zone()
	_update_fx()
	_check_arrest(delta)
	_check_window_spy(delta)
	_update_police_rings()
	_events_timer -= delta
	if _events_timer <= 0.0:
		_events_timer = 0.5
		_check_events()
		_check_first_outing()
		_check_dette()
		_check_street_event()
		_update_needs()
		_update_strong_moments()
	world.follow(player.global_position)
	gares.update(delta)              # scènes de la rue de Gares (donne les routines, ne déplace personne)
	quartiers.update(delta)          # marché et concert, bus, terrasse : la vie continue même quand on est ailleurs
	malo_page.update(delta)          # la page du carnet de Malo (une seule fois par partie)
	concert.update(delta)            # le concert de Charles-de-Gaulle (une seule fois par partie)
	yanis_chair.update(delta)        # l'appel de Yanis la veille du loyer (une seule fois par partie)
	life.update(delta)               # passants et patrouilles : destination, pas, virages, évitement (dont le joueur)
	world.rennes.update(delta, minutes)
	_update_npcs(delta)
	_update_pursuit(delta)
	_update_chase_music()
	_update_contract(delta)
	_update_ko(delta)
	_update_speaker_focus()
	_update_sale(delta)
	_check_debt_end()
	_update_malo_activity(delta)
	_update_idle_activities(delta)
	world.update_npc_anims(delta, player.global_position)
	for key in world.npcs:
		var n: Node3D = world.npcs[key]
		if world.motion_of.has(key):
			continue       # orientation gérée par NpcMotion (pivot lissé, tête puis corps)
		var d: Vector3 = player.global_position - n.global_position
		if Vector2(d.x, d.z).length() < 9.0:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), 4.0 * delta)
	for key in world.markers:
		var mk: Node3D = world.markers[key]
		mk.visible = camp.demands.has(key) and camp.demands[key]["state"] == "accepted"
		mk.position.y = 2.7 + sin(t * 3.0) * 0.08
