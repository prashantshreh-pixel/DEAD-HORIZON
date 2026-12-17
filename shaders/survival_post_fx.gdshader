shader_type canvas_item;

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.36;
uniform float damage_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float cold_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float infection_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float stealth_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float grain_amount : hint_range(0.0, 0.08) = 0.018;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = (uv - 0.5) * vec2(1.35, 1.0);
	float dist = length(centered);

	float vig_edge = smoothstep(0.38, 0.92, dist);
	float vig = vig_edge * (vignette_strength + stealth_intensity * 0.24);

	vec3 edge_tint = vec3(0.04, 0.05, 0.07);
	float edge_alpha = vig;

	// Low-HP crimson pulse
	if (damage_pulse > 0.01) {
		float blood = smoothstep(0.32, 0.88, dist) * damage_pulse * 0.62;
		edge_tint = mix(edge_tint, vec3(0.68, 0.09, 0.09), clamp(blood * 2.0, 0.0, 1.0));
		edge_alpha = max(edge_alpha, blood);
	}

	// Freezing frost rim
	if (cold_intensity > 0.01) {
		float frost = smoothstep(0.42, 0.92, dist) * cold_intensity * 0.55;
		edge_tint = mix(edge_tint, vec3(0.48, 0.78, 0.94), clamp(frost * 1.8, 0.0, 1.0));
		edge_alpha = max(edge_alpha, frost);
	}

	// Bio-infection edge sickly green
	if (infection_intensity > 0.01) {
		float bio = smoothstep(0.40, 0.90, dist) * infection_intensity * 0.45;
		edge_tint = mix(edge_tint, vec3(0.30, 0.58, 0.26), clamp(bio * 1.6, 0.0, 1.0));
		edge_alpha = max(edge_alpha, bio);
	}

	// Subtle organic film grain
	float n = (hash12(FRAGCOORD.xy + vec2(fract(TIME * 3.7) * 97.0, fract(TIME * 2.3) * 53.0)) - 0.5) * grain_amount;
	edge_tint += vec3(n);

	COLOR = vec4(clamp(edge_tint, 0.0, 1.0), clamp(edge_alpha, 0.0, 0.82));
}
