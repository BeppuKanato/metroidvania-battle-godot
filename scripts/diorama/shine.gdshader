shader_type canvas_item;
// 光る文字。FILL の色で描いた所は金か虹に、LINE の色は同じ色の濃い線、EDGE の色で描いた所は光の走る縁に変える。ほかの色はそのまま。
uniform float time = 0.0;
uniform float rainbow = 0.0; // 0=金 1=虹
uniform float top = 0.0;     // 文字の上端と高さ（画面の点）
uniform float tall = 100.0;
varying vec4 paint;
varying vec2 spot;

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void vertex() {
	paint = COLOR;
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float down = clamp((spot.y - top) / tall, 0.0, 1.0);
	float slant = spot.x + spot.y * 0.45;
	// 0.9秒に1回、ななめに走る光
	float sweep = exp(-pow((mod(slant - time * 1000.0, 900.0) - 450.0) / 38.0, 2.0));
	bool line = distance(paint.rgb, vec3(1.0, 1.0, 0.0)) < 0.02;
	if (line || distance(paint.rgb, vec3(1.0, 0.0, 1.0)) < 0.02) {
		// 金属のように、上が明るく、真ん中で折り返す
		vec3 gold = mix(vec3(1.0, 0.95, 0.45), vec3(1.0, 0.60, 0.08), smoothstep(0.0, 0.52, down));
		gold = mix(gold, mix(vec3(1.0, 0.90, 0.35), vec3(0.98, 0.42, 0.10), smoothstep(0.55, 1.0, down)), step(0.55, down));
		vec3 many = mix(hue(slant / 620.0 - time * 0.55), vec3(1.0), 0.16 + 0.30 * (1.0 - down));
		vec3 c = mix(gold, many, rainbow);
		COLOR.rgb = mix(c, vec3(1.0), sweep * 0.92) * (line ? 0.42 : 1.0);
	} else if (distance(paint.rgb, vec3(0.0, 1.0, 1.0)) < 0.02) {
		float run = 0.5 + 0.5 * sin(slant * 0.035 - time * 9.0);
		COLOR.rgb = mix(vec3(1.0, 0.84, 0.30), vec3(1.0), smoothstep(0.25, 0.75, run));
	}
}
