shader_type spatial;
// Surfaces procédurales du décor (aucune image nécessaire) :
// 0 pierre de granite, 1 enduit, 2 bitume mouillé, 3 dalles de trottoir, 4 ardoise, 5 parquet.

uniform int kind = 0;
uniform vec3 base_color : source_color = vec3(0.45);
uniform float tile = 1.0;
uniform float rough = 0.9;
uniform float dirt = 0.35;

varying vec3 wpos;
varying vec3 wn;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.3) * 0.3 + vnoise(p * 5.1) * 0.15;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(wn);
	vec2 uv;
	if (n.y > n.x && n.y > n.z) {
		uv = wpos.xz;
	} else if (n.x > n.z) {
		uv = wpos.zy;
	} else {
		uv = wpos.xy;
	}
	uv *= tile;
	vec3 col = base_color;
	float r = rough;

	if (kind == 0) {
		vec2 g = uv / vec2(1.0, 0.5);
		float row = floor(g.y);
		g.x += mod(row, 2.0) * 0.5;
		vec2 id = floor(g);
		vec2 f = fract(g);
		float edge = min(f.x, 1.0 - f.x);
		edge = min(edge, min(f.y, 1.0 - f.y) * 0.5);
		float mortar = smoothstep(0.015, 0.05, edge);
		float tone = 0.72 + hash(id) * 0.38 + (fbm(uv * 4.0) - 0.5) * 0.25;
		col = base_color * tone * mix(0.4, 1.0, mortar);
		r = mix(1.0, 0.85, mortar);
	} else if (kind == 1) {
		col = base_color * (0.94 + (fbm(uv * 3.0) - 0.5) * 0.14);
	} else if (kind == 2) {
		// bitume : gravillons, rapiéçages plus sombres, fissures fines, flaques qui reflètent
		float s = hash(floor(uv * 60.0));
		float grain = hash(floor(uv * 220.0));
		float puddle = smoothstep(0.45, 0.68, fbm(uv * 0.35));
		float patch = step(0.74, fbm(uv * 0.12 + 3.0));
		float crack = 1.0 - smoothstep(0.0, 0.025, abs(fbm(uv * 0.9 + 11.0) - 0.5));
		col = base_color * (0.74 + s * 0.28 + grain * 0.14) * mix(1.0, 0.82, patch);
		col *= 1.0 - crack * 0.45;
		col *= mix(1.0, 0.55, puddle);
		r = mix(mix(0.82, 0.9, grain), 0.07, puddle);
	} else if (kind == 3) {
		// dalles de trottoir : joints, arêtes biseautées claires, taches et chewing-gums
		vec2 g = uv / 0.6;
		vec2 id = floor(g);
		vec2 f = fract(g);
		float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float joint = smoothstep(0.02, 0.06, edge);
		float bevel = smoothstep(0.06, 0.12, edge) - smoothstep(0.12, 0.2, edge);
		float stain = smoothstep(0.55, 0.8, fbm(uv * 0.5 + 7.0));
		float gum = step(0.985, hash(floor(uv * 14.0))) * step(length(fract(uv * 14.0) - 0.5), 0.28);
		col = base_color * (0.8 + hash(id) * 0.4) * mix(0.5, 1.0, joint);
		col *= 1.0 + bevel * 0.12;
		col *= mix(1.0, 0.8, stain);
		col = mix(col, vec3(0.2, 0.2, 0.22), gum * 0.8);
		r = mix(0.9, 0.3, step(0.72, hash(id + 7.0)));
	} else if (kind == 4) {
		vec2 u = vec2(wpos.x, wpos.z + wpos.y * 1.3) * tile;
		vec2 g = u / vec2(0.35, 0.22);
		float row = floor(g.y);
		g.x += mod(row, 2.0) * 0.5;
		vec2 id = floor(g);
		vec2 f = fract(g);
		float joint = smoothstep(0.0, 0.1, min(min(f.x, 1.0 - f.x) * 0.6, f.y));
		col = base_color * (0.7 + hash(id) * 0.55) * mix(0.55, 1.0, joint);
		r = 0.45;
	} else if (kind == 5) {
		float id = floor(uv.x / 0.16);
		float off = hash(vec2(id, 1.0)) * 5.0;
		float seg = floor((uv.y + off) / 1.3);
		float fx = fract(uv.x / 0.16);
		float joint = smoothstep(0.0, 0.06, min(fx, 1.0 - fx));
		float grain = vnoise(vec2(uv.x * 45.0, (uv.y + off) * 2.5));
		col = base_color * (0.78 + hash(vec2(id, seg)) * 0.4) * (0.9 + grain * 0.2) * mix(0.55, 1.0, joint);
		r = 0.5;
	}

	if (kind == 0 || kind == 1) {
		col *= mix(1.0 - dirt, 1.0, smoothstep(0.0, 2.8, wpos.y));
	}
	ALBEDO = col;
	ROUGHNESS = r;
}
