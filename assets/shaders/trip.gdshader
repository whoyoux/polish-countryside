shader_type canvas_item;
// Obraz po halucynku: faluje i zmienia kolory. strength od 0 do 1.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;

vec3 turn_hue(vec3 color, float angle) {
	const vec3 k = vec3(0.57735);
	float c = cos(angle);
	return color * c + cross(k, color) * sin(angle) + k * dot(k, color) * (1.0 - c);
}

void fragment() {
	vec2 wave = vec2(sin(SCREEN_UV.y * 14.0 + TIME * 2.1), cos(SCREEN_UV.x * 11.0 + TIME * 1.7)) * 0.012 * strength;
	vec3 color = texture(screen, clamp(SCREEN_UV + wave, 0.0, 1.0)).rgb;
	float angle = strength * (sin(TIME * 0.7) * 1.4 + (SCREEN_UV.x - 0.5) * 1.2);
	COLOR = vec4(clamp(turn_hue(color, angle), 0.0, 1.0), 1.0);
}
