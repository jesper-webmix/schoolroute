shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D forest : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tile = 7.0;
uniform float rock_scale = 6.0;
uniform float snow_height = 40.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 triplanar(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.zy / s).rgb * w.x + texture(t, p.xz / s).rgb * w.y + texture(t, p.xy / s).rgb * w.z;
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec2 uv = wpos.xz / tile;
	float far_k = clamp(tile / 7.0, 1.0, 9.0);
	vec2 uvr = vec2(uv.x * 0.8 - uv.y * 0.6, uv.x * 0.6 + uv.y * 0.8) * 0.37 + vec2(0.31, 0.77);
	vec3 g = mix(texture(grass, uv).rgb, texture(grass, uvr).rgb, 0.5);
	vec3 g_macro = texture(grass, wpos.xz / (53.0 * far_k)).rgb;
	g *= (0.55 + 0.9 * g_macro.g) * vec3(0.82, 1.08, 0.68);
	vec3 f = texture(forest, wpos.xz / (5.0 * far_k)).rgb;
	float patch = texture(grass, wpos.xz / (91.0 * far_k)).g;
	float forest_w = smoothstep(0.38, 0.55, patch);
	vec3 base = mix(g, f * 1.15, forest_w * 0.8);
	vec3 r = triplanar(rock, wpos, n, rock_scale);
	float slope = 1.0 - clamp(n.y, 0.0, 1.0);
	float rock_w = smoothstep(0.16, 0.34, slope) + smoothstep(26.0, 40.0, wpos.y) * 0.7 + smoothstep(60.0, 120.0, wpos.y);
	vec3 col = mix(base, r, clamp(rock_w, 0.0, 1.0));
	float snow = smoothstep(snow_height, snow_height + 6.0, wpos.y + slope * -8.0);
	col = mix(col, vec3(0.9, 0.93, 0.97), snow);
	ALBEDO = col;
	ROUGHNESS = 0.97;
}
