shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D paint_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightmap_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D details_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 paint_tint : source_color = vec4(1.0);
uniform bool alternate_paint_blending = false;
uniform float baked_light_strength : hint_range(0.0, 4.0) = 2.25;
uniform float detail_strength : hint_range(0.0, 1.0) = 1.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.76;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.08;
uniform bool animate_track = false;
uniform float left_track_offset = 0.0;
uniform float right_track_offset = 0.0;
uniform sampler2D destroyed_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float destroyed_amount : hint_range(0.0, 1.0) = 0.0;
uniform float burn_amount : hint_range(0.0, 1.0) = 0.0;
uniform float death_fade_amount : hint_range(0.0, 1.0) = 0.0;
uniform float spawn_ghost_amount : hint_range(0.0, 1.0) = 0.0;

varying float track_side;

void vertex() {
	track_side = step(0.0, VERTEX.x);
}

void fragment() {
	vec2 animated_uv = UV;
	if (animate_track) {
		animated_uv.x += mix(left_track_offset, right_track_offset, track_side);
	}
	vec3 paint = texture(paint_texture, animated_uv).rgb * paint_tint.rgb;
	vec3 baked = texture(lightmap_texture, animated_uv).rgb * baked_light_strength;
	vec4 details = texture(details_texture, animated_uv);
	float detail_mask = clamp(details.a * detail_strength, 0.0, 1.0);
	vec3 painted_surface = paint * baked;
	vec3 classic_blend = mix(painted_surface, details.rgb, detail_mask);
	vec3 alternate_details = mix(vec3(1.0), details.rgb * 1.35, detail_mask);
	vec3 intact_surface = alternate_paint_blending
		? painted_surface * alternate_details
		: classic_blend;
	vec3 destroyed_pattern = texture(destroyed_texture, animated_uv).rgb;
	vec3 wreck_surface = max(destroyed_pattern * vec3(0.92, 0.88, 0.82), vec3(0.12));
	vec3 hot_surface = mix(intact_surface, vec3(0.34, 0.018, 0.008), burn_amount * 0.46);
	vec3 final_surface = mix(hot_surface, wreck_surface, destroyed_amount);
	ALBEDO = final_surface;
	ALPHA = 1.0 - death_fade_amount;
	EMISSION = vec3(0.34, 0.018, 0.006) * burn_amount * 0.12 * (1.0 - destroyed_amount);
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
}
