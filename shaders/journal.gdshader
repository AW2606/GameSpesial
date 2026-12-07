shader_type canvas_item;
// Halaman buku harian (polesan sebelum M7): kertas krem bergaris dengan margin merah muda,
// serat kertas, tepi bawah sobek, sedikit noda hangat, dan bayangan lembut di bawahnya.
// Rect diberi bantalan `pad` di setiap sisi untuk bayangan; kertas ada di dalam bantalan itu.

uniform vec4 paper_color : source_color = vec4(0.972, 0.937, 0.866, 1.0);
uniform vec4 line_color : source_color = vec4(0.55, 0.64, 0.82, 0.38);
uniform vec4 margin_color : source_color = vec4(0.88, 0.45, 0.52, 0.55);
uniform vec2 size_px = vec2(480.0, 120.0);
uniform float pad = 8.0;
uniform float line_spacing_px = 21.0;
uniform float line_top_px = 30.0;
uniform float margin_x = 34.0;            // 0 = tanpa garis margin
uniform float torn_bottom = 1.0;          // 1 = tepi bawah sobek
uniform float seed = 0.0;
uniform float shadow_alpha = 0.38;
uniform sampler2D grain : repeat_enable, filter_linear;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(vec2(i, seed)), hash(vec2(i + 1.0, seed)), smoothstep(0.0, 1.0, f));
}

float box_sdf(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = UV * size_px;
	vec2 inner = size_px - vec2(pad * 2.0);
	vec2 q = p - vec2(pad);                 // koordinat di atas kertas

	// tepi kertas yang tidak rata
	float l = noise(q.y * 0.21) * 1.6;
	float r = noise(q.y * 0.19 + 40.0) * 1.6;
	float t = noise(q.x * 0.17 + 80.0) * 1.4;
	float tear = torn_bottom * (noise(q.x * 0.33 + 120.0) * 3.2 + noise(q.x * 1.3 + 7.0) * 1.8);
	float b = 1.0 + tear;
	float inside = step(l, q.x) * step(q.x, inner.x - r) * step(t, q.y) * step(q.y, inner.y - b);

	// bayangan lembut (agak ke kanan bawah)
	vec2 sp = p - (size_px * 0.5 + vec2(1.5, 3.0));
	float sd = box_sdf(sp, inner * 0.5 - vec2(2.0));
	float shadow = (1.0 - smoothstep(-2.0, pad - 1.0, sd)) * shadow_alpha;

	// isi kertas
	vec3 col = paper_color.rgb;
	float g = texture(grain, q / 256.0 + vec2(seed * 0.37, seed * 0.11)).r - 0.5;
	col += g * 0.11;
	// garis-garis biru pucat
	if (q.y > line_top_px - line_spacing_px * 0.5) {
		float ly = mod(q.y - line_top_px, line_spacing_px);
		float line = 1.0 - smoothstep(0.35, 0.95, min(ly, line_spacing_px - ly));
		col = mix(col, line_color.rgb, line * line_color.a);
	}
	// margin merah muda ganda
	if (margin_x > 0.0) {
		float m = 1.0 - smoothstep(0.3, 0.9, abs(q.x - margin_x));
		float m2 = 1.0 - smoothstep(0.3, 0.9, abs(q.x - margin_x - 2.5));
		col = mix(col, margin_color.rgb, max(m, m2 * 0.6) * margin_color.a);
	}
	// kehangatan di tepi (kertas tua) dan sobekan yang lebih terang berserat
	vec2 uvq = q / inner;
	float edge = smoothstep(0.55, 0.0, min(min(uvq.x, 1.0 - uvq.x) * inner.x, min(uvq.y, 1.0 - uvq.y) * inner.y) / 14.0);
	col = mix(col, vec3(0.86, 0.74, 0.56), edge * 0.18);
	float tear_band = torn_bottom * (1.0 - smoothstep(0.0, 2.4, (inner.y - b) - q.y));
	col = mix(col, vec3(1.0, 0.985, 0.95), tear_band * 0.75);

	vec4 paper = vec4(col, paper_color.a);
	vec4 sh = vec4(0.05, 0.03, 0.08, shadow);
	COLOR = mix(sh, paper, inside);
}
