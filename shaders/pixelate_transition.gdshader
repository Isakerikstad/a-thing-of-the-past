shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float block_px : hint_range(1.0, 64.0) = 1.0;
uniform float darkness : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 uv = (floor(SCREEN_UV * screen_size / block_px) + 0.5) * block_px / screen_size;
	COLOR = vec4(texture(screen_tex, uv).rgb * (1.0 - darkness), 1.0);
}
