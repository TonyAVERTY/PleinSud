extends RefCounted
# Réseau de transport de la campagne : zones jouables, métro (lignes a et b), bus.
# Métro : tracé donné par le brief (portion jouable). Bus : voir BUS_* plus bas.

const FARE_METRO := 2                 # euros (le ticket STAR coûte environ 1,70 € : à confirmer sur star.fr)
const MINUTES_PER_STOP := 3           # durée de jeu par station

# zones jouables : origine dans le monde, rectangle marchable (local), arrivée depuis le métro
const ZONES := {
	"gares": {"name": "Gares", "origin": Vector3(0, 0, 0), "rect": Rect2(-24, -7, 48, 16),
		"arrive": Vector3(15.6, 0.05, 3.2), "yaw": PI},
	"cdg": {"name": "Charles-de-Gaulle", "origin": Vector3(200, 0, 0), "rect": Rect2(-26, -18, 52, 36),
		"arrive": Vector3(-18.0, 0.05, 9.2), "yaw": -PI / 2.0},
	"republique": {"name": "République", "origin": Vector3(400, 0, 0), "rect": Rect2(-26, -18, 52, 36),
		"arrive": Vector3(18.0, 0.05, 11.5), "yaw": PI / 2.0},
	"sainte_anne": {"name": "Sainte-Anne", "origin": Vector3(600, 0, 0), "rect": Rect2(-26, -18, 52, 36),
		"arrive": Vector3(0.0, 0.05, 11.0), "yaw": 0.0},
	"montpellier": {"name": "Montpellier", "origin": Vector3(800, 0, 0), "rect": Rect2(-26, -18, 52, 36),
		"arrive": Vector3(-20.0, 0.05, 2.0), "yaw": -PI / 2.0},
}

const STATION_NAMES := {
	"montpellier": "Montpellier",
	"gares": "Gares", "cdg": "Charles-de-Gaulle", "republique": "République",
	"sainte_anne": "Sainte-Anne", "saint_germain": "Saint-Germain",
}

const LINES := {
	"a": ["gares", "cdg", "republique", "sainte_anne"],
	"b": ["gares", "saint_germain", "sainte_anne"],
}
const LINE_COLORS := {"a": Color("#6CA6E0"), "b": Color("#C9A3E6")}      # lignes inventées : bleu et lilas (ni sodium, ni rouge)
const TRANSFERS := ["gares", "sainte_anne"]       # correspondances a <-> b

# Bus : seuls les arrêts et lignes relevés sur des sources publiques sont affichés (voir docs/JOURNAL.md).
# Une liaison jouable n'est activée qu'une fois confirmée sur le plan STAR.
const BUS_STOPS := {
	"republique": {"lines": ["N1", "N2", "N3", "N4", "N5"],
		"note": "Lignes de nuit au départ de République (Kennedy Guyenne, La Poterie, Bruz, Cesson-Sévigné, Parc des Gayeulles)."},
	"cdg": {"lines": ["55", "56", "59"],
		"note": "Lignes vers Le Rheu, Mordelles et Chavagne."},
}
# liaisons jouables : {"from", "to", "line", "minutes", "verified"} (vide tant que non confirmé)
const BUS_LINKS: Array = []


# stationnement de la voiture, par quartier (position locale)
const PARKING := {
	"gares": Vector3(2.0, 0, 5.6), "cdg": Vector3(21.0, 0, 13.0),
	"republique": Vector3(-4.0, 0, 12.4), "sainte_anne": Vector3(21.0, 0, 12.5),
}


static func car_options(zone: String, fuel: int, minutes: int) -> Array:
	var out: Array = []
	for z in ZONES:
		if z != zone and z != "montpellier":
			out.append({"mode": "car", "line": "", "dest": z, "stops": 1, "inter": [], "minutes": minutes, "fare": fuel,
				"toward": station_name(z)})
	return out


static func station_name(id: String) -> String:
	return str(STATION_NAMES.get(id, id))


static func zone_has_station(zone: String) -> bool:
	return ZONES.has(zone)


static func lines_at(station: String) -> Array:
	var out: Array = []
	for l in LINES:
		if LINES[l].has(station):
			out.append(l)
	return out


