shader_type canvas_item;
render_mode blend_add;
// Pendar lembut aditif untuk benda bercahaya (lampu, kunang-kunang, Kuning).

uniform vec4 glow_color : source_color = vec4(1.0, 0.824, 0.247, 1.0);
uniform float intensity = 0.5;
uniform float pulse_speed = 1.2;
uniform float pulse_amount = 0.12;

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = pow(max(0.0, 1.0 - d), 2.2);
	float p = 1.0 + pulse_amount * sin(TIME * pulse_speed);
	COLOR = vec4(glow_color.rgb, a * intensity * p * glow_color.a);
}
