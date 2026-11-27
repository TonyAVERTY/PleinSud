shader_type spatial;
// Eau (mer de Montpellier, Vilaine) : petites vagues par sommes de sinus sur la normale, reflet net, couleur selon l'angle.

uniform vec4 deep : source_color = vec4(0.03, 0.2, 0.35, 1.0);
uniform vec4 shallow : source_color = vec4(0.1, 0.45, 0.55, 1.0);
uniform float wave_scale = 1.0;
uniform float speed = 0.6;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * wave_scale;
	float t = TIME * speed;
	float dx = cos(p.x * 1.7 + t) * 0.35 + cos(p.x * 3.1 - p.y * 1.3 + t * 1.4) * 0.2 + cos((p.x + p.y) * 6.0 + t * 2.0) * 0.08;
	float dz = cos(p.y * 1.3 + t * 0.8) * 0.35 + cos(p.y * 2.7 + p.x * 0.9 - t * 1.2) * 0.2 + cos((p.y - p.x) * 5.5 - t * 1.7) * 0.08;
	vec3 n = normalize(vec3(-dx * 0.12, 1.0, -dz * 0.12));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(shallow.rgb, deep.rgb, facing);
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	METALLIC = 0.0;
}
