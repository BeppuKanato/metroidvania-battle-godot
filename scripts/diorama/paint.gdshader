shader_type spatial;
// 絵本のような塗り。光の当たり方をやわらかく広げ、筆のむらを少しだけのせる。

uniform vec3 color : source_color = vec3(0.9, 0.8, 0.6);
uniform vec3 second : source_color = vec3(0.8, 0.7, 0.5);
uniform float mottle = 0.10;
uniform int pattern = 0;      // 0=無地 1=石だたみ 2=縞（横） 3=瓦の段 4=草
uniform float size = 1.0;
uniform float glow = 0.0;

varying vec3 at;
varying vec3 side;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float cloud(vec2 p) { return noise(p) * 0.55 + noise(p * 2.3 + 7.1) * 0.3 + noise(p * 5.9 + 3.7) * 0.15; }

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(side);
	vec2 p = n.y > 0.6 ? at.xz : (n.x > n.z ? at.zy : at.xy);
	vec3 c = color;
	if (pattern == 1) { // 大きさの違う平たい石
		vec2 q = p * size + vec2(noise(p * 0.7), noise(p * 0.7 + 9.0)) * 0.5;
		vec2 cell = floor(q);
		float near = 9.0;
		float next = 9.0;
		vec2 who = vec2(0.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = cell + vec2(float(x), float(y));
				vec2 c0 = g + 0.5 + (vec2(hash(g), hash(g + 5.3)) - 0.5) * 0.7;
				float d = distance(q, c0);
				if (d < near) { next = near; near = d; who = g; } else if (d < next) { next = d; }
			}
		}
		float joint = smoothstep(0.02, 0.13, next - near);
		c = mix(second, mix(color, color * (0.90 + 0.16 * hash(who + 2.0)), 0.9), mix(0.35, 1.0, joint));
	} else if (pattern == 2) {
		c = mix(color, second, step(0.5, fract(p.x * size)));
	} else if (pattern == 3) {
		float row = fract(at.y * size);
		c = mix(color * 0.86, color, smoothstep(0.0, 0.35, row));
	} else if (pattern == 4) {
		c = mix(color, second, cloud(p * 1.7));
	}
	float brush = cloud(p * vec2(1.1, 1.5)) - 0.5;
	c *= 1.0 + brush * mottle * 2.0;
	c *= mix(0.90, 1.03, smoothstep(0.0, 2.6, at.y)); // 地面の近くは少し沈む
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * glow;
}

void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	d = smoothstep(0.30, 0.92, d);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * d;
}
