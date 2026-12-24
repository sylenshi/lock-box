shader_type canvas_item;

// 屏幕暗角：中心通透，四角柔和压暗；alarm 为告警阶段的泛红程度
uniform float strength : hint_range(0.0, 1.0) = 0.45;
uniform float alarm : hint_range(0.0, 1.0) = 0.0;
uniform float inner : hint_range(0.0, 1.5) = 0.62;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.x *= 1.05;
	float d = length(p);
	float v = smoothstep(inner, 1.45, d);
	vec3 tint = mix(vec3(0.0), vec3(0.22, 0.0, 0.0), alarm);
	COLOR = vec4(tint, v * strength);
}
