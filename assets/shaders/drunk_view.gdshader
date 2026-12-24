shader_type canvas_item;
// Obraz po pijaku, na kacu i podczas trzezwienia. Rysuje sie na swiecie, a pod cenowkami.
// Kazda sila ma zakres 0-1 i przy zerze niczego nie zmienia.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float drunk = 0.0;
uniform float hangover = 0.0;
uniform float panic = 0.0;
// 0-1: jak mocno zacisnelo sie pole widzenia przy tym uderzeniu serca.
uniform float beat = 0.0;
// 0-1: powieki, 1 to oczy zamkniete.
uniform float lids = 0.0;

vec3 view(vec2 uv) {
	return texture(screen, clamp(uv, vec2(0.001), vec2(0.999))).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 middle = uv - 0.5;
	float edge = dot(middle, middle) * 2.0;

	// Swiat plynie, mocniej przy brzegach, zeby srodek zostal czytelny.
	vec2 wave = vec2(sin(uv.y * 7.0 + TIME * 1.3) + 0.6 * sin(uv.y * 13.0 - TIME * 0.9), cos(uv.x * 6.0 + TIME * 1.1));
	uv += wave * 0.0085 * drunk * (0.35 + edge * 1.6);

	// Podwojne widzenie zaczyna sie od polowy skali i nigdy nie stoi w miejscu.
	float twice = smoothstep(0.35, 1.0, drunk);
	vec2 apart = vec2(sin(TIME * 0.8), 0.4 * sin(TIME * 1.1 + 1.0)) * 0.022 * twice;
	vec3 color = view(uv + apart);
	if (twice > 0.001) {
		color = mix(color, view(uv - apart), 0.5);
	}

	// Rozjechane kolory przy brzegach.
	float split = 0.006 * drunk * edge * 2.0 + 0.002 * hangover;
	if (split > 0.0001) {
		vec2 way = normalize(middle + 0.0001) * split;
		color.r = mix(color.r, view(uv + apart + way).r, 0.85);
		color.b = mix(color.b, view(uv - apart - way).b, 0.85);
	}

	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	// Po pierwszym piwie wies jest ladniejsza.
	float merry = smoothstep(0.0, 0.25, drunk) * (1.0 - hangover);
	color = mix(vec3(grey), color, 1.0 + 0.28 * merry - 0.62 * hangover);
	color *= mix(vec3(1.0), vec3(1.05, 1.01, 0.93), merry);
	// Kac: za jasno i za ostro.
	color = mix(color, smoothstep(vec3(0.02), vec3(0.86), color) * 1.06, 0.75 * hangover);

	// Tunel z biciem serca.
	float tunnel = smoothstep(0.62 - 0.2 * beat, 0.05, edge);
	color *= mix(1.0, mix(0.12, 1.0, tunnel), panic);
	color = mix(color, vec3(dot(color, vec3(0.333))), 0.5 * panic);
	color *= 1.0 - drunk * drunk * edge * 0.7;

	// Ciezkie powieki, lekko wygiete.
	float open = (1.0 - lids) * 0.62 - middle.x * middle.x * 0.25 * lids;
	color *= smoothstep(open + 0.02, open - 0.05, abs(middle.y));
	COLOR = vec4(color, 1.0);
}
