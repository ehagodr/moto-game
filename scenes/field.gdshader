shader_type spatial;
// Поле в клетку: по клеткам видно, что объект движется.

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = floor(world_position.xz / 2.0);
	float checker = mod(cell.x + cell.y, 2.0);
	// Вдали клетки мельче точки экрана: плавно убираем их, чтобы не рябило.
	vec2 blur = fwidth(world_position.xz / 2.0);
	checker = mix(checker, 0.5, smoothstep(0.3, 0.9, max(blur.x, blur.y)));
	ALBEDO = mix(vec3(0.16, 0.36, 0.14), vec3(0.22, 0.45, 0.19), checker);
	ROUGHNESS = 1.0;
}
