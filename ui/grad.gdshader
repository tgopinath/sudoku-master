shader_type canvas_item;
// Rounded card with a diagonal gradient and two soft light circles.
uniform vec4 a : source_color;
uniform vec4 b : source_color;
uniform vec2 size = vec2(100.0);
uniform float radius = 32.0;

void fragment() {
	vec2 p = UV * size;
	vec2 q = abs(p - size * 0.5) - size * 0.5 + radius;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	vec3 c = mix(a.rgb, b.rgb, clamp((UV.x * 0.6 + UV.y * 0.6) - 0.1, 0.0, 1.0));
	float r1 = size.y * 0.72;
	float r2 = size.y * 0.34;
	c += 0.075 * smoothstep(r1, r1 - 2.0, distance(p, vec2(size.x - size.y * 0.42, size.y * 0.5)));
	c += 0.05 * smoothstep(r2, r2 - 2.0, distance(p, vec2(size.x * 0.12, size.y * 1.05)));
	COLOR = vec4(c, clamp(0.5 - d / max(fwidth(d), 0.001), 0.0, 1.0));
}
