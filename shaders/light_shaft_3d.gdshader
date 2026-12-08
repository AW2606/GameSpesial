shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
// Berkas sinar matahari / lampu lembut bergaya sinematik Ghibli (GL Compatibility).

uniform vec4 shaft_color : source_color = vec4(1.0, 0.92, 0.72, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 0.28;
uniform float sway_speed : hint_range(0.0, 3.0) = 0.55;

void fragment() {
	float edge = sin(UV.x * 3.14159265);
	edge = pow(max(edge, 0.0), 1.75);
	float falloff = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.55);
	float ray = 0.86 + 0.14 * sin(UV.x * 10.0 + TIME * sway_speed);
	float a = edge * falloff * ray * intensity;
	ALBEDO = shaft_color.rgb * a;
	ALPHA = a;
}
