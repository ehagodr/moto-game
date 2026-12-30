shader_type spatial;
// Трава в клетку и дорога с разметкой, всё нарисовано на одной плоскости.

uniform float road_half_width = 6.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// 1 внутри полосы шириной width вокруг center, со сглаженным краем.
float stripe(float x, float center, float width, float blur) {
	return 1.0 - smoothstep(width * 0.5 - blur, width * 0.5 + blur, abs(x - center));
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 blur = fwidth(p);

	vec2 cell = floor(p / 2.0);
	float checker = mod(cell.x + cell.y, 2.0);
	// Вдали клетки мельче точки экрана: плавно убираем их, чтобы не рябило.
	checker = mix(checker, 0.5, smoothstep(0.3, 0.9, max(blur.x, blur.y) / 2.0));
	vec3 grass = mix(vec3(0.16, 0.36, 0.14), vec3(0.22, 0.45, 0.19), checker);

	// Прерывистая линия посередине: 4 метра краска, 6 метров пусто.
	float dash = mix(step(mod(p.y, 10.0), 4.0), 0.4, smoothstep(2.0, 6.0, blur.y));
	float paint = stripe(p.x, 0.0, 0.25, blur.x) * dash;
	paint = max(paint, stripe(abs(p.x), road_half_width - 0.4, 0.2, blur.x));
	vec3 road = mix(vec3(0.09, 0.09, 0.1), vec3(0.75), paint);

	ALBEDO = mix(grass, road, stripe(p.x, 0.0, road_half_width * 2.0, blur.x));
	ROUGHNESS = 1.0;
}
