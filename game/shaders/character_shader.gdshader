shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 base_color : source_color;
uniform float walk_speed = 2.0;
uniform float bounce_height = 0.15;
uniform float bounce_frequency = 8.0;
uniform float squash_amount = 0.2;
uniform float time_offset = 0.0;

varying vec3 world_pos;
varying vec4 vertex_color;

void vertex() {
	// Procedural animasyon vertex shader'da da yapılabilir
	// ama MultiMesh instance transform ile CPU'da yapıyoruz
	// Bu shader sadece renk ve ışık hesaplar
	
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vertex_color = COLOR;
}

void fragment() {
	// Toy-like parlak görünüm - basit diffuse + hafif specular
	vec3 normal = normalize(NORMAL);
	vec3 light_dir = normalize(vec3(0.5, 1.0, 0.3));
	
	float diff = max(dot(normal, light_dir), 0.0);
	vec3 diffuse = base_color.rgb * diff * 1.2;
	
	// Hafif specular highlight (plastik/oyuncak hissi)
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 reflect_dir = reflect(-light_dir, normal);
	float spec = pow(max(dot(view_dir, reflect_dir), 0.0), 32.0);
	vec3 specular = vec3(0.3, 0.3, 0.3) * spec * base_color.a;
	
	// Ambient
	vec3 ambient = base_color.rgb * 0.3;
	
	ALBEDO = diffuse + ambient + specular;
	ALPHA = base_color.a;
	
	// Unshaded modunda METALLIC/ROUGHNESS kullanılmaz
}

void light() {
	// Custom light - unshaded modunda çağrılmaz
}