shader_type canvas_item;
render_mode unshaded;

// Static star chart. Work in pixels so the horizon stays circular on rotation.
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = UV * size;
	float span = max(size.x, size.y);
	float h = length(p - vec2(size.x * 1.05, size.y * 1.15)) / span - 0.81;
	float rim = abs(h);
	vec3 sky = mix(vec3(.023,.044,.080), vec3(.044,.088,.144), UV.x);
	sky += vec3(.06,.16,.24) * exp(-rim * 13.0);
	sky += vec3(.13,.24,.31) * exp(-rim * 230.0);
	sky += vec3(.044,.106,.13) * exp(-abs(h - .038) * 1400.0);
	vec2 cell = p / 39.0;
	float star = hash(floor(cell));
	float dist = length(fract(cell) - vec2(star, hash(floor(cell)+9.0)));
	float stars = (1.0 - smoothstep(.0, .043, dist)) * star * .64;
	vec2 grid = step(mod(p, 54.0), vec2(.92));
	sky += vec3(.38,.66,.89) * ((grid.x + grid.y) * .032 + stars * smoothstep(-.01, .01, h));
	COLOR = vec4(sky, 1.0);
}
