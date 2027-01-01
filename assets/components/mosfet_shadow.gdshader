shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

// Distances in board units. Keep the impression underneath the mounting hole open.
float box_distance(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(2.2, 4.2) + vec2(0.0, 0.15);
	float body = box_distance(p, vec2(0.78, 0.71)) - 0.05;
	float tab = max(box_distance(p + vec2(0.0, 1.095), vec2(0.70, 0.43)) - 0.08,
			0.27 - length(p + vec2(0.0, 1.148)));
	float lead_x = p.x - clamp(round(p.x / 0.414), -1.0, 1.0) * 0.414;
	float leads = box_distance(vec2(lead_x, p.y - 1.31), vec2(0.069, 0.59));
	float dist = min(body, tab);
	ALBEDO = vec3(0.006);
	ALPHA = 0.48 * (1.0 - smoothstep(-0.02, 0.095, dist))
			+ 0.21 * (1.0 - smoothstep(-0.05, 0.21, min(body, leads)));
}
