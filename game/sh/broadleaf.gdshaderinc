// The same hue value is stored on the near meshes and on each distant crown.
vec3 deciduous_color(vec3 summer,float species,float kind,float variety,float patch) {
	float light=dot(summer,vec3(.256,.668,.076));
	// Street panoramas of May to August show warm yellow-green crowns.
	// Lilac keeps its cool green, its atlas is already the palest one.
	summer*=mix(vec3(.9,1.06,.84),mix(vec3(1.13,1.05,.76),vec3(1.24,1.09,.64),variety),step(.4,abs(species-7.)));
	float bloom=season_mix.x;
	float fade=season_mix.z;
	float birch=1.-step(.4,abs(species));
	float flame=1.-step(.4,abs(species-4.));
	float berry=1.-step(.4,abs(species-5.));
	// Exposed twigs change first. Birch turns gold, maple and rowan
	// warm towards copper. The willow and alder by the water stay
	// markedly greener than the linden avenue.
	float bank=smoothstep(7.5,8.,species)*(1.-step(10.5,species));
	float turn=clamp(kind*.742+variety*.196+.213*patch-.091,.0,1.);
	vec3 gold=mix(vec3(1.383,1.014,.092),vec3(2.094,1.21,.167),variety);
	vec3 rust=mix(vec3(1.412,.482,.078),vec3(2.222,.841,.134),patch);
	vec3 copper=mix(vec3(1.133,.171,.042),vec3(2.08,.301,.051),variety);
	vec3 fall=mix(gold,rust,smoothstep(.372,.79,turn)*(.789-.673*birch));
	fall=mix(fall,copper,max(berry*.694,flame)*smoothstep(.42,.91,turn));
	fall=mix(fall,vec3(1.21,.962,.142),birch*(1.-variety)*.364);
	float amber=fade*mix(.132,1.,smoothstep(.102,.392,turn+birch*.184));
	amber*=mix(1.,.51+.271*variety,bank);
	fall=mix(fall,vec3(1.361,1.061,.144),bank*.61);
	vec3 spring=summer*vec3(1.228,1.247,1.074)+vec3(.029,.034,.003);
	return mix(mix(summer,spring,bloom),fall*light*1.172,amber);
}
