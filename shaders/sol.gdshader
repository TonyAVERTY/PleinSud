shader_type spatial;
// Sol texturé (chaussée, dalles, pavés) : projection horizontale en coordonnées monde, une seule lecture par texture.
// Moins coûteux que la projection triplanaire ; l'échelle reste identique sur toutes les dalles découpées.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float meters = 2.0;
uniform float normal_strength = 0.8;
uniform bool has_normal = false;
uniform bool has_rough = false;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz / meters;
	ALBEDO = texture(albedo_tex, uv).rgb * tint.rgb;
	ROUGHNESS = has_rough ? texture(rough_tex, uv).g : 0.9;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
}
