extends RefCounted
# Sons générés en code (budget 0 € : aucun fichier audio externe).


static func _edge(i: int, n: int, rate: int, loop: bool) -> float:
	# fondu de 6 ms au début et à la fin : plus de « clic » quand le son démarre ou s'arrête (pas pour les boucles)
	if loop:
		return 1.0
	var f := maxi(1, int(0.006 * rate))
	return clampf(minf(float(i), float(n - 1 - i)) / float(f), 0.0, 1.0)


static func render(events: Array, total: float, rate := 22050, loop := false) -> AudioStreamWAV:
	# events : [fréquence, début (s), durée (s), volume]
	var n := int(total * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for e in events:
		var f: float = e[0]
		var i0 := int(float(e[1]) * rate)
		var cnt := int(float(e[2]) * rate)
		var vol: float = e[3]
		for k in range(cnt):
			var i := i0 + k
			if i >= n:
				break
			var x := float(k) / float(cnt)
			var env := 0.0
			if loop:
				env = pow(sin(PI * x), 2.0)
			else:
				env = minf(1.0, float(k) / (0.004 * rate)) * exp(-5.0 * x)
			buf[i] += sin(TAU * f * float(k) / rate) * vol * env
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		data.encode_s16(i * 2, int(clampf(buf[i] * _edge(i, n, rate, loop), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = n
	return w


static func click() -> AudioStreamWAV:
	return render([[880.0, 0.0, 0.08, 0.5]], 0.1)


static func phone() -> AudioStreamWAV:
	return render([[660.0, 0.0, 0.12, 0.45], [880.0, 0.1, 0.16, 0.45]], 0.3)


static func message() -> AudioStreamWAV:
	return render([[1175.0, 0.0, 0.14, 0.4], [1568.0, 0.12, 0.25, 0.4]], 0.45)


static func sale() -> AudioStreamWAV:
	return render([[988.0, 0.0, 0.15, 0.4], [1319.0, 0.1, 0.15, 0.4], [1568.0, 0.2, 0.35, 0.4]], 0.6)


static func hit() -> AudioStreamWAV:
	return render([[120.0, 0.0, 0.14, 0.8], [75.0, 0.02, 0.18, 0.7]], 0.22)


static func hurt() -> AudioStreamWAV:
	return render([[170.0, 0.0, 0.18, 0.8], [105.0, 0.05, 0.28, 0.7]], 0.4)


static func gull() -> AudioStreamWAV:
	return render([[900.0, 0.0, 0.12, 0.6], [1300.0, 0.1, 0.16, 0.6], [800.0, 0.26, 0.2, 0.5]], 0.5)


static func siren() -> AudioStreamWAV:
	return render([[700.0, 0.0, 0.25, 0.5], [950.0, 0.25, 0.25, 0.5], [700.0, 0.5, 0.25, 0.5], [950.0, 0.75, 0.25, 0.5]], 1.0)


static func glass() -> AudioStreamWAV:
	return render([[2300.0, 0.0, 0.05, 0.5], [3300.0, 0.015, 0.06, 0.45], [1800.0, 0.04, 0.09, 0.4], [2700.0, 0.08, 0.12, 0.35], [3900.0, 0.12, 0.1, 0.25], [2100.0, 0.18, 0.14, 0.2]], 0.4)


static func reload_sound() -> AudioStreamWAV:
	return render([[420.0, 0.0, 0.04, 0.6], [1500.0, 0.02, 0.03, 0.5], [300.0, 0.55, 0.05, 0.6], [1900.0, 0.58, 0.03, 0.5], [700.0, 0.95, 0.06, 0.55]], 1.1)


static func shot() -> AudioStreamWAV:
	return render([[900.0, 0.0, 0.03, 1.0], [300.0, 0.0, 0.12, 0.9], [110.0, 0.02, 0.2, 0.8]], 0.3)


static func nope() -> AudioStreamWAV:
	return render([[190.0, 0.0, 0.18, 0.5]], 0.2)


static func chase() -> AudioStreamWAV:
	# Boucle rapide (~172 BPM) : basse en croches, arpège aigu, pulsation de grosse caisse. Pour la poursuite.
	var eighth := 0.174
	var bass := [55.0, 55.0, 55.0, 65.4, 55.0, 55.0, 73.4, 65.4]
	var lead := [440.0, 523.3, 659.3, 523.3, 440.0, 523.3, 784.0, 659.3]
	var ev := []
	for i in range(32):
		var t := i * eighth
		ev.append([bass[i % 8] * 2.0, t, eighth, 0.22])
		ev.append([lead[(i * 3) % 8], t, eighth, 0.1])
		if i % 2 == 0:
			ev.append([48.0, t, eighth * 1.6, 0.3])
	return render(ev, 32.0 * eighth, 22050, true)


static func pad() -> AudioStreamWAV:
	# Nappe lente et douce, 12 s, bouclable (chaque accord démarre et finit à zéro).
	var chords := [
		[220.0, 261.6, 329.6],
		[174.6, 220.0, 261.6],
		[196.0, 261.6, 329.6],
		[196.0, 246.9, 293.7],
	]
	var ev := []
	for i in range(chords.size()):
		for f in chords[i]:
			ev.append([f, i * 3.0, 3.0, 0.1])
	return render(ev, 12.0, 8000, true)


static func _noise(total: float, env: Callable, smooth: float, rate := 22050, seed := 7) -> AudioStreamWAV:
	# Bruit filtré (passe-bas à un pôle) sous une enveloppe : vent, papier, carnet qui claque.
	var n := int(total * rate)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var data := PackedByteArray()
	data.resize(n * 2)
	var y := 0.0
	for i in range(n):
		y += (rng.randf_range(-1.0, 1.0) - y) * smooth
		var v: float = y * float(env.call(float(i) / float(n))) * _edge(i, n, rate, false)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


static func wind() -> AudioStreamWAV:
	# rafale : souffle qui monte puis retombe (1,8 s)
	return _noise(1.8, func(x: float) -> float: return 0.9 * pow(sin(PI * x), 1.6) * (0.75 + 0.25 * sin(x * 23.0)), 0.06)


static func notebook() -> AudioStreamWAV:
	# carnet qu'on referme d'un coup sec : claquement bref et sourd
	return _noise(0.16, func(x: float) -> float: return 1.4 * exp(-28.0 * x), 0.35, 22050, 11)


static func paper() -> AudioStreamWAV:
	# feuille qui glisse sur le trottoir
	return _noise(0.5, func(x: float) -> float: return 0.35 * sin(PI * x), 0.5, 22050, 23)


# ---------- concert de Charles-de-Gaulle (lot 5) ----------
# Une seule chanson de 4 mesures (la mineur, fa, do, sol ; 100 battements par minute, 9,6 s), bouclable :
# le groupe joue le morceau, la foule en chante le refrain. Tables d'onde : une période par note, lue en boucle.

const SONG_BEAT := 0.6
const SONG_LEN := 9.6
# refrain : [note MIDI, début (temps), durée (temps)]
const REFRAIN := [[76, 0.0, 1.0], [72, 1.0, 0.5], [74, 1.5, 0.5], [76, 2.0, 2.0],
	[77, 4.0, 1.0], [76, 5.0, 0.5], [74, 5.5, 0.5], [72, 6.0, 2.0],
	[72, 8.0, 1.0], [74, 9.0, 1.0], [76, 10.0, 1.0], [79, 11.0, 1.0],
	[74, 12.0, 1.5], [71, 13.5, 0.5], [74, 14.0, 2.0]]
const SONG_CHORDS := [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
const SONG_ROOTS := [45, 41, 48, 43]


static func _midi(n: float) -> float:
	return 440.0 * pow(2.0, (n - 69.0) / 12.0)


static func _wave(harm: Array, size := 512) -> PackedFloat32Array:
	# une période : somme d'harmoniques [rang, amplitude], normalisée
	var t := PackedFloat32Array()
	t.resize(size + 1)
	var peak := 0.0
	for i in range(size):
		var v := 0.0
		for h in harm:
			v += sin(TAU * float(h[0]) * float(i) / float(size)) * float(h[1])
		t[i] = v
		peak = maxf(peak, absf(v))
	for i in range(size):
		t[i] /= maxf(peak, 0.001)
	t[size] = t[0]
	return t


static func _vowel(f0: float) -> PackedFloat32Array:
	# voix sur « a » : harmoniques pondérées par les formants (≈ 750, 1200 et 2600 Hz)
	var harm: Array = []
	var h := 1
	while float(h) * f0 < 3200.0 and h < 24:
		var f := float(h) * f0
		var g := 0.25 * exp(-pow((f - 750.0) / 260.0, 2.0)) + 0.18 * exp(-pow((f - 1200.0) / 300.0, 2.0)) \
			+ 0.05 * exp(-pow((f - 2600.0) / 400.0, 2.0)) + 0.35 / float(h)
		harm.append([h, g])
		h += 1
	return _wave(harm)


static func _play(buf: PackedFloat32Array, tab: PackedFloat32Array, f: float, t0: float, dur: float, vol: float, rate: int,
		att := 0.01, rel := 0.08, vib := 0.0, loop_len := 0.0) -> void:
	# lit la table d'onde à la fréquence f, avec attaque, relâche et vibrato ; en boucle, ce qui dépasse revient au début
	var n := buf.size()
	var cnt := int(dur * rate)
	var i0 := int(t0 * rate)
	var ph := 0.0
	var size := tab.size() - 1
	for k in range(cnt):
		var tt := float(k) / float(rate)
		var env := minf(1.0, tt / att) * minf(1.0, (dur - tt) / rel)
		var ff := f * (1.0 + vib * sin(TAU * 5.2 * tt) * minf(1.0, tt / 0.3))
		ph += ff * float(size) / float(rate)
		if ph >= float(size):
			ph -= float(size)
		var ip := int(ph)
		var fr := ph - float(ip)
		var v := (tab[ip] * (1.0 - fr) + tab[ip + 1] * fr) * vol * env
		var i := i0 + k
		if i >= n:
			if loop_len <= 0.0:
				break
			i -= n
		buf[i] += v


static func _to_wav(buf: PackedFloat32Array, rate: int, loop: bool, gain := 1.0) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in range(buf.size()):
		data.encode_s16(i * 2, int(clampf(buf[i] * gain * _edge(i, buf.size(), rate, loop), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w


static func band(rate := 16000) -> AudioStreamWAV:
	# le groupe : grosse caisse, caisse claire, charleston, basse, accords, mélodie au synthé
	var n := int(SONG_LEN * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var saw := _wave([[1, 1.0], [2, 0.5], [3, 0.33], [4, 0.25], [5, 0.2]])
	var organ := _wave([[1, 1.0], [2, 0.4], [4, 0.2]])
	var lead := _wave([[1, 1.0], [3, 0.3], [5, 0.12]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for bar in range(4):
		var b0 := bar * 4.0 * SONG_BEAT
		for e in range(8):                                          # basse en croches
			_play(buf, saw, _midi(SONG_ROOTS[bar]), b0 + e * SONG_BEAT * 0.5, SONG_BEAT * 0.45, 0.22, rate, 0.005, 0.05)
		for note in SONG_CHORDS[bar]:                               # accords sur les contretemps
			for e in range(4):
				_play(buf, organ, _midi(note), b0 + (e + 0.5) * SONG_BEAT, SONG_BEAT * 0.4, 0.07, rate, 0.01, 0.1)
		for beat in range(4):
			var t0 := b0 + beat * SONG_BEAT
			if beat % 2 == 0:                                       # grosse caisse : sinus grave qui chute
				var cnt := int(0.25 * rate)
				for k in range(cnt):
					var tt := float(k) / float(rate)
					var i := int(t0 * rate) + k
					if i < n:
						buf[i] += sin(TAU * (55.0 + 90.0 * exp(-tt * 30.0)) * tt) * 0.55 * exp(-tt * 14.0)
			else:                                                   # caisse claire : bruit bref
				var cnt2 := int(0.18 * rate)
				for k in range(cnt2):
					var i2 := int(t0 * rate) + k
					if i2 < n:
						buf[i2] += rng.randf_range(-1.0, 1.0) * 0.22 * exp(-float(k) / float(rate) * 22.0)
			for half in range(2):                                   # charleston
				var i3 := int((t0 + half * SONG_BEAT * 0.5) * rate)
				for k in range(int(0.04 * rate)):
					if i3 + k < n:
						buf[i3 + k] += rng.randf_range(-1.0, 1.0) * 0.05 * exp(-float(k) / float(rate) * 90.0)
	for nt in REFRAIN:
		_play(buf, lead, _midi(float(nt[0])), float(nt[1]) * SONG_BEAT, float(nt[2]) * SONG_BEAT * 0.95, 0.12, rate, 0.02, 0.12, 0.004)
	return _to_wav(buf, rate, true, 0.9)


static func choir(rate := 16000, voices := 6, seed := 3) -> AudioStreamWAV:
	# la foule chante le refrain : voix d'hommes et de femmes un peu décalées (justesse, attaque), brouhaha dessous
	var n := int(SONG_LEN * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var tabs := {}
	for v in range(voices):
		var octave := -12.0 if v % 2 == 0 else -24.0                # femmes une octave sous la mélodie, hommes deux
		var detune := rng.randf_range(-0.18, 0.18)
		var late := rng.randf_range(0.0, 0.09)
		var vol := rng.randf_range(0.09, 0.14)
		for nt in REFRAIN:
			var m := float(nt[0]) + octave
			if not tabs.has(m):
				tabs[m] = _vowel(_midi(m))
			_play(buf, tabs[m], _midi(m + detune), float(nt[1]) * SONG_BEAT + late, float(nt[2]) * SONG_BEAT * 0.92, vol, rate,
				0.06, 0.15, 0.007, SONG_LEN)
	var y := 0.0
	for i in range(n):                                              # brouhaha
		y += (rng.randf_range(-1.0, 1.0) - y) * 0.08
		buf[i] += y * 0.12
	return _to_wav(buf, rate, true, 1.1)


static func applause(rate := 16000, secs := 5.0) -> AudioStreamWAV:
	# applaudissements : des centaines de claquements brefs, qui montent puis s'éteignent
	var n := int(secs * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for c in range(int(secs * 90.0)):
		var t0 := rng.randf() * secs
		var x := t0 / secs
		var g := pow(sin(PI * minf(1.0, x * 1.6)), 0.6) * (1.0 - x * 0.6) * rng.randf_range(0.3, 1.0)
		var i0 := int(t0 * rate)
		var y := 0.0
		for k in range(int(0.03 * rate)):
			if i0 + k >= n:
				break
			y += (rng.randf_range(-1.0, 1.0) - y) * 0.55
			buf[i0 + k] += y * g * 0.5 * exp(-float(k) / float(rate) * 160.0)
	return _to_wav(buf, rate, false)


static func power_cut() -> AudioStreamWAV:
	# la sono lâche : un « poc » sourd dans les enceintes, puis le ronflement qui s'éteint
	var rate := 16000
	var n := int(1.4 * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(rate)
		buf[i] = sin(TAU * 70.0 * t) * 0.9 * exp(-t * 18.0) + sin(TAU * 50.0 * t) * 0.18 * exp(-t * 2.5) + sin(TAU * 100.0 * t) * 0.08 * exp(-t * 3.0)
	return _to_wav(buf, rate, false)


static func chair() -> AudioStreamWAV:
	# chaise pliante qu'on traîne sur du carrelage : frottements saccadés (accroche, glisse), un peu grinçants
	var rate := 22050
	var n := int(0.9 * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var y := 0.0
	var ph := 0.0
	for i in range(n):
		var t := float(i) / float(rate)
		var x := t / 0.9
		var stick := pow(absf(sin(t * TAU * 11.0 + sin(t * 9.0) * 2.0)), 6.0)        # accroches successives
		y += (rng.randf_range(-1.0, 1.0) - y) * 0.3
		ph += (420.0 + 160.0 * sin(t * 7.0)) / float(rate)
		var squeak := sin(TAU * ph) * 0.25 + sin(TAU * ph * 2.03) * 0.1
		var env := minf(1.0, x * 12.0) * minf(1.0, (1.0 - x) * 6.0)
		buf[i] = (y * 0.8 + squeak) * stick * env * 0.9
	return _to_wav(buf, rate, false)


# ---------- sons placés dans la rue (lot 8) ----------
# Joués par WorldSounds à l'endroit de l'action. Un fichier res://assets/audio/<nom>.ogg, s'il existe, les remplace.

static func shutter() -> AudioStreamWAV:
	# auvent métallique qu'on replie : cliquetis des lames qui s'enroulent, puis un choc en butée (1,7 s)
	var rate := 22050
	var n := int(1.7 * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var y := 0.0
	for i in range(n):
		var t := float(i) / float(rate)
		y += (rng.randf_range(-1.0, 1.0) - y) * 0.45
		var roll := 0.0
		if t < 1.35:
			var rate_l := 16.0 + 10.0 * t                       # les lames passent de plus en plus vite
			roll = pow(absf(sin(PI * t * rate_l)), 14.0) * (0.55 + 0.3 * sin(t * 3.0))
		var ring := sin(TAU * 930.0 * t) * 0.18 + sin(TAU * 1460.0 * t) * 0.08
		var hit := 0.0
		if t >= 1.35:
			var u := t - 1.35
			hit = exp(-u * 16.0) * (1.0 + sin(TAU * 140.0 * u) * 0.8)
		buf[i] = (y * 0.7 + ring) * roll * 0.8 + (y * 0.6 + ring * 0.5) * hit
	return _to_wav(buf, rate, false)


static func crate() -> AudioStreamWAV:
	# cagette en bois posée sur une pile : coup sourd et bref
	var rate := 22050
	var n := int(0.32 * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 43
	var y := 0.0
	for i in range(n):
		var t := float(i) / float(rate)
		y += (rng.randf_range(-1.0, 1.0) - y) * 0.25
		var t2 := maxf(0.0, t - 0.09)                             # deux appuis : un coin, puis l'autre
		buf[i] = (sin(TAU * 118.0 * t) * 0.9 + y * 0.6) * exp(-t * 30.0) + (sin(TAU * 131.0 * t2) * 0.6 + y * 0.4) * exp(-t2 * 34.0) * float(t >= 0.09)
	return _to_wav(buf, rate, false)


static func wheels() -> AudioStreamWAV:
	# roulettes d'un diable chargé de caisses sur les pavés : grondement et petits chocs réguliers (boucle de 1,2 s)
	var rate := 22050
	var n := int(1.2 * rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var y := 0.0
	for i in range(n):
		var t := float(i) / float(rate)
		y += (rng.randf_range(-1.0, 1.0) - y) * 0.07
		var joint := pow(absf(sin(PI * t * 7.5)), 30.0)          # joints des pavés : 9 chocs par boucle, bouclage sans saut
		var rattle := sin(TAU * 310.0 * t) * 0.12 * joint
		buf[i] = y * 2.2 * (0.6 + 0.4 * joint) + rattle + (rng.randf() - 0.5) * 0.5 * joint
	return _to_wav(buf, rate, true, 0.8)


static func murmur(seed := 5, low := true) -> AudioStreamWAV:
	# deux voix qui parlent, sans mots : syllabes sur la voyelle « a », intonation qui monte et descend (boucle de 6 s)
	var rate := 16000
	var secs := 6.0
	var buf := PackedFloat32Array()
	buf.resize(int(secs * rate))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var tabs := {}
	var t := 0.05
	var voice := 0
	while t < secs - 0.4:
		var f0: float = (118.0 if low else 205.0) if voice == 0 else (205.0 if low else 118.0)
		var words := rng.randi_range(4, 9)                        # une réplique, puis l'autre répond
		for w in range(words):
			var d := rng.randf_range(0.09, 0.22)
			var f := f0 * (1.0 + 0.12 * sin(float(w) / float(words) * PI) + rng.randf_range(-0.05, 0.05))
			var key := int(f / 6.0)
			if not tabs.has(key):
				tabs[key] = _vowel(float(key) * 6.0)
			if t + d < secs:
				_play(buf, tabs[key], f, t, d, 0.22, rate, 0.02, 0.05)
			t += d + rng.randf_range(0.02, 0.07)
		t += rng.randf_range(0.25, 0.6)
		voice = 1 - voice
	# un peu étouffé : passe-bas à un pôle
	var yy := 0.0
	for i in range(buf.size()):
		yy += (buf[i] - yy) * 0.35
		buf[i] = yy
	return _to_wav(buf, rate, true, 1.6)
