shader_type sky;
// Niebo wsi: gradient, duze kreskowkowe slonce, ksiezyc i gwiazdy. Kolory ustawia daylight.gd.
// Celowo bez TIME, bo wtedy oswietlenie z nieba liczyloby sie od nowa w kazdej klatce.

uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 ground : source_color;
uniform vec3 sun_color : source_color;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_dir = vec3(0.0, 1.0, 0.0);
uniform float sun_amount = 1.0;
uniform float glow = 0.3;
uniform float night = 0.0;
uniform float rainbow = 0.0;

// Kolory teczy od srodka na zewnatrz, 0-1.
vec3 stripe(float at) {
	return clamp(vec3(abs(at * 1.2 - 0.95) < 0.55 ? 1.0 : 0.35, 1.0 - abs(at - 0.52) * 2.2, 1.0 - at * 1.9), 0.0, 1.0);
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	float up = EYEDIR.y;
	vec3 color = mix(horizon, top, 1.0 - pow(1.0 - clamp(up, 0.0, 1.0), 3.2));
	color = mix(color, ground, smoothstep(0.0, -0.12, up));
	float near_sun = max(dot(EYEDIR, sun_dir), 0.0);
	// Lune widac najmocniej nisko nad ziemia.
	color += sun_color * glow * (pow(near_sun, 8.0) * 0.55 + pow(near_sun, 90.0) * 0.5) * smoothstep(-0.15, 0.03, up);
	if (!AT_CUBEMAP_PASS && up > -0.02) {
		float edge = smoothstep(-0.012, 0.004, up);
		color = mix(color, mix(sun_color, vec3(1.0), 0.35) * 1.15, smoothstep(0.99895, 0.9992, near_sun) * sun_amount * edge);
		float near_moon = dot(EYEDIR, moon_dir);
		// Sierp: tarcza bez drugiej, przesunietej tarczy.
		vec3 bite = normalize(moon_dir + vec3(0.017, 0.012, 0.0));
		float moon = smoothstep(0.99958, 0.9997, near_moon) * (1.0 - smoothstep(0.99955, 0.99968, dot(EYEDIR, bite)));
		vec3 cell = floor(EYEDIR * 130.0);
		vec3 inside = fract(EYEDIR * 130.0) - 0.5;
		float star = step(0.9965, hash(cell)) * smoothstep(0.32, 0.05, length(inside)) * smoothstep(0.02, 0.35, up);
		color += (vec3(0.95, 0.97, 1.0) * star * (0.4 + 0.6 * hash(cell + 7.0)) + vec3(1.0, 0.95, 0.8) * moon + vec3(0.25, 0.28, 0.4) * pow(max(near_moon, 0.0), 300.0) * 0.35) * night;
	}
	if (!AT_CUBEMAP_PASS && rainbow > 0.0) {
		// Naprzeciw slonca, nisko, zeby luk stal na ziemi.
		vec3 center = normalize(vec3(-sun_dir.x, -0.12, -sun_dir.z));
		float at = (acos(clamp(dot(EYEDIR, center), -1.0, 1.0)) - 0.62) / 0.085;
		float band = smoothstep(0.0, 0.18, at) * smoothstep(1.0, 0.82, at) * smoothstep(-0.01, 0.12, up);
		color = mix(color, color * 0.55 + stripe(at) * 0.6, band * rainbow * 0.62);
		// W srodku luku niebo jest jasniejsze.
		color += vec3(0.05) * rainbow * smoothstep(0.3, -0.4, at) * smoothstep(-0.01, 0.12, up);
	}
	COLOR = color;
}
