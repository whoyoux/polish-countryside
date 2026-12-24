shader_type spatial;
render_mode cull_disabled;
// Korony, trawa i klosy na wietrze. Im wyzej nad ziemia, tym mocniej sie chyla. Sile ustawia wind.gd.

uniform sampler2D palette : source_color, filter_linear_mipmap;
uniform float strength = 0.25;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	// Podmuch idzie przez wies jak fala, a kazde drzewo i kazda galaz ma troche swojego rytmu.
	float wave = sin(TIME * 0.9 - at.x * 0.07 - at.z * 0.03) * 0.5 + 0.5;
	float shake = sin(TIME * (1.6 + 1.4 * strength) + at.x * 1.3 + at.z * 1.7) * 0.6 + sin(TIME * 4.7 + VERTEX.x * 2.1 + VERTEX.z * 1.7 + at.x) * 0.25;
	float lean = strength * (0.35 + 0.65 * wave) * (0.5 + 0.5 * shake);
	vec3 push = vec3(1.0, 0.0, 0.3) * lean * min(VERTEX.y, 7.0) * 0.075;
	push.y = -dot(push.xz, push.xz) * 0.25;
	// Drzewa sa poobracane, a wiatr wieje w jedna strone.
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * push) / size;
}

void fragment() {
	ALBEDO = texture(palette, UV).rgb;
	ROUGHNESS = 1.0;
}
