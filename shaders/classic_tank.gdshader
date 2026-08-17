shader_type spatial;
render_mode depth_prepass_alpha, cull_disabled, diffuse_burley, specular_schlick_ggx;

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
	// Live tanks remain fully opaque. Only explicit WRECK and GHOST state uniforms
	// lower alpha, and the depth pre-pass keeps the complete hull/turret stable
	// while it fades instead of letting individual surfaces pop out of order.
	vec2 animated_uv = UV;
	if (animate_track) {
		// The original Tanki track atlas is laid out horizontally. Scrolling V
		// alternated between an empty strip and the tread; scrolling U follows
		// the actual belt path on Wasp, Viking and Mammoth.
		animated_uv.x += mix(left_track_offset, right_track_offset, track_side);
	}
	vec3 paint = texture(paint_texture, animated_uv).rgb * paint_tint.rgb;
	vec3 baked = texture(lightmap_texture, animated_uv).rgb * baked_light_strength;
	vec4 details = texture(details_texture, animated_uv);
	float detail_mask = clamp(details.a * detail_strength, 0.0, 1.0);
	vec3 painted_surface = paint * baked;
	vec3 classic_blend = mix(painted_surface, details.rgb, detail_mask);
	vec3 alternate_details = mix(vec3(1.0), details.rgb * 1.35, detail_mask);
	vec3 alternate_blend = painted_surface * alternate_details;

	vec3 intact_surface = alternate_paint_blending ? alternate_blend : classic_blend;
	vec3 destroyed_pattern = texture(destroyed_texture, animated_uv).rgb;
	// The destroyed atlas owns the wreck paint. A small floor prevents crushed
	// blacks, while the strong neutral/rust blend makes death unmistakable and
	// avoids leaving the original green paint on the wreck.
	vec3 wreck_detail = max(destroyed_pattern * vec3(0.92, 0.88, 0.82), vec3(0.12));
	// Death paint fully replaces the live paint. Keeping even a small part of the
	// original green layer made bright hulls still read as alive in M18.
	vec3 wreck_surface = wreck_detail;
	// Firebird heat is deliberately obvious without replacing the source paint.
	vec3 hot_surface = mix(intact_surface, vec3(0.34, 0.018, 0.008), burn_amount * 0.46);
	vec3 final_surface = mix(hot_surface, wreck_surface, destroyed_amount);
	final_surface = mix(final_surface, vec3(0.30, 0.72, 0.88), spawn_ghost_amount * 0.22);
	// Opacity must be written by the custom shader. GeometryInstance3D.transparency
	// alone does not reliably affect a custom opaque shader in the Compatibility
	// renderer, which was the reason M18 vanished instantly at deactivation.
	ALBEDO = final_surface;
	ALPHA = 1.0 - max(death_fade_amount, spawn_ghost_amount);
	EMISSION = (
		vec3(0.34, 0.018, 0.006) * burn_amount * 0.12 * (1.0 - destroyed_amount)
		+ vec3(0.04, 0.34, 0.48) * spawn_ghost_amount * 0.18
	);
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
}
