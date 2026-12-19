shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec4 deep : source_color = vec4(0.03, 0.10, 0.12, 1.0);
uniform vec4 shallow : source_color = vec4(0.10, 0.26, 0.26, 1.0);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 t = TIME * vec2(0.012, 0.008);
	vec3 n1 = texture(nrm, wp.xz / 19.0 + t).rgb;
	vec3 n2 = texture(nrm, wp.xz / 7.0 - t * 1.7).rgb;
	NORMAL_MAP = mix(n1, n2, 0.5);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep.rgb, shallow.rgb, 0.25);
	ROUGHNESS = 0.04;
	METALLIC = 0.0;
	SPECULAR = 0.7;
	ALPHA = mix(0.82, 0.98, fres);
}
