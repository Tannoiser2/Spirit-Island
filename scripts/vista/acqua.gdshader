shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
// Acqua animata: usata sia per il mare attorno all'isola sia per le inondazioni.
// progresso: 0 = asciutto, 1 = terra tutta allagata (avanza dall'origine).

uniform vec4 colore_profondo : source_color = vec4(0.05, 0.25, 0.42, 0.92);
uniform vec4 colore_chiaro : source_color = vec4(0.35, 0.7, 0.85, 0.85);
uniform vec4 colore_schiuma : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform float progresso = 1.0;
uniform vec2 origine = vec2(0.0, 0.0);
uniform float raggio_max = 4.0;
uniform float scala_onde = 1.6;
uniform float velocita = 0.6;
uniform bool inondazione = false;
uniform float schiuma_mare = 0.35;

varying vec3 pos_mondo;

float onda(vec2 p, float t) {
	return sin(p.x * 1.7 + t) * 0.5 + sin(p.y * 2.3 - t * 1.3) * 0.35 + sin((p.x + p.y) * 3.1 + t * 0.7) * 0.15;
}

void vertex() {
	pos_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * velocita;
	VERTEX.y += onda(pos_mondo.xz * scala_onde, t) * (inondazione ? 0.025 : 0.015);
}

void fragment() {
	float t = TIME * velocita;
	vec2 p = pos_mondo.xz * scala_onde;
	float w = onda(p, t) * 0.5 + 0.5;
	float increspatura = smoothstep(0.78, 0.98, onda(p * 2.7, t * 1.8) * 0.5 + 0.5);
	vec3 col = mix(colore_profondo.rgb, colore_chiaro.rgb, w * 0.6);
	float a = mix(colore_profondo.a, colore_chiaro.a, w);
	if (inondazione) {
		float d = distance(pos_mondo.xz, origine) / max(raggio_max, 0.001);
		float fronte = progresso * 1.15;
		if (d > fronte) { discard; }
		float bordo = smoothstep(fronte - 0.12, fronte, d);
		col = mix(col, colore_schiuma.rgb, bordo * 0.9);
		a = mix(a, 1.0, bordo) * smoothstep(0.0, 0.08, progresso);
	}
	col = mix(col, colore_schiuma.rgb, increspatura * schiuma_mare);
	ALBEDO = col;
	ALPHA = a;
	ROUGHNESS = 0.18;
	METALLIC = 0.0;
	SPECULAR = 0.35;
}
