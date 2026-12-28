shader_type canvas_item;
// 絵の外側に、その人の色の細いふちをつける。暗い部屋でも手足まで見えるように
uniform vec4 rim : source_color = vec4(1.0);
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	float near = 0.0;
	for (int i = 0; i < 8; i++) {
		float turn = float(i) * 0.785398;
		near = max(near, texture(TEXTURE, UV + vec2(cos(turn), sin(turn)) * TEXTURE_PIXEL_SIZE * 1.6).a);
	}
	vec4 edge = vec4(rim.rgb, near * rim.a);
	COLOR = mix(edge, own, own.a) * tone;
}
