shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
// Acqua animata: mare attorno all'isola, pozze della palude e inondazioni.
// Onde con normali vere (riflessi del sole), riflesso del cielo di taglio, schiuma.
// progresso: 0 = asciutto, 1 = terra tutta allagata (avanza dall'origine).

uniform vec4 colore_profondo : source_color = vec4(0.02, 0.13, 0.22, 0.9);
uniform vec4 colore_chiaro : source_color = vec4(0.07, 0.32, 0.40, 0.8);
uniform vec4 colore_schiuma : source_color = vec4(0.9, 0.95, 0.97, 1.0);
uniform vec3 colore_cielo = vec3(0.55, 0.68, 0.78);
uniform float progresso = 1.0;
uniform vec2 origine = vec2(0.0, 0.0);
uniform float raggio_max = 4.0;
uniform float scala_onde = 1.6;
uniform float velocita = 0.6;
uniform bool inondazione = false;
uniform float torbida = 0.0;      // inondazioni: acqua fangosa
uniform float schiuma_mare = 0.35;
// mare: onde che arrivano a riva (maschera della costa)
uniform bool usa_costa = false;
uniform sampler2D costa : filter_linear, repeat_disable;
uniform vec2 costa_origine = vec2(0.0);
uniform vec2 costa_dimensioni = vec2(1.0);

varying vec3 pos_mondo;

float onda(vec2 p, float t) {
	return sin(p.x * 1.7 + t) * 0.5 + sin(p.y * 2.3 - t * 1.3) * 0.35 + sin((p.x + p.y) * 3.1 + t * 0.7) * 0.15
		+ sin(p.x * 5.3 - p.y * 4.1 + t * 2.1) * 0.08;
}

void vertex() {
	pos_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * velocita;
	VERTEX.y += onda(pos_mondo.xz * scala_onde, t) * (inondazione ? 0.02 : 0.012);
}

void fragment() {
	float t = TIME * velocita;
	vec2 p = pos_mondo.xz * scala_onde;
	// normale dalle derivate delle onde (piccole e grandi)
	float e = 0.02;
	float h0 = onda(p * 3.0, t * 1.6);
	float hx = onda((p + vec2(e, 0.0)) * 3.0, t * 1.6);
	float hz = onda((p + vec2(0.0, e)) * 3.0, t * 1.6);
	vec3 n_mondo = normalize(vec3(-(hx - h0) / e * 0.06, 1.0, -(hz - h0) / e * 0.06));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mondo, 0.0)).xyz);
	float w = onda(p, t) * 0.5 + 0.5;
	vec3 col = mix(colore_profondo.rgb, colore_chiaro.rgb, w * 0.55);
	float a = mix(colore_profondo.a, colore_chiaro.a, w);
	col = mix(col, vec3(0.36, 0.30, 0.20), torbida);
	// riflesso del cielo quando si guarda di taglio
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	col = mix(col, colore_cielo, fres * 0.5);
	float increspatura = smoothstep(0.82, 0.99, onda(p * 2.7, t * 1.8) * 0.5 + 0.5);
	if (inondazione) {
		float d = distance(pos_mondo.xz, origine) / max(raggio_max, 0.001);
		float fronte = progresso * 1.15;
		if (d > fronte) { discard; }
		float bordo = smoothstep(fronte - 0.1, fronte, d);
		col = mix(col, colore_schiuma.rgb * vec3(0.95, 0.92, 0.85), bordo * 0.85);
		a = mix(a, 1.0, bordo) * smoothstep(0.0, 0.08, progresso);
		increspatura *= 1.6;
	}
	col = mix(col, colore_schiuma.rgb, clamp(increspatura * schiuma_mare, 0.0, 1.0));
	if (usa_costa) {
		vec2 uvc = (pos_mondo.xz - costa_origine) / costa_dimensioni;
		vec2 mc = texture(costa, uvc).rg;
		float vic = mc.r;
		// acqua bassa più chiara e turchese vicino alla riva
		col = mix(col, vec3(0.12, 0.45, 0.48), smoothstep(0.15, 0.85, vic) * 0.7);
		a = mix(a, 0.6, smoothstep(0.5, 0.95, vic));
		// file di piccole onde che avanzano verso la riva e si rompono in schiuma
		float rumore_onda = onda(p * 1.3, t * 0.7) * 0.06;
		float fronte = fract(vic * 9.0 - TIME * 0.35 + rumore_onda);
		float cresta = smoothstep(0.86, 0.97, fronte) * (1.0 - smoothstep(0.97, 1.0, fronte));
		float fascia = smoothstep(0.12, 0.35, vic) * (1.0 - smoothstep(0.9, 0.99, vic));
		col = mix(col, colore_schiuma.rgb, cresta * fascia * 0.75);
		// battigia: schiuma che va e viene sulla riva
		float riva = smoothstep(0.84, 0.95, vic) * (0.55 + 0.45 * sin(TIME * 1.3 + vic * 20.0 + rumore_onda * 30.0));
		col = mix(col, colore_schiuma.rgb, clamp(riva, 0.0, 1.0) * 0.8);
	}
	ALBEDO = col;
	ALPHA = a;
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
