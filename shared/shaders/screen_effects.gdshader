// Scanlines and edge shading in one drawing (docs/design/visual-system.md#screen-effects,
// ADR-0013). It only blends: with blend_premul_alpha the result is
// COLOR.rgb + screen * (1 - COLOR.a), so it never reads the screen. It is static.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

// Defaults: the Full column for a display of 720 x 1280 px.
uniform float line_factor = 0.84;
uniform vec3 lift = vec3(0.0235294, 0.0313725, 0.0470588);
uniform float edge_factor = 0.3;
uniform float edge_u = 20.0;
uniform vec2 display_u = vec2(720.0, 1280.0);
uniform int period_px = 4;
uniform int dark_px = 1;

void fragment() {
	vec2 p = UV * display_u;
	vec2 q = min(p, display_u - p);
	float d = edge_u - length(max(vec2(edge_u) - q, vec2(0.0)));
	float e = mix(edge_factor, 1.0, smoothstep(0.0, edge_u, d));
	bool dark = int(FRAGCOORD.y) % period_px < dark_px;
	float factor = (dark ? line_factor : 1.0) * e;
	vec3 added = (dark ? vec3(0.0) : lift) * e;
	COLOR = vec4(added, 1.0 - factor);
}
