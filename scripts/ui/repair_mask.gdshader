shader_type canvas_item;
render_mode blend_premul_alpha;
// Atelier : les marques d'un geste de réparation (déchirure, plis, ternissure, joints de colle) ne se posent que là où
// l'objet est peint. Le nœud qui porte ce matériau est posé au coin du carré de l'objet, sans transformation : ses
// sommets sont donc dans le repère de l'objet, et `obj` (l'image agrandie, couleurs prémultipliées) se lit au même endroit.
uniform sampler2D obj : filter_linear, repeat_disable;
uniform vec2 uv0 = vec2(0.0);
uniform float ss = 2.0;
// 0 : la couleur du trait ; 1 : ternissure (la peinture de l'objet elle-même, éteinte et assombrie).
uniform float dull = 0.0;
uniform vec3 dull_tint = vec3(0.80, 0.84, 0.78);
varying vec2 ouv;

void vertex() {
	ouv = (VERTEX + uv0) * ss / vec2(textureSize(obj, 0));
}

void fragment() {
	vec4 o = texture(obj, ouv);
	vec4 t = texture(TEXTURE, UV) * COLOR;
	float a = t.a * o.a;
	vec3 base = o.a > 0.004 ? o.rgb / o.a : vec3(0.0);
	float g = dot(base, vec3(0.3, 0.59, 0.11));
	vec3 tarn = mix(base, vec3(g) * dull_tint, 0.9) * 0.74;
	vec3 col = mix(t.rgb, tarn, dull);
	COLOR = vec4(col * a, a);
}
