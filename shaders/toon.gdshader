shader_type spatial;
// Matériau cartoon de Plein Sud (compatible GL Compatibility : aucune fonction Forward+).
// Éclairage doux « à paliers » : une ombre colorée (jamais noire), un passage progressif vers la lumière,
// un léger liseré de contre-jour. Un seul shader pour les bâtiments, le mobilier, les personnages et la végétation.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform vec2 tex_scale = vec2(1.0);
uniform vec3 shade_tint : source_color = vec3(0.62, 0.6, 0.8);   // couleur de l'ombre (bleutée : chaude en pleine lumière, froide à l'ombre)
uniform float light_edge = 0.46;     // seuil entre ombre et lumière (0..1)
uniform float softness = 0.16;       // largeur de la transition
uniform float second_edge = 0.78;    // second palier, plus clair
uniform float rim_strength = 0.18;
uniform float roughness_hint = 0.9;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float alpha_scissor = 0.0;
uniform float sway = 0.0;            // végétation : balancement du feuillage (0 = fixe)
uniform float sway_speed = 1.2;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		float h = max(VERTEX.y, 0.0);
		float ph = wpos.x * 0.6 + wpos.z * 0.8;
		VERTEX.x += sin(TIME * sway_speed + ph) * sway * h * 0.1;
		VERTEX.z += cos(TIME * sway_speed * 0.8 + ph) * sway * h * 0.07;
	}
}

void fragment() {
	vec4 c = albedo;
	if (use_tex) {
		c *= texture(albedo_tex, UV * tex_scale);
	}
	ALBEDO = c.rgb;
	ROUGHNESS = roughness_hint;
	SPECULAR = 0.0;
	EMISSION = emission_color * emission_energy;
	if (alpha_scissor > 0.0) {
		ALPHA = c.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	}
	RIM = rim_strength;
	RIM_TINT = 0.6;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float a = smoothstep(light_edge - softness, light_edge + softness, ndl);
	float b = smoothstep(second_edge - softness, second_edge + softness, ndl);
	float lit = a * 0.78 + b * 0.22;
	vec3 tone = mix(shade_tint, vec3(1.0), lit);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * tone * (1.0 / PI) * 3.1416;
}
