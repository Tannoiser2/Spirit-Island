shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Lingua di fuoco: quad sempre rivolto alla camera (solo per gli effetti, non per le pedine),
// forma a goccia che tremola con il rumore che scorre verso l'alto.

uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float seme = 0.0;
uniform float intensita = 1.0;

void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float v = 1.0 - UV.y;
	float n = texture(rumore, vec2(UV.x * 0.7 + seme, UV.y * 0.6 + TIME * 0.9 + seme)).r;
	float n2 = texture(rumore, vec2(UV.x * 1.6 - seme, UV.y * 1.4 + TIME * 1.7)).r;
	float w = mix(0.42, 0.04, pow(v, 0.8));
	float dx = abs(UV.x - 0.5 + (n - 0.5) * 0.25 * v);
	float forma = smoothstep(w, w * 0.25, dx) * smoothstep(1.0, 0.45, v + (n2 - 0.5) * 0.5) * smoothstep(0.0, 0.07, v);
	vec3 col = mix(vec3(0.85, 0.16, 0.02), vec3(1.0, 0.72, 0.28), forma * forma);
	col = mix(col, vec3(1.0, 0.95, 0.75), smoothstep(0.75, 1.0, forma) * (1.0 - v));
	ALBEDO = col * forma * 1.5 * intensita;
}
