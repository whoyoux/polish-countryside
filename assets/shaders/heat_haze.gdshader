shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// Rozgrzane powietrze przy horyzoncie: pierscien dookola kamery, ktory faluje tym, co za nim.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture;
uniform float strength = 1.0;

void fragment() {
	float edge = smoothstep(0.0, 0.3, UV.y * 2.0) * (1.0 - smoothstep(0.7, 1.0, UV.y * 2.0));
	float wave = sin(UV.y * 95.0 + TIME * 5.0) * 0.6 + sin(UV.y * 41.0 - TIME * 3.1 + UV.x * 60.0) * 0.4;
	vec2 at = SCREEN_UV + vec2(wave * 0.0021, wave * 0.0007) * edge * strength;
	// Tego, co stoi blizej niz pierscien, nie wolno rozmazac.
	vec4 place = INV_PROJECTION_MATRIX * vec4(at * 2.0 - 1.0, texture(depth, at).r, 1.0);
	if (-place.z / place.w < -VERTEX.z) {
		at = SCREEN_UV;
	}
	ALBEDO = texture(screen, at).rgb;
}
