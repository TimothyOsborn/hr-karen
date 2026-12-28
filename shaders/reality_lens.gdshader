shader_type canvas_item;
// Full-screen post effect for the Reality Lens: desaturate, darken, sepia, vignette, grain and a
// touch of chromatic aberration, plus contrast and a cold tint so it reads grim, not muddy.
// `amount` animates the toggle; `decline` deepens the grime.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float decline : hint_range(0.0, 1.0) = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float ab = 0.0012 * amount;
	vec3 c;
	c.r = texture(screen_tex, uv + vec2(ab, 0.0)).r;
	c.g = texture(screen_tex, uv).g;
	c.b = texture(screen_tex, uv - vec2(ab, 0.0)).b;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	float sat = mix(1.0, 0.55 - 0.35 * decline, amount);
	c = mix(vec3(grey), c, sat);
	c *= mix(1.0, 0.9 - 0.2 * decline, amount);
	c = mix(c, c * vec3(1.05, 0.95, 0.8), amount * 0.6);
	c = (c - 0.5) * mix(1.0, 1.3, amount) + 0.5;
	c = mix(c, c * vec3(0.85, 0.95, 1.1), amount * 0.5);
	float d = distance(UV, vec2(0.5));
	c *= 1.0 - amount * smoothstep(0.3, 0.85, d) * 0.9;
	c += (rand(uv * 731.0 + fract(TIME * 7.0)) - 0.5) * 0.1 * amount;
	COLOR = vec4(c, 1.0);
}