static func options(station: String, bus_links: Array = BUS_LINKS) -> Array:
	# Trajets possibles depuis une station, dans les deux sens. Saint-Germain est annoncé mais sans zone jouable.
	var out: Array = []
	for l in LINES:
		var stops: Array = LINES[l]
		var i: int = stops.find(station)
		if i < 0:
			continue
		for j in range(stops.size()):
			if j == i:
				continue
			var dest: String = stops[j]
			if not ZONES.has(dest):
				continue
			var step := 1 if j > i else -1
			var inter: Array = []
			var k := i + step
			while k != j:
				inter.append(stops[k])
				k += step
			out.append({"mode": "metro", "line": l, "dest": dest, "stops": absi(j - i), "inter": inter,
				"minutes": absi(j - i) * MINUTES_PER_STOP, "fare": FARE_METRO,
				"toward": station_name(stops[stops.size() - 1] if step > 0 else stops[0])})
	for b in bus_links:
		if b.get("from", "") == station and bool(b.get("verified", false)) and ZONES.has(str(b.get("to", ""))):
			out.append({"mode": "bus", "line": str(b["line"]), "dest": str(b["to"]), "stops": 1, "inter": [],
				"minutes": int(b["minutes"]), "fare": FARE_METRO, "toward": station_name(str(b["to"]))})
	return out


static func route(from: String, to: String) -> Array:
	# Itinéraire en métro entre deux stations : 1 trajet direct (le moins d'arrêts) ou 2 avec une correspondance.
	# Chaque étape : {"line", "from", "to", "toward", "stops"}. [] si même station ou pas de liaison.
	if from == to or not STATION_NAMES.has(from) or not STATION_NAMES.has(to):
		return []
	var best: Array = []
	for l in LINES:
		var leg := _leg(l, from, to)
		if not leg.is_empty() and (best.is_empty() or int(leg["stops"]) < int(best[0]["stops"])):
			best = [leg]
	if not best.is_empty():
		return best
	var best_n := 1 << 20
	for t in TRANSFERS:
		for l1 in LINES:
			for l2 in LINES:
				if l1 == l2:
					continue
				var a := _leg(l1, from, t)
				var b := _leg(l2, t, to)
				if a.is_empty() or b.is_empty():
					continue
				var n := int(a["stops"]) + int(b["stops"])
				if n < best_n:
					best_n = n
					best = [a, b]
	return best


static func _leg(line: String, from: String, to: String) -> Dictionary:
	var st: Array = LINES[line]
	var i := st.find(from)
	var j := st.find(to)
	if i < 0 or j < 0 or i == j:
		return {}
	return {"line": line, "from": from, "to": to, "stops": absi(j - i),
		"toward": station_name(st[st.size() - 1] if j > i else st[0])}


static func route_text(legs: Array) -> String:
	var parts: Array = []
	for i in range(legs.size()):
		var g: Dictionary = legs[i]
		parts.append("%s ligne %s direction %s jusqu'à %s" % ["Prends la" if i == 0 else "puis la", str(g["line"]), g["toward"], station_name(g["to"])])
	return ", ".join(parts) + "."


static func ride_text(opt: Dictionary) -> String:
	if opt["mode"] == "car":
		return "Voiture → %s · %d min · %d € d'essence" % [station_name(opt["dest"]), opt["minutes"], opt["fare"]]
	return "%s %s → %s · %d min · %d €" % ["Ligne" if opt["mode"] == "metro" else "Bus", str(opt["line"]).to_upper() if opt["mode"] == "metro" else opt["line"], station_name(opt["dest"]), opt["minutes"], opt["fare"]]


static func zone_at(pos: Vector3) -> String:
	for id in ZONES:
		var z: Dictionary = ZONES[id]
		var o: Vector3 = z["origin"]
		var r: Rect2 = z["rect"]
		if r.has_point(Vector2(pos.x - o.x, pos.z - o.z)) and pos.y > -0.6 and pos.y < 4.0:
			return id
	return ""


# départs fictifs affichés en gare (heure en minutes depuis minuit)
const DEPARTURES := [
	[0, "TGV 8601", "Paris-Montparnasse", "voie 3"], [12, "TER 17312", "Saint-Malo", "voie 5"],
	[25, "TER 17420", "Nantes", "voie 2"], [40, "TGV 8605", "Paris-Montparnasse", "voie 4"],
	[50, "TER 17118", "Vitré", "voie 1"],
]


static func next_departures(minutes: float, count := 4) -> Array:
	var out: Array = []
	var base := int(floor(minutes / 60.0)) * 60
	var guard := 0
	while out.size() < count and guard < 6:
		for d in DEPARTURES:
			var t: int = base + int(d[0])
			if float(t) >= minutes and out.size() < count:
				out.append({"time": t, "train": d[1], "dest": d[2], "track": d[3]})
		base += 60
		guard += 1
	return out


static func hm(t: int) -> String:
	var m := t % 1440
	return "%02d:%02d" % [m / 60, m % 60]
