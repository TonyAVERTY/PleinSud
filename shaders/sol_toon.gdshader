shader_type spatial;
// Sol cartoon : dallage ou bitume dessinés en coordonnées monde (les morceaux de dalle découpés restent raccord),
// même éclairage à paliers que toon.gdshader. GL Compatibility.

uniform vec4 albedo : source_color = vec4(0.75, 0.72, 0.67, 1.0);
uniform int kind = 0;                 // 0 = dalles décalées, 1 = bitume, 2 = grandes dalles
uniform vec2 tile = vec2(0.9, 0.45);  // taille d'une dalle (m)
uniform float joint = 0.05;           // épaisseur du joint (part de la dalle)
uniform float joint_dark = 0.16;
uniform float variation = 0.05;
uniform vec3 shade_tint : source_color = vec3(0.62, 0.6, 0.8);
uniform float light_edge = 0.46;
uniform float softness = 0.16;
uniform float second_edge = 0.78;

varying vec3 wpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = albedo.rgb;
	vec2 p = wpos.xz;
	if (kind == 1) {
		vec2 cell = floor(p * 0.7);
		col *= 1.0 + (hash(cell) - 0.5) * variation * 1.6;
	} else {
		vec2 t = (kind == 2) ? vec2(1.8, 1.8) : tile;
		vec2 uv = p / t;
		float row = floor(uv.y);
		uv.x += (kind == 2) ? 0.0 : mod(row, 2.0) * 0.5;
		vec2 id = floor(uv);
		vec2 f = fract(uv);
		float ex = min(f.x, 1.0 - f.x) * t.x;
		float ey = min(f.y, 1.0 - f.y) * t.y;
		float line = 1.0 - smoothstep(joint * 0.5, joint * 0.5 + 0.015, min(ex, ey));
		col *= 1.0 + (hash(id) - 0.5) * variation * 2.0;
		col *= 1.0 - line * joint_dark;
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float a = smoothstep(light_edge - softness, light_edge + softness, ndl);
	float b = smoothstep(second_edge - softness, second_edge + softness, ndl);
	float lit = a * 0.78 + b * 0.22;
	vec3 tone = mix(shade_tint, vec3(1.0), lit);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * tone * (1.0 / PI) * 3.1416;
}
