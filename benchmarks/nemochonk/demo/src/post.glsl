#version 460 core
out vec4 FragColor;
uniform sampler2D uTex;
uniform vec2 uRes;
uniform float uTime;
void main(){
  vec2 uv=gl_FragCoord.xy/uRes,px=1./uRes;
  float t=mod(uTime,82.);
  vec3 c=texture(uTex,uv).rgb,b=vec3(0);
  for(int i=0;i<8;i++){
    float a=float(i)*6.28318530718/8.;
    vec2 o=vec2(cos(a),sin(a))*px*(3.+3.*sin(float(i)*2.));
    b+=texture(uTex,uv+o).rgb;
  }
  b*=.125;
  float glow=(t>=11.&&t<75.)?.20:.0;
  c+=b*glow;
  float motion=0.;
  if(t>=22.&&t<55.)motion=.0008;
  else if(t>=55.&&t<75.)motion=.00025;
  if(motion>0.){
    vec3 a=texture(uTex,uv+vec2(motion,0.)).rgb;
    vec3 d=texture(uTex,uv-vec2(motion,0.)).rgb;
    c=mix(c,(a+d)*.5,.18);
  }
  c=max(c,0.);
  c=c/(1.+max(c-1.,0.));
  c=min(c,vec3(1.));
  FragColor=vec4(c,1.);
}
