shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec3 base_color : source_color = vec3(0.08, 0.12, 0.04);
uniform vec3 tip_color : source_color = vec3(0.33, 0.40, 0.12);
uniform float wind = 0.22;

varying float h;
varying vec3 tint;

void vertex() {
	h = UV.y;
	tint = COLOR.rgb;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(TIME * 1.5 + wp.x * 0.45 + wp.z * 0.3) * 0.6 + sin(TIME * 2.9 + wp.x * 0.9 + wp.z * 0.7) * 0.25;
	VERTEX.x += w * h * h * wind;
	VERTEX.z += w * h * h * wind * 0.4;
}

void fragment() {
	ALBEDO = mix(base_color, tip_color, h) * tint;
	ROUGHNESS = 0.95;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	BACKLIGHT = ALBEDO * 0.35;
}
