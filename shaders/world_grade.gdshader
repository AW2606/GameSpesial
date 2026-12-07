shader_type canvas_item;
// Color grading layar penuh berbasis warmth (GDD 7.4).
// warmth 0: saturasi 0.75, condong biru-ungu.  warmth 1: saturasi 1.0, bergeser hangat keemasan.
// Piksel yang sudah kuning (Kuning dan benda yang menguning) dilindungi supaya tetap hidup.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float warmth : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));

	// seberapa "kuning" piksel ini
	float yellowness = smoothstep(0.18, 0.45, min(c.r, c.g) - c.b) * smoothstep(0.45, 0.2, abs(c.r - c.g));

	float sat = mix(0.75, 1.0, warmth);
	vec3 graded = mix(vec3(lum), c, sat);
	vec3 cold_tint = vec3(0.93, 0.95, 1.08);
	vec3 warm_tint = vec3(1.07, 1.0, 0.88);
	graded *= mix(cold_tint, warm_tint, smoothstep(0.0, 1.0, warmth));
	graded += vec3(0.02, 0.012, 0.0) * warmth;   // sedikit cahaya keemasan

	COLOR = vec4(mix(graded, c, yellowness), 1.0);
}
