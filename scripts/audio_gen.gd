extends RefCounted
# Sons générés en code (budget 0 € : aucun fichier audio externe).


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
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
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


static func reload() -> AudioStreamWAV:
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
