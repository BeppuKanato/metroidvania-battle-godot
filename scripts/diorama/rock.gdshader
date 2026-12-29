shader_type spatial;
// 迷宮の岩。入口（空いている所）の近くは少し明るく、奥ほど暗い。頂点の色の r が「空きからの遠さ」
render_mode cull_disabled;

uniform vec3 near : source_color = vec3(0.45, 0.38, 0.52);
uniform vec3 deep : source_color = vec3(0.12, 0.10, 0.20);

varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = at.xy + at.z * 0.7;
	float n = noise(p * 0.8) * 0.6 + noise(p * 2.1) * 0.4;
	ALBEDO = mix(near, deep, smoothstep(0.0, 1.0, COLOR.r + (n - 0.5) * 0.25)) * (0.9 + n * 0.2);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float d = smoothstep(0.25, 0.95, dot(NORMAL, LIGHT) * 0.5 + 0.5);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * d;
}
