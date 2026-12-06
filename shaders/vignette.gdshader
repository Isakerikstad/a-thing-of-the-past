// res://shaders/vignette.gdshader
// Warm afternoon light: darkens the screen edges a little.
shader_type canvas_item;

uniform vec4 edge_color : source_color = vec4(0.117647, 0.0784314, 0.0980392, 1.0);
uniform float strength = 0.45;
uniform float inner = 0.4;

void fragment() {
	vec2 centred = (UV - 0.5) * vec2(1.6, 1.0);
	float edge = smoothstep(inner, 0.95, length(centred));
	COLOR = vec4(edge_color.rgb, edge * strength);
}
