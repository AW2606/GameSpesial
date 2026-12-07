shader_type canvas_item;
// Kertas buku catatan krem bergaris dengan tepi sedikit kusut (GDD 7.7). Dipakai di M2 untuk NotebookText.

uniform vec4 paper_color : source_color = vec4(0.969, 0.933, 0.863, 1.0);
uniform vec4 line_color : source_color = vec4(0.62, 0.68, 0.80, 0.35);
uniform float line_spacing_px = 18.0;
uniform vec2 size_px = vec2(320.0, 120.0);
uniform float edge_rough = 2.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(float x) { float i = floor(x); float f = fract(x); return mix(hash(vec2(i, 0.0)), hash(vec2(i + 1.0, 0.0)), smoothstep(0.0, 1.0, f)); }

void fragment() {
	vec2 p = UV * size_px;
	// tepi kusut: potong sedikit secara acak di keempat sisi
	float l = noise(p.y * 0.15) * edge_rough;
	float r = noise(p.y * 0.15 + 50.0) * edge_rough;
	float t = noise(p.x * 0.15 + 100.0) * edge_rough;
	float b = noise(p.x * 0.15 + 150.0) * edge_rough;
	float inside = step(l, p.x) * step(p.x, size_px.x - r) * step(t, p.y) * step(p.y, size_px.y - b);

	float line = 1.0 - smoothstep(0.0, 1.0, abs(mod(p.y, line_spacing_px) - line_spacing_px * 0.5) - 0.0);
	line *= step(line_spacing_px, p.y);
	vec3 col = mix(paper_color.rgb, line_color.rgb, line * line_color.a);
	col += (hash(floor(p)) - 0.5) * 0.025;
	COLOR = vec4(col, paper_color.a * inside);
}
