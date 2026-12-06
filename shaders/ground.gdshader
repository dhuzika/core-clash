shader_type canvas_item;
// Ground: big soft light / dark patches in world space, so a field of the same tile
// doesn't look like wallpaper. Brighter patches lean warm, darker ones cool.

uniform float strength = 0.14;

varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(wpos / 2.0) * 2.0;     // stay on the pixel grid
	float k = noise(p / 420.0) * 0.6 + noise(p / 130.0 + 17.0) * 0.4 - 0.5;
	vec3 c = COLOR.rgb * (1.0 + k * strength);
	c += vec3(0.035, 0.02, -0.03) * k;
	COLOR.rgb = c;
}
