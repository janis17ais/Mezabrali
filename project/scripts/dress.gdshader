shader_type spatial;
// Drēbes, kas „uzkrāsotas” uz sievietes ķermeņa tīkla (scripts/woman.gd, dress()): virsotņu krāsā ierakstīts, kuram apģērba
// gabalam virsotne pieder (R — blūze ar garām piedurknēm, G — zeķes, B — apavi); pārējais paliek āda ar modeļa tekstūru.
// Blūzi un zeķes nedaudz „uzpūš” pa normāli, lai audums neizskatītos kā otrā āda.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec3 blouse : source_color = vec3(0.85,0.82,0.75);
uniform vec3 stocking : source_color = vec3(0.36,0.33,0.29);
uniform vec3 shoe : source_color = vec3(0.23,0.19,0.16);
uniform float tuck = 3.5; // cik reižu „grow” gurnus ievelk zem svārkiem (vīrietim 0)
uniform float sink = 0.0; // zem atsevišķas drēbju čaulas (woman.gd, clothe()) apģērbtā āda ievilkta par tik
uniform float grow = 1.0; // audu biezums tīkla vienībās (1 cm)
void vertex() {
	VERTEX += NORMAL*grow*(COLOR.r+0.4*COLOR.g+0.6*COLOR.b-tuck*(1.0-COLOR.a)); // gurni (1-A) ievilkti zem svārkiem
	VERTEX -= NORMAL*sink*min(COLOR.r+COLOR.g,1.0);
}
void fragment() {
	vec3 colour = texture(skin,UV).rgb;
	colour = mix(colour,blouse,smoothstep(0.42,0.5,COLOR.r));
	colour = mix(colour,stocking,smoothstep(0.42,0.5,COLOR.g));
	colour = mix(colour,shoe,smoothstep(0.42,0.5,COLOR.b));
	ALBEDO = colour;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
