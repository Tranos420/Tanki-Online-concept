shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.42);

void fragment() {
	vec2 centered_uv = UV * 2.0 - 1.0;
	float radius = dot(centered_uv, centered_uv);
	float fade = 1.0 - smoothstep(0.18, 1.0, radius);
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * fade;
}
