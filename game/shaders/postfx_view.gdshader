shader_type canvas_item;
render_mode unshaded;

// Post-elaborazione del mondo (sostituisce il vecchio postfx.gdshader), materiale del
// SubViewportContainer del mondo. Campiona TEXTURE (la texture del viewport) invece di
// hint_screen_texture: niente copia del backbuffer a ogni fotogramma, costosa su mobile.
// Stesso aspetto: quantizzazione per canale in spazio percettivo con dither Bayer 4×4 e
// vignettatura. Il dither è calcolato sui pixel della SORGENTE a bassa risoluzione
// (UV / TEXTURE_PIXEL_SIZE), così non dipende dalla scala di visualizzazione.
uniform float levels : hint_range(4.0, 32.0) = 16.0;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.6;
uniform float vignette : hint_range(0.0, 1.0) = 0.45;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	ivec2 p = ivec2(UV / TEXTURE_PIXEL_SIZE) & ivec2(3);
	float threshold = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0 - 0.5;
	vec3 g = sqrt(max(c, vec3(0.0)));
	g = floor(g * levels + 0.5 + threshold * dither_strength) / levels;
	c = g * g;
	vec2 d = UV - vec2(0.5, 0.45);
	float v = 1.0 - smoothstep(0.30, 0.85, length(d * vec2(1.0, 0.85))) * vignette;
	COLOR = vec4(c * v, 1.0);
}
