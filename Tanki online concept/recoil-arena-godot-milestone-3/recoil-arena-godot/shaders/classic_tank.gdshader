shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D paint_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightmap_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D details_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 paint_tint : source_color = vec4(1.0);
uniform bool alternate_paint_blending = false;
uniform float baked_light_strength : hint_range(0.0, 4.0) = 2.25;
uniform float detail_strength : hint_range(0.0, 1.0) = 1.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.76;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.08;

void fragment() {
	vec3 paint = texture(paint_texture, UV).rgb * paint_tint.rgb;
	vec3 baked = texture(lightmap_texture, UV).rgb * baked_light_strength;
	vec4 details = texture(details_texture, UV);
	float detail_mask = clamp(details.a * detail_strength, 0.0, 1.0);
	vec3 painted_surface = paint * baked;
	vec3 classic_blend = mix(painted_surface, details.rgb, detail_mask);
	vec3 alternate_details = mix(vec3(1.0), details.rgb * 1.35, detail_mask);
	vec3 alternate_blend = painted_surface * alternate_details;

	ALBEDO = alternate_paint_blending ? alternate_blend : classic_blend;
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
}
