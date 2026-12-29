shader_type spatial;
// 上から差しこむ光の筋。下へ行くほど薄くなる
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.92, 0.7);
uniform float power = 0.22;
void fragment() {
	float rim = pow(abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = color;
	ALPHA = power * rim * pow(clamp(1.0 - UV.y * 2.0, 0.0, 1.0), 0.8); // 筒の横の面は、UV.y が 0〜0.5;
}
