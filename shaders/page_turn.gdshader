shader_type canvas_item;
// Transisi halaman: kertas krem menyapu dari kanan ke kiri dengan tepi melengkung
// dan bayangan lembut. progress 0→1 = menutup, 1→2 = membuka (terus ke kiri).

uniform float progress = 0.0;
uniform vec4 paper_color : source_color = vec4(0.969, 0.933, 0.863, 1.0);
uniform bool fade_only = false;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	// garis-garis buku catatan tipis
	float lines = smoothstep(0.035, 0.0, abs(fract(uv.y * 18.0) - 0.5) - 0.47) * 0.08;
	float grain = (hash(floor(uv * vec2(640.0, 360.0))) - 0.5) * 0.03;
	vec3 paper = paper_color.rgb - vec3(lines * 0.6, lines * 0.5, lines * 0.2) + grain;

	if (fade_only) {
		float a = progress <= 1.0 ? progress : 2.0 - progress;
		COLOR = vec4(paper, a);
	} else {
		// tepi halaman: x posisi bergantung y (lengkung), bergerak dari kanan ke kiri
		float bend = 0.06 * sin(uv.y * 3.14159);
		float edge_close = 1.15 - progress * 1.3 + bend;           // tepi kiri kertas saat menutup
		float edge_open = 1.15 - (progress - 1.0) * 1.3 + bend;     // tepi kanan kertas saat membuka
		float inside;
		float shadow;
		if (progress <= 1.0) {
			inside = step(edge_close, uv.x);
			shadow = smoothstep(0.08, 0.0, edge_close - uv.x) * (1.0 - inside) * 0.35;
		} else {
			inside = 1.0 - step(edge_open, uv.x);
			shadow = smoothstep(0.08, 0.0, uv.x - edge_open) * (1.0 - inside) * 0.35;
		}
		// sedikit gelap di dekat tepi kertas (lipatan)
		float fold = (progress <= 1.0) ? smoothstep(0.12, 0.0, uv.x - edge_close) : smoothstep(0.12, 0.0, edge_open - uv.x);
		vec3 col = paper * (1.0 - fold * 0.12 * inside);
		COLOR = vec4(mix(vec3(0.04, 0.05, 0.12), col, inside), max(inside, shadow));
	}
}
