shader_type spatial;
// 客席の街の人。1つの形をたくさん並べ、1人ずつ色と弾む間をずらす。
render_mode diffuse_lambert_wrap, specular_disabled;
uniform float clock = 0.0;
uniform float cheer = 0.3;   // 盛り上がり 0〜1
uniform float own = 1.0;     // 1=1人ずつの色を塗る 0=pale の色
uniform vec3 pale : source_color = vec3(0.97, 0.95, 0.9);
varying vec3 tint;
void vertex() {
	float when = INSTANCE_CUSTOM.x * 6.283;
	float quick = 5.0 + INSTANCE_CUSTOM.y * 4.0;
	float up = abs(sin(clock * quick * 0.5 + when));
	VERTEX.y += up * (0.05 + 0.42 * cheer * step(0.25, INSTANCE_CUSTOM.z + cheer * 0.6));
	VERTEX.x += sin(clock * 1.7 + when) * 0.03 * VERTEX.y;
	tint = mix(pale, COLOR.rgb, own);
}
void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 1.0;
}
