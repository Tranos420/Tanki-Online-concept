shader_type spatial;
render_mode cull_back, diffuse_burley;

uniform vec4 floor_color : source_color = vec4(0.075, 0.095, 0.105, 1.0);
uniform vec4 grid_color : source_color = vec4(0.22, 0.48, 0.40, 1.0);
uniform float grid_cells : hint_range(2.0, 200.0) = 60.0;

void fragment() {
	vec2 cell = abs(fract(UV * grid_cells - 0.5) - 0.5) / max(fwidth(UV * grid_cells), vec2(0.0001));
	float grid_line = 1.0 - min(min(cell.x, cell.y), 1.0);
	ALBEDO = mix(floor_color.rgb, grid_color.rgb, grid_line * 0.45);
	ROUGHNESS = 0.94;
	METALLIC = 0.02;
}
