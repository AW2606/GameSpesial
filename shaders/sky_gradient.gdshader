shader_type canvas_item;
// Langit senja bergradasi + bintang berkelip (GDD 7.3, 7.5 lapisan 1).
// warmth 0..1: bintang menguning di ≥0.75, langit keemasan mendekati 1.0 (GDD 7.4).

uniform float warmth : hint_range(0.0, 1.0) = 0.0;
uniform float horizon = 0.80;          // posisi garis cakrawala (0 = atas, 1 = bawah)
uniform float star_density = 0.0035;
uniform float scroll_x = 0.0;          // pergeseran bintang sangat kecil mengikuti kamera
uniform float reduce_motion = 0.0;
uniform int palette = 0;              // 0 senja · 1 pagi · 2 sore hujan · 3 malam
uniform float star_amount = 1.0;

const vec3 NIGHT = vec3(0.043, 0.075, 0.188);   // #0B1330
const vec3 DUSK = vec3(0.114, 0.169, 0.353);    // #1D2B5A
const vec3 PURPLE = vec3(0.306, 0.290, 0.494);  // #4E4A7E
const vec3 ROSE = vec3(0.659, 0.431, 0.525);    // #A86E86
const vec3 ORANGE = vec3(0.906, 0.643, 0.431);  // #E7A46E
const vec3 PALE = vec3(0.969, 0.835, 0.549);    // #F7D58C
const vec3 YELLOW = vec3(1.0, 0.824, 0.247);    // #FFD23F

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 sky(float t) {
	// t: 0 = atas layar, 1 = cakrawala
	vec3 c = mix(NIGHT, DUSK, smoothstep(0.0, 0.35, t));
	c = mix(c, PURPLE, smoothstep(0.30, 0.62, t));
	c = mix(c, ROSE, smoothstep(0.58, 0.80, t));
	c = mix(c, ORANGE, smoothstep(0.78, 0.93, t));
	c = mix(c, PALE, smoothstep(0.93, 1.0, t));
	return c;
}

vec3 morning(float t) {
	vec3 c = mix(vec3(0.42, 0.53, 0.74), vec3(0.62, 0.71, 0.86), smoothstep(0.0, 0.55, t));
	c = mix(c, vec3(0.93, 0.85, 0.82), smoothstep(0.5, 0.9, t));
	c = mix(c, vec3(0.99, 0.93, 0.82), smoothstep(0.88, 1.0, t));
	return c;
}

vec3 rainy(float t) {
	vec3 c = mix(vec3(0.24, 0.27, 0.40), vec3(0.42, 0.45, 0.58), smoothstep(0.0, 0.6, t));
	return mix(c, vec3(0.62, 0.62, 0.70), smoothstep(0.6, 1.0, t));
}

vec3 night(float t) {
	vec3 c = mix(NIGHT * 0.8, NIGHT, smoothstep(0.0, 0.4, t));
	c = mix(c, DUSK, smoothstep(0.4, 0.85, t));
	return mix(c, PURPLE * 0.8, smoothstep(0.85, 1.0, t));
}

vec3 golden(float t) {
	vec3 c = mix(vec3(0.20, 0.17, 0.30), vec3(0.62, 0.36, 0.38), smoothstep(0.0, 0.5, t));
	c = mix(c, vec3(0.98, 0.66, 0.36), smoothstep(0.45, 0.85, t));
	c = mix(c, vec3(1.0, 0.88, 0.55), smoothstep(0.85, 1.0, t));
	return c;
}

void fragment() {
	vec2 uv = UV;
	float t = clamp(uv.y / horizon, 0.0, 1.0);
	vec3 base = sky(t);
	float sun_amt = 1.0;
	float stars = star_amount;
	if (palette == 1) { base = morning(t); sun_amt = 0.5; stars = 0.0; }
	else if (palette == 2) { base = rainy(t); sun_amt = 0.0; stars = 0.0; }
	else if (palette == 3) { base = night(t); sun_amt = 0.0; }
	vec3 col = mix(base, golden(t), smoothstep(0.85, 1.0, warmth));

	// cahaya matahari di cakrawala
	vec2 sun = vec2(0.5, horizon);
	float d = length((uv - sun) * vec2(1.0, 2.2));
	col += ORANGE * 0.22 * exp(-d * 4.0) * sun_amt;
	col += PALE * 0.12 * exp(-d * 12.0) * sun_amt;

	// bintang (hanya di langit bagian atas)
	vec2 grid = floor((uv + vec2(scroll_x, 0.0)) * vec2(640.0, 360.0));
	float h = hash(grid);
	if (h < star_density * stars) {
		float tw = 0.65 + 0.35 * sin(TIME * (1.0 + h * 900.0) * (1.0 - reduce_motion) + h * 6283.0);
		float fade = 1.0 - smoothstep(0.15, 0.6, t);
		vec3 star_col = mix(vec3(0.95, 0.93, 1.0), YELLOW, smoothstep(0.70, 0.80, warmth));
		col = mix(col, star_col, fade * tw * (0.5 + 0.5 * fract(h * 977.0)));
	}
	COLOR = vec4(col, 1.0);
}
