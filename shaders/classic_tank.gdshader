shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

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

varying float track_side;

void vertex() {
	track_side = step(0.0, VERTEX.x);
}

void fragment() {
	// A blended ALPHA output forced every hull and turret into Godot's
	// transparent sorting pass. Overlapping parts (especially Railgun) then
	// appeared to vanish depending on camera angle. Death uses an opaque
	// screen-door dissolve instead, so normal tank rendering always keeps a
	// stable depth buffer.
	float dither = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	if (dither < death_fade_amount) {
		discard;
	}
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
	// The dedicated Tanki wreck paint must remain visible. Multiplying it by the
	// old paint made the tank nearly black, so blend the cracked/rusted texture
	// directly while retaining a little of the original hull identity.
	vec3 wreck_surface = mix(intact_surface * 0.34, destroyed_pattern * 1.12, 0.78);
	// Firebird heat accumulates gradually and stays a subtle dark-red scorch,
	// rather than instantly replacing the whole paint with bright red.
	vec3 hot_surface = mix(intact_surface, vec3(0.15, 0.018, 0.012), burn_amount * 0.20);
	ALBEDO = mix(hot_surface, wreck_surface, destroyed_amount);
	EMISSION = vec3(0.16, 0.012, 0.004) * burn_amount * 0.035 * (1.0 - destroyed_amount);
	ROUGHNESS = roughness_value;
	METALLIC = metallic_value;
}
