shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
// Permukaan air bersih berkilau (untuk Embung A ITERA & genangan hujan/kampus).

uniform vec4 base_color : source_color = vec4(0.34, 0.58, 0.82, 0.88);
uniform vec4 glint_color : source_color = vec4(0.95, 0.96, 0.88, 0.95);
uniform float ripple_speed : hint_range(0.2, 6.0) = 1.6;
uniform bool is_oval = true;

void fragment() {
	float rim = 1.0;
	if (is_oval) {
		vec2 d = (UV - vec2(0.5)) * vec2(2.0, 2.2);
		float r = length(d);
		if (r > 0.96) {
			discard;
		}
		rim = smoothstep(0.96, 0.68, r);
	}
	float wave = sin(UV.y * 28.0 + sin(UV.x * 16.0 + TIME * ripple_speed) * 1.4);
	float shimmer = smoothstep(0.62, 0.96, wave);
	float fres = smoothstep(0.0, 0.35, UV.y) * 0.22;
	float gl = clamp(shimmer * 0.36 + fres, 0.0, 1.0) * rim;
	vec3 col = mix(base_color.rgb, glint_color.rgb, gl);
	ALBEDO = col;
	ALPHA = base_color.a * rim;
}
