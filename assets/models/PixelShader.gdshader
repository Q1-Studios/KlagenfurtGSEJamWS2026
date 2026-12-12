shader_type spatial;

uniform sampler2D Texture:source_color,filter_nearest;
uniform float pixel_count = 64.0;
uniform vec3 tint:source_color = vec3(1.0,0.0,0.0); 
uniform vec3 tint2:source_color = vec3(1.0,0.0,0.0); 
uniform vec3 replacement:source_color = vec3(1.0,0.0,0.0); 
void vertex() {
	// Called for every vertex the material is visible on.
}

void fragment() {
	vec2 pixelUV = (floor(UV*pixel_count)+0.5)/pixel_count;
	vec3 tex = textureLod(Texture,pixelUV,0.0).rgb;
	float brightness = dot(tex,vec3(0.299,0.587,0.114));
	float brightness2 = dot(tex,replacement);
	
	float mask = step(0.2, brightness);
	float mask2 = step(1.0, brightness2);
	vec3 colorTex = mix(tex,tex*tint,mask);
	vec3 colorTex2 = mix(colorTex,colorTex*tint2,mask2);
	
	
	ALBEDO = colorTex;
	// Called for every pixel the material is visible on.
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
