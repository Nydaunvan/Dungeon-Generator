shader_type spatial;
render_mode cull_disabled;
// Tapis de salle dessiné par la carte graphique : bordure à filets, losanges, trame du tissu (et usure en gothique).
// Aucune image : la netteté ne dépend pas d'une résolution de texture (les détails fins s'effacent avec la distance grâce aux dérivées).
// Les couleurs sont données en sRGB, le calcul se fait comme l'ancien dessin pixel par pixel, puis le résultat est converti.

uniform vec2 cells = vec2(1.0, 1.0);   // taille du tapis en cases
uniform vec3 field_c = vec3(0.2, 0.2, 0.3);
uniform vec3 trim_c = vec3(0.7, 0.6, 0.3);
uniform vec3 dark_c = vec3(0.1, 0.1, 0.15);
uniform bool worn = false;             // tapis ancien (gothique) : usure par plaques, bord effrangé, losanges qui s'effacent

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float pnoise(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 i0 = mod(i, period);
	vec2 i1 = mod(i + 1.0, period);
	float a = h21(vec2(i0.x, i0.y));
	float b = h21(vec2(i1.x, i0.y));
	float c = h21(vec2(i0.x, i1.y));
	float d = h21(vec2(i1.x, i1.y));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float ss(float a, float b, float x) {
	float w = fwidth(x) * 0.75;
	return smoothstep(a - w, b + w, x);
}

void fragment() {
	vec2 p = UV * cells;                              // en cases
	float edge = min(min(p.x, cells.x - p.x), min(p.y, cells.y - p.y));
	vec3 trim = trim_c;
	vec3 field = field_c;
	vec3 dark = dark_c;
	if (worn) {
		trim = mix(trim * 0.5, vec3(0.38, 0.33, 0.29), 0.35);
		field = mix(field, vec3(0.2, 0.1, 0.11), 0.65) * 0.88;
		dark = dark * 0.8;
	}
	vec3 c = field;
	c = mix(c, dark, 1.0 - ss(0.115, 0.135, edge));
	c = mix(c, trim, 1.0 - ss(0.075, 0.095, edge));
	c = mix(c, dark, 1.0 - ss(0.045, 0.06, edge));
	c = mix(c, trim, 1.0 - ss(0.015, 0.03, edge));
	// losanges répétés au cœur du tapis
	float inner = ss(0.15, 0.19, edge);
	vec2 q = abs(fract(p) - 0.5);
	float d = q.x + q.y;
	vec3 pat = field;
	pat = mix(pat, dark, 1.0 - ss(0.26, 0.29, d));
	pat = mix(pat, trim * 0.85, 1.0 - ss(0.19, 0.22, d));
	pat = mix(pat, field * 0.8, 1.0 - ss(0.07, 0.1, d));
	float pv = 1.0;
	if (worn) {
		float hh = h21(floor(p) + vec2(3.0, 7.0));
		pv = hh > 0.45 ? 1.0 : (hh > 0.2 ? 0.55 : 0.25);
	}
	c = mix(c, pat, inner * pv);
	// fibres et trame : très fines, elles s'estompent quand un pixel couvre plusieurs fils
	vec2 th = p * 260.0;
	float fade = 1.0 - smoothstep(0.25, 0.8, max(fwidth(th.x), fwidth(th.y)));
	float g = h21(floor(th * 0.5));
	float weave = 0.5 + 0.5 * sin(th.x * 3.14159) * sin(th.y * 3.14159);
	float k = 0.95 + fade * (0.1 * (g - 0.5) + 0.05 * (weave - 0.5));
	if (worn) {
		k = 0.88 + fade * (0.1 * (g - 0.5) + 0.14 * (weave - 0.5)) + 0.06 * sin(th.x * 0.6) * fade;
	}
	float edge_n = 0.0;
	if (worn) {
		vec2 f = UV;
		k *= 0.68 + 0.32 * pnoise(f * cells * 5.0, 4096.0);
		edge_n = (pnoise(f * cells * 17.0, 4096.0) - 0.5) * 0.1 + (pnoise(f * cells * 90.0, 4096.0) - 0.5) * 0.012;
	}
	float a = smoothstep(0.0, max(0.006, fwidth(edge) * 1.5), edge + edge_n);
	ALBEDO = pow(clamp(c * k, 0.0, 1.0), vec3(2.2));
	ALPHA = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
}
