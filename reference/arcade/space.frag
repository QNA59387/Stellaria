#version 330
uniform float time;
uniform vec2 resolution;
uniform vec2 camera;
out vec4 fragColor;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
float fbm(vec2 p){float v=0.,a=.5;for(int i=0;i<5;i++){v+=a*noise(p);p=mat2(1.6,-1.2,1.2,1.6)*p;a*=.5;}return v;}
float segmentDistance(vec2 p,vec2 a,vec2 b){vec2 ab=b-a;return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.,1.));}
void main(){
 vec2 p=(gl_FragCoord.xy-.5*resolution)/resolution.y;
 vec2 q=p+camera*.006;
 float breathe=.5+.5*sin(time*.055);
 vec2 vapor=vec2(sin(time*.041),cos(time*.033))*.12;
 float warp=fbm(q*(2.08+.05*sin(time*.037))+vapor+vec2(5.2,3.7));
 float mist=fbm(q*(3.55+.08*cos(time*.043))+vec2(warp*(1.92+.16*breathe),warp*.8)+vapor*.45);
 float filaments=fbm(q*11.+warp*3.);
 float band=exp(-pow((q.y-q.x*.43+sin(q.x*3.)*.13)*1.75,2.));
 float cloud=smoothstep(.44,.81,mist)*(.34+.66*band)*(.78+.22*breathe);
 float dust=smoothstep(.40,.70,fbm(q*6.+vec2(12.,4.)));
 vec3 c=vec3(.002,.004,.012);
 c+=cloud*mix(vec3(.28,.045,.46),vec3(.035,.28,.66),smoothstep(.28,.68,warp))*2.5;
 float ridge=pow(1.-abs(filaments*2.-1.),12.);
 c+=ridge*cloud*vec3(.09,.20,.29)*.7;
 c+=pow(filaments,5.)*band*vec3(.12,.31,.46)*2.;
 c+=pow(fbm(q*4.+vec2(7.,11.)),4.)*vec3(.20,.045,.19)*.65;
 c*=1.-dust*.68;
 for(int i=0;i<3;i++){
  float layer=float(i),scale=170.-layer*53.;
  vec2 world=p+camera*(.008+layer*.012);
  vec2 cell=floor(world*scale),f=fract(world*scale)-.5;
  float h=hash(cell+layer*73.);
  vec2 offset=vec2(hash(cell+19.),hash(cell+37.))*.5-.25;
  float d=length(f-offset);
  float core=1.-smoothstep(.015,.095+layer*.025,d);
  float glow=exp(-d*13.)*.12;
  float twinkle=.85+.15*sin(time*(.6+h)+h*80.);
  c+=(core+glow)*step(.935+layer*.008,h)*twinkle*vec3(.54,.70,.92)*(.48+layer*.22);
 }
 for(int i=0;i<4;i++){
  float k=float(i);
  vec2 center=vec2(hash(vec2(k,20.))-.5,hash(vec2(k,48.))-.5)*vec2(1.5,.8);
  vec2 d=p+camera*.018-center;
  float halo=.000025/(dot(d,d)+.00012);
  float rays=exp(-abs(d.x)*650.-abs(d.y)*55.)+exp(-abs(d.y)*650.-abs(d.x)*55.);
  c+=(halo+rays*.40)*vec3(.50,.70,1.);
 }
 // Background meteor shower: every streak falls along the same top-right ->
 // bottom-left diagonal (a fixed y=x-style direction), like a real shower
 // where all meteors are roughly parallel. Only the start offset and timing
 // differ per lane, so they never converge on one shared endpoint.
 vec2 dir=normalize(vec2(-1.,-1.));
 vec2 perp=vec2(-dir.y,dir.x);
 float aspect=resolution.x/resolution.y;
 for(int i=0;i<4;i++){
  float lane=float(i);
  // Travel speed: ~20% slower than before, with a much wider random spread
  // so some streaks are noticeably quicker/slower than others. Minimum
  // period doubled so the fastest possible streak is 50% slower than before.
  float travelPeriod=2.0+hash(vec2(lane,117.))*17.0;
  // Spawn frequency is now separate from travel speed. The full cycle is
  // 12.5x the travel time (2.5x, then a further 5x per request), so each
  // lane sits idle (invisible) for a long stretch between streaks.
  float cycleLen=travelPeriod*12.5;
  float clock=time/cycleLen+hash(vec2(lane,91.));float cycle=floor(clock);
  float rawT=fract(clock);
  float progress=clamp(rawT*cycleLen/travelPeriod,0.,1.);
  // Spread lanes across the whole top-right edge, offset perpendicular to
  // the fall direction, so streaks are parallel but not stacked on one line.
  float spread=(hash(vec2(cycle,lane+63.))-.5)*2.6*max(1.,aspect);
  vec2 start=vec2(.75*aspect+.35,.62)+perp*spread;
  float travel=2.6+.5*aspect;
  vec2 head=start+dir*progress*travel;
  float tailLen=.16+hash(vec2(cycle,lane+5.))*.10;
  vec2 tail=head-dir*tailLen;
  // Soft fade at the very start/end of the run instead of a hard box cutoff,
  // so streaks never visibly pop out mid-screen.
  float fade=smoothstep(0.,.04,progress)*smoothstep(1.,.94,progress);
  vec2 ab=head-tail;
  float t=clamp(dot(p-tail,ab)/dot(ab,ab),0.,1.);
  float taper=pow(t,1.7)*fade;
  vec2 proj=tail+ab*t;
  float d=length(p-proj);
  float width=mix(.0006,.0020,taper);
  float streak=(1.-smoothstep(width*.5,width*1.8,d))*taper;
  float haze=exp(-d*160.)*.05*taper;
  float headGlow=exp(-length(p-head)*300.)*fade;
  c+=(streak*1.2+haze+headGlow*.85)*vec3(.88,.94,1.);
 }
 c*=max(.45,1.-.28*dot(p,p));fragColor=vec4(c,1.);
}
