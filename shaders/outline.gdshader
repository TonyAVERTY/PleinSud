shader_type spatial;
render_mode cull_front, unshaded;
// Contour « coque inversée » : posé en next_pass d'un matériau (personnages, objets importants).
// Fin, sombre et teinté (jamais noir pur) ; l'épaisseur s'adapte à la distance pour rester lisible de loin.

uniform vec4 outline_color : source_color = vec4(0.12, 0.1, 0.16, 1.0);
uniform float width = 0.007;
uniform float distance_gain = 0.0022;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float d = max(-view.z, 0.5);
	VERTEX += NORMAL * (width + distance_gain * d);
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
