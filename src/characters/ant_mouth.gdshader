shader_type spatial;
// The mouth line and its interior; kept dark and soft so it reads as a sculpted crease.
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
}
