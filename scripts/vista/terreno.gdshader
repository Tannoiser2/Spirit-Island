shader_type spatial;
// Terreno realistico dell'isola: colori e dettagli secondo il tipo di terra,
// la pendenza e la quota; spiaggia vicino al mare, fondale scuro sott'acqua.
// tipo: 0 montagna, 1 giungla, 2 palude, 3 deserto.

uniform int tipo = 1;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D rumore_fine : filter_linear_mipmap, repeat_enable;
uniform vec3 bagliore = vec3(0.0);

varying vec3 pos_mondo;
varying vec3 nor_mondo;
varying float bordo;

void vertex() {
	pos_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nor_mondo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	bordo = COLOR.r;
}

vec3 erba(vec2 p, float n, float f) {
	vec3 a = vec3(0.13, 0.27, 0.08);
	vec3 b = vec3(0.24, 0.36, 0.12);
	return mix(a, b, n) * (0.85 + 0.3 * f);
}

void fragment() {
	vec2 p = pos_mondo.xz;
	float n = texture(rumore, p * 0.35).r;
	float n2 = texture(rumore, p * 1.3 + vec2(3.1, 7.7)).r;
	float f = texture(rumore_fine, p * 6.0).r;
	float h = pos_mondo.y;
	float pend = 1.0 - clamp(nor_mondo.y, 0.0, 1.0);
	vec3 col;
	float rugo = 0.95;
	if (tipo == 0) {
		// montagna: prato in basso, roccia sui pendii, roccia chiara e ghiaioni in alto
		vec3 roccia = mix(vec3(0.33, 0.30, 0.27), vec3(0.50, 0.47, 0.42), n2) * (0.8 + 0.4 * f);
		vec3 roccia_alta = mix(vec3(0.58, 0.56, 0.52), vec3(0.68, 0.66, 0.62), f);
		vec3 prato = erba(p, n, f) * vec3(1.05, 1.0, 0.85);
		float t_roccia = smoothstep(0.18, 0.42, pend + (h - 0.16) * 1.2 + (n - 0.5) * 0.3);
		col = mix(prato, roccia, t_roccia);
		col = mix(col, roccia_alta, smoothstep(0.45, 0.7, h + (n2 - 0.5) * 0.12) * (1.0 - pend * 0.6));
	} else if (tipo == 1) {
		// giungla: sottobosco scuro e umido con chiazze di terra
		vec3 suolo = vec3(0.22, 0.17, 0.10) * (0.8 + 0.4 * f);
		col = mix(erba(p, n, f) * vec3(0.8, 1.0, 0.75), suolo, smoothstep(0.62, 0.8, n2) * 0.7);
		col = mix(col, vec3(0.30, 0.26, 0.18), smoothstep(0.25, 0.5, pend));
	} else if (tipo == 2) {
		// palude: fango, muschio, erbe palustri
		vec3 fango = mix(vec3(0.20, 0.17, 0.11), vec3(0.27, 0.24, 0.15), f);
		vec3 muschio = mix(vec3(0.22, 0.28, 0.12), vec3(0.32, 0.36, 0.16), n);
		col = mix(muschio, fango, smoothstep(0.4, 0.65, n2));
		col *= mix(0.65, 1.0, smoothstep(0.035, 0.075, h));   // umido nelle conche
		rugo = mix(0.35, 0.9, smoothstep(0.035, 0.075, h));
	} else {
		// deserto: sabbia con increspature e sassi
		float incresp = sin(dot(p, vec2(9.0, 4.0)) * 3.0 + n * 12.0) * 0.5 + 0.5;
		vec3 sabbia = mix(vec3(0.74, 0.62, 0.42), vec3(0.83, 0.72, 0.52), n2);
		col = sabbia * (0.9 + 0.12 * incresp + 0.08 * f);
		col = mix(col, vec3(0.55, 0.45, 0.32), smoothstep(0.3, 0.55, pend));
	}
	// spiaggia vicino al mare e fondale sott'acqua
	float sp = smoothstep(0.045, 0.01, h);
	col = mix(col, vec3(0.78, 0.70, 0.52) * (0.9 + 0.15 * f), sp * (tipo == 0 ? 0.6 : 0.85));
	col = mix(col, col * vec3(0.45, 0.62, 0.65), smoothstep(0.0, -0.05, h));
	// confine fra le terre: una linea sottile più scura, come un sentiero
	col *= mix(1.0, 0.62, smoothstep(0.75, 1.0, bordo));
	ALBEDO = col;
	ROUGHNESS = rugo;
	EMISSION = bagliore;
}
