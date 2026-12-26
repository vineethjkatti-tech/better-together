shader_type canvas_item;

// completely clear (game visible), 1.0 = full radio static and CRT line
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float line_density = 90.0;

float random(vec2 uv) {
	return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
	// Horizontal scanline banding + animated TV static noise
	vec2 grid = vec2(floor(UV.x * 160.0), floor(UV.y * line_density));
	float noise = random(grid + vec2(floor(TIME * 24.0), floor(TIME * 17.0)));
	
	// warm and vintage static hues matching my radio palette
	vec3 dark_col = vec3(0.118, 0.082, 0.071); // #1e1512
	vec3 light_col = vec3(1.0, 0.945, 0.812); // #fff1cf
	vec3 static_rgb = mix(dark_col, light_col, step(0.55, noise));
	
	// a bright horizontal crt sweep line near the center as intensity is on peak
	float band = smoothstep(0.08, 0.0, abs(UV.y - 0.5)) * intensity;
	static_rgb = mix(static_rgb, vec3(0.475, 0.804, 0.733), band * 0.6); // #79CDBB glow
	COLOR = vec4(static_rgb, intensity);
}
