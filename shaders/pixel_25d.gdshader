shader_type canvas_item;
// Post-proses sinematik bersih & lembut (tanpa dithering/noise kasar):
// - Sorotan hangat keemasan & bayangan pastel lembut
// - Penyesuaian saturasi halus
// - Vignette sangat tipis di sudut layar

uniform float warmth_lift : hint_range(0.0, 0.25) = 0.025;
uniform float saturation : hint_range(0.8, 1.3) = 1.03;
uniform float vignette : hint_range(0.0, 0.4) = 0.08;
uniform vec3 shadow_tint : source_color = vec3(0.98, 0.99, 1.03);
uniform vec3 highlight_tint : source_color = vec3(1.01, 1.00, 0.96);

void fragment() {
	vec3 col = texture(TEXTURE, UV).rgb;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	// Saturasi lembut agar warna kuning & pastel tampak segar tanpa berlebih
	col = mix(vec3(lum), col, saturation);

	// Harmoni bayangan lembut & sorotan hangat
	vec3 tint = mix(shadow_tint, highlight_tint, smoothstep(0.18, 0.88, lum));
	col *= tint;
	col += vec3(0.024, 0.018, 0.0) * warmth_lift * smoothstep(0.42, 0.96, lum);

	// Soft highlight rolloff agar awan/plester krem tidak silau putih
	vec3 soft_hi = col / (1.0 + max(col - vec3(0.84), vec3(0.0)) * 0.42);
	col = mix(col, soft_hi, smoothstep(0.75, 1.0, lum));

	// Vignette tipis & lembut
	vec2 d = UV - vec2(0.5);
	float vig = 1.0 - dot(d, d) * vignette * 1.4;
	col *= clamp(vig, 0.72, 1.0);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
