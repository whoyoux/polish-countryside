shader_type canvas_item;
// Srebrna farba na zdrapce. Maska mowi, gdzie jeszcze jest (alfa 1), a brzeg starcia jest poszarpany.

uniform sampler2D mask : filter_linear;
uniform vec2 area = vec2(480.0, 400.0);

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 at = UV * area;
	float left = texture(mask, UV).a + (grain(at / 2.0) - 0.5) * 0.35;
	// Ukosne pasy z monetami, jak nadruk na farbie.
	float band = step(0.5, fract((at.x + at.y) / 44.0));
	vec3 silver = mix(vec3(0.71, 0.74, 0.77), vec3(0.78, 0.81, 0.83), band);
	vec2 cell = vec2(mod(at.x + 40.0 * mod(floor(at.y / 40.0), 2.0) * 0.5, 40.0), mod(at.y, 40.0)) - 20.0;
	float ring = length(cell);
	silver = mix(silver, vec3(0.62, 0.65, 0.69), step(ring, 9.0) - step(ring, 6.5));
	// Odblask jedzie powoli po calej zdrapce.
	float shine = fract(TIME * 0.22) * 2.6 - 0.8;
	silver += 0.16 * smoothstep(0.12, 0.0, abs((UV.x + UV.y * 0.4) - shine));
	silver += (grain(at) - 0.5) * 0.05;
	// Ciemniejszy rant tam, gdzie farba juz odlazi.
	silver *= mix(0.62, 1.0, smoothstep(0.5, 0.85, left));
	COLOR = vec4(silver, step(0.5, left));
}
