shader_type canvas_item;
// Snaps every pixel of a 3D cinematic to the game's 32-colour palette
// (game-design-bible part 1), with a little ordered dither so gradients
// look hand-pixelled. Put it on the TextureRect that shows the 3D render.

uniform float dither : hint_range(0.0, 0.3) = 0.09;
uniform float darkness : hint_range(0.0, 1.0) = 0.0;
uniform vec2 render_size = vec2(320.0, 180.0);

const int COUNT = 32;
const vec3 PALETTE[32] = vec3[32](
	vec3(0.118, 0.078, 0.098), vec3(0.227, 0.141, 0.188), vec3(0.353, 0.227, 0.180),
	vec3(0.549, 0.247, 0.169), vec3(0.725, 0.341, 0.227), vec3(0.851, 0.525, 0.337),
	vec3(0.431, 0.122, 0.141), vec3(0.639, 0.180, 0.169),
	vec3(0.604, 0.416, 0.141), vec3(0.812, 0.604, 0.231), vec3(0.922, 0.784, 0.451),
	vec3(0.722, 0.624, 0.494), vec3(0.863, 0.780, 0.627), vec3(0.957, 0.914, 0.816),
	vec3(0.208, 0.212, 0.243), vec3(0.341, 0.353, 0.388), vec3(0.525, 0.533, 0.573),
	vec3(0.231, 0.267, 0.157), vec3(0.420, 0.451, 0.220), vec3(0.639, 0.647, 0.341),
	vec3(0.122, 0.247, 0.337), vec3(0.235, 0.451, 0.569), vec3(0.561, 0.737, 0.769),
	vec3(0.478, 0.290, 0.196), vec3(0.659, 0.435, 0.282), vec3(0.851, 0.631, 0.451),
	vec3(0.137, 0.169, 0.212), vec3(0.290, 0.333, 0.376), vec3(0.435, 0.498, 0.549),
	vec3(0.682, 0.718, 0.741), vec3(0.949, 0.663, 0.231), vec3(0.310, 0.820, 0.773)
);

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[i]) / 16.0 - 0.5;
}

void fragment() {
	vec2 px = floor(UV * render_size);
	vec3 c = texture(TEXTURE, (px + 0.5) / render_size).rgb;
	c += bayer4(px) * dither;
	vec3 best = PALETTE[0];
	float best_d = 99.0;
	// The station greys and teal (26-31) are kept out of Rome.
	for (int i = 0; i < 26; i++) {
		vec3 d = (c - PALETTE[i]) * vec3(0.30, 0.59, 0.11) * 3.0;
		float dist = dot(d, d) + dot(c - PALETTE[i], c - PALETTE[i]) * 0.25;
		if (dist < best_d) {
			best_d = dist;
			best = PALETTE[i];
		}
	}
	COLOR = vec4(best * (1.0 - darkness), 1.0);
}
