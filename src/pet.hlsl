cbuffer Pose : register(b0) {
    float4 frame;   // clock, yaw, pitch, scale
    float4 action;  // work, blink, wave, hop
    float4 look;    // gaze x, gaze y, hair spring, drag tilt
    float4 gesture; // breathing, small sway, terminal move, arc phase
    float4 fall;    // damped mid-length, end, depth and cheek lock
    float4 beat,eventFx,panel,screenPose;
    float4 torso,legR,legL,locomotion,drive,jump,mood,extra,finger;
};
Texture2D faceTex:register(t0);
SamplerState bilinear:register(s0);
float2 turn(float2 p,float a) {
    float s,c;sincos(a,s,c);return float2(c*p.x-s*p.y,s*p.x+c*p.y);
}
float3 aim(float3 p,float3 from,float3 to){
    float3 a=normalize(from),b=normalize(to),v=cross(a,b);
    return p+cross(v,p)+cross(v,cross(v,p))/max(.04,1.+dot(a,b));
}
struct Varying {
    float4 pos : SV_POSITION;
    float3 normal : NORMAL;
    float4 color : COLOR;
    float2 uv : TEXCOORD0;
    float3 world : TEXCOORD1;
    nointerpolation uint kind : TEXCOORD2;
    float4 strand : TEXCOORD3;
};
Varying vsMain(float3 p:POSITION,float4 normal:NORMAL,float4 rgba:COLOR,float2 uv:TEXCOORD0,uint4 info:TEXCOORD1){
    uint k=info.x;
    float seed=info.z/255.;
    float4 strand=float4(seed,info.w/255.,p.y,p.x);
    float wt=info.y/255.;
    float3 n=normal.xyz;
    float t=frame.x,work=action.x,wave=action.z;
    float rise=gesture.x,lean=gesture.y;
    // Optional LED eyelids: tag head vertices with seed 251.
    if(k==2 && info.z==251){
        p.y=4.025+(p.y-4.025)*(1.-.91*action.y)+.23*look.y;
        p.x+=.22*look.x;
    }
    if(k>=7 && k<=10){
        bool right=(k==7 || k==9);
        bool active=(k>=9);
        float3 shoulder=float3(right?-.441:.441,3.071,0);
        float3 e0=float3(right?-.680:.732,2.549,.011);
        float3 h0=float3(right?-.830:.904,2.02,.154);
        float3 e1=right?float3(-.894,2.879,.324):float3(.585,2.662,.459);
        float3 h1=right?float3(-1.219,3.254,.856):float3(-.148,2.489,1.017);
        float3 elbow=active?e1:e0,hand=active?h1:h0;
        float3 bind0=elbow-shoulder,bind1=hand-elbow;
        // Work poses are timed in terminal coordinates, not driven by the
        // idle clock. Hands separate as the panel opens, then tap in turn.
        float up=beat.x,spread=beat.y,type=beat.z,sweep=beat.w;
        float ready=finger.y,pointUp=finger.z,flash=eventFx.y;
        float phase=drive.x,signSide=right?1.:-1.;
        float3 E=e1,H=h1;
        if(right){
            E=lerp(float3(-.947,2.79,.29),float3(-.816,2.698,.39),type);
            H=lerp(float3(-1.12,2.846,.942),float3(-.642+.158*sin(gesture.z*8),3.246-.363*eventFx.z,1.032),type);
            E=lerp(E,float3(-.661,2.708,.38),up);
            H=lerp(H,float3(-.508,3.014,.935),up);
            E=lerp(E,float3(-.89,2.96,.286),spread);
            H=lerp(H,float3(-1.25,3.31,.691),spread);
            E=lerp(E,float3(-.95,2.707,.133),ready);
            H=lerp(H,float3(-1.352,2.686,.916),ready);
            float arc=sin(3.14159*sweep);
            E=lerp(E,float3(-.95-.137*arc,2.749+.279*sweep,.24),finger.z+min(1.-finger.z,screenPose.w));
            H=lerp(H,float3(-1.239-.478*arc,2.705+.831*sweep,.881-.136*sweep),finger.z+min(1.-finger.z,screenPose.w));
            H.xy+=float2(.21,-.04)*flash;
        }else{
            E=lerp(float3(.68,2.603,.28),float3(.482,2.665,.399),type);
            H=lerp(float3(-.091,2.48,.995),float3(-.065+.161*sin(gesture.z*6.1),3.162-.351*eventFx.w,1.078),type);
            E=lerp(E,float3(.621,2.547,.226),up);
            H=lerp(H,float3(-.059,2.336,.864),up);
            E=lerp(E,float3(.956,2.88,.182),spread);
            H=lerp(H,float3(1.272,3.012,.649),spread);
            H=lerp(H,float3(-.288,2.781,.954),max(ready,screenPose.w));
            H=lerp(H,float3(.203,2.54,.87),pointUp);
        }
        float3 dstE=lerp(e0,E,work),dstH=lerp(h0,H,work);
        dstE.z+=.143*sin(work*3.14159);
        dstH.z+=.377*sin(work*3.14159);
        float jog=locomotion.y,hang=locomotion.w;
        float opposite=-signSide*phase;
        float3 jogE=float3(-.639*signSide,2.698-.14*opposite,.614*opposite-.022);
        float3 jogH=jogE+float3(.117*signSide*opposite,.018+.477*opposite,.289+.358*opposite);
        dstE=lerp(dstE,jogE,jog);dstH=lerp(dstH,jogH,jog);
        float flutter=signSide*drive.z;
        float3 floatE=float3(-.912*signSide,2.783+.122*flutter,.146);
        dstE=lerp(dstE,floatE,hang);
        dstH=lerp(dstH,floatE+float3(-.398*signSide,-.14+.322*flutter,.238),hang);
        float brace=saturate(jump.x+.83*jump.y);
        dstE=lerp(dstE,float3(-.795*signSide,2.799,.281),brace);
        dstH=lerp(dstH,float3(-1.039*signSide,2.563+jump.y,.673),brace);
        dstE=lerp(dstE,float3(-.746*signSide,2.611,.13),mood.y);
        dstH=lerp(dstH,float3(-.821*signSide,2.076,.391),mood.y);
        float joy=jump.w;
        float startle=mood.z*(1.-hang);
        dstE=lerp(dstE,float3(-.856*signSide,2.942,.29),startle);
        dstH=lerp(dstH,float3(-.968*signSide,3.35,.55),startle);
        if(right){
            float greet=max(wave,mood.x);
            dstE=lerp(dstE,float3(-.995,3.11,.205),greet);
            dstH=lerp(dstH,float3(-1.17+.278*sin(13.*t),3.734+.071*cos(13.*t),.413),greet);
            dstE=lerp(dstE,float3(-.973,3.28,.19),joy);
            dstH=lerp(dstH,float3(-1.136,3.91,.22),joy);
        }else{
            dstE=lerp(dstE,float3(.884,2.993,.183),joy);
            dstH=lerp(dstH,float3(1.298,3.118+jump.y,.36),joy);
        }
        // Round helmets: move the waving hand outside the visor.
        if(info.z==252 && right){
            float amount=max(joy,max(wave,mood.x));
            dstE=lerp(dstE,float3(-1.04,3.06,.11),amount);
            dstH=lerp(dstH,float3(-1.42+.19*sin(13.*t),3.59,.42),amount);
        }
        if(k==9){
            float grip=wt*smoothstep(.341,.549,dot(p-elbow,normalize(hand-elbow)));
            float a=grip*finger.x;
            p.xy=turn(p.xy-hand.xy,a)+hand.xy;n.xy=turn(n.xy,a);
        }
        float3 upper=normalize(dstE-shoulder)*lerp(length(e0-shoulder),length(e1-shoulder),work);
        float3 lower=normalize(dstH-dstE)*lerp(length(h0-e0),length(h1-e1),work);
        float3 p0=shoulder+aim(p-shoulder,bind0,upper);
        float3 p1=shoulder+upper+aim(p-elbow,bind1,lower);
        p=lerp(p0,p1,wt);
        n=normalize(lerp(aim(n,bind0,upper),aim(n,bind1,lower),wt));
    }
    if((k>=2 && k<=6)||(k>=14&&k<=16)){
        if(k==4){
            // Rotate from tip to base. The root stays attached at the ribbon.
            float3 base=float3(.218,5.039,-.389),mid=float3(1.211,4.415,-.719);
            float3 end=float3(1.396,3.851,-.744);
            float slow=sin(1.97*t-2.3*wt+seed*.91);
            float fine=sin(2.67*t+seed*3.6-wt*2.21);
            float tipTurn=smoothstep(.65,.96,wt)*(.76*fall.y+.1*slow+.044*fine);
            float bend=smoothstep(.30,.765,wt)*(.53*fall.x+.044*slow);
            float rootTurn=smoothstep(.026,.39,wt)*(.39*look.z+.012*fine);
            float depthBend=smoothstep(.18,.96,wt)*(.093*sin(t*1.87-2.86*wt+seed)+fall.z);
            p.xy=turn(p.xy-end.xy,tipTurn)+end.xy;n.xy=turn(n.xy,tipTurn);
            p.xy=turn(p.xy-mid.xy,bend)+mid.xy;n.xy=turn(n.xy,bend);
            p.yz=turn(p.yz-mid.yz,depthBend)+mid.yz;n.yz=turn(n.yz,depthBend);
            p.xy=turn(p.xy-base.xy,rootTurn)+base.xy;n.xy=turn(n.xy,rootTurn);
        }
        if(k==4){
            float fan=smoothstep(.02,.92,wt);
            float lift=fan*drive.y*(.292+.18*sin(frame.x*10.-wt*4.))+fan*(jump.x*.36+jump.y*.46);
            p.y+=lift-.32*drive.y*fan*(1.-fan);
            p.z-=fan*(1.621*drive.y+.165*jump.x);
            p.x-=fan*.813*drive.y;
        }
        if(k==14 || k==15){
            bool side=k==15;
            float a=wt*(side?1.:.28)*(.032*sin(2.11*t+seed*4.3-wt)+fall.w*.65);
            float2 pin=float2(side?.643*sign(p.x-.064):.064,4.445);
            p.xy=turn(p.xy-pin,a)+pin;n.xy=turn(n.xy,a);
            p.z+=wt*(side?.017:.004)*sin(1.9*t+seed*2.7);
        }
        if(k==5){
            float a=(p.y-5.12)*(.062*sin(3.6*t)+.23*look.z);
            p.xy=turn(p.xy-float2(.18,5.104),a)+float2(.18,5.104);n.xy=turn(n.xy,a);
        }
        float3 neck=float3(.038,3.367,.0);
        p-=neck;
        float roll=.041*sin(t*1.45)+.097*wave+look.w*.42;
        float yaw=look.x+.05*sin(t*.813)+torso.z;
        float pitch=.036*sin(t*1.84+.3)+torso.w-look.y;
        p.xy=turn(p.xy,roll);n.xy=turn(n.xy,roll);
        p.yz=turn(p.yz,pitch);n.yz=turn(n.yz,pitch);
        p.zx=turn(p.zx,yaw);n.zx=turn(n.zx,yaw);
        p+=neck;
    }
    if(k==17||k==18){
        bool right=k==17;
        float4 leg=right?legR:legL;
        float3 hip=float3(right?-.24:.24,1.932,0);
        float3 knee=right?float3(-.338,1.155,.077):float3(.54,1.198,-.012);
        float3 ankle=right?float3(-.422,.34,.05):float3(.767,.34,-.044);
        float2 toKnee=hip.yz+turn(knee.yz-hip.yz,-leg.x);
        float2 toAnkle=toKnee+turn(ankle.yz-knee.yz,-leg.y);
        float2 upper=hip.yz+turn(p.yz-hip.yz,-leg.x);
        float2 lower=toKnee+turn(p.yz-knee.yz,-leg.y);
        float2 foot=toAnkle+turn(p.yz-ankle.yz,-leg.z);
        float shoe=1.-smoothstep(.35,.774,p.y);
        float inward=(1.-smoothstep(.28,1.93,p.y))*(right?.133:-.44);
        p.x+=leg.w*inward;
        p.yz=lerp(lerp(upper,lower,wt),foot,shoe);
        n.yz=turn(n.yz,-lerp(lerp(leg.x,leg.y,wt),leg.z,shoe));
    }
    if(k<=10||(k>=14&&k<=18)){
        bool leg=k==17||k==18;
        float upper=leg?0.:(k<2?smoothstep(1.976,2.741,p.y):1.);
        if(k==1&&p.y<2.14&&abs(p.x)>.49){
            float w=1.-smoothstep(1.241,2.182,p.y);
            p.z-=w*(.71*drive.y+.103*locomotion.w+.441*mood.y);
            p.y+=w*(.24*drive.y+.65*mood.y);
            p.x+=sign(p.x)*w*(.143*drive.y+.083*jump.y);
        }
        p.y+=upper*rise;
        float tilt=(lean+.04*wave)*upper;
        p.xy=turn(p.xy-float2(0,2.20),tilt)+float2(0,2.20);
        n.xy=turn(n.xy,tilt);
        p.zx=turn(p.zx,torso.y*upper);n.zx=turn(n.zx,torso.y*upper);
        p.yz=turn(p.yz-float2(2.038,0.),torso.x*upper)+float2(2.038,0.);
        n.yz=turn(n.yz,torso.x*upper);
        p.y+=locomotion.x;
        p.z-=.353*locomotion.y;
        p.zx=turn(p.zx,locomotion.z*1.35);n.zx=turn(n.zx,locomotion.z*1.35);
    }else if(k==11||k==12){
        float f=smoothstep(.025,.95,work);
        float2 position=uv*2.-1.;
        float2 halfSize=panel.zw;
        float3 q=float3(position*halfSize,0.);
        if(k==12){
            float id=float(info.z);
            float side=info.z%2==0?-1.:1.;
            float radius=.045+.032*sin(id*3.4+1.);
            float drift=.32*finger.w+.13*eventFx.x;
            q.xy=position*radius+float2(side*(halfSize.x+.17+drift+.101*sin(t*4+id)),halfSize.y*(1.14*sin(id*1.81+t*1.33))+.165);
            q.z=.095+.26*sin(id*3.+t);
            q.y-=beat.x*.43*max(0.,side);
            if(side>0.)rgba.a*=1.-beat.x;
            rgba.a*=saturate(.51+.28*sin(t*6+id*1.67)+finger.w);
        }
        q.x*=.35+.65*f;q.y*=f;
        q.yz=turn(q.yz,screenPose.x);
        q.zx=turn(q.zx,screenPose.y);
        q.xy=turn(q.xy,screenPose.z);
        p=q+float3(panel.xy,1.327);
        rgba.a*=f;
    }else if(k==13){
        float lane=float(info.z)-1.;
        float a=uv.x*3.016+.062;
        float rad=.896+.103*lane;
        float w=(2.*uv.y-1.)*sin(uv.x*3.14159)*(.046-.014*lane);
        p=float3(-1.19-(rad+w)*sin(a),3.329-(.622+lane*.067+w)*cos(a),1.253+.12*cos(a)+.02*lane);
        float d=beat.w-uv.x;
        rgba.a*=screenPose.w*smoothstep(-.131,.035,d)*(1.-smoothstep(.63,1.1,d));
    }else if(k==19){
        float j=float(info.z);
        float side=info.z%2==0?-1.:1.;
        float2 q=uv*2.-1.;
        float amp=.146+.062*sin(j*8.1+t*7.);
        if(extra.y>.001){
            float h=1.04+.53*sin(j*13.6+t*1.78);
            p=float3(side*(1.119+.581*abs(sin(j*3.))),3.77+1.427*cos(j*8.1+t*.931),.45+.35*sin(j));
            p.xy+=turn(q,t*2+j)*amp*extra.y*h;
            rgba.a*=extra.y;
        }else if(extra.z>.001){
            p=float3(-1.39+q.x*.21,4.44+.07*sin(t*9.)+q.y*.349,.561);
            rgba.a*=(j==0?extra.z:0.);
        }else if(extra.w>.001){
            p=float3(.044+1.11*cos(t*4+j*2.094),3.893+.22*sin(t*4+j*2.094),.81*sin(t*4+j*2.094));
            p.xy+=turn(q,t*1.46)*.161;
            rgba.a*=(j<3?extra.w:0.);
        }else{
            float h=extra.x;
            p=float3(side*(.55+h*(.63+j*.077)),.128+.341*(4.*h*(1.-h))*(.35+.65*abs(sin(j))),.34*sin(j));
            p.xy+=q*float2(.14,.085)*(1.-h);
            rgba.a*=1.-h;
        }
    }
    p.y+=action.w;
    p.y-=2.849;
    p.xy=turn(p.xy,look.w);n.xy=turn(n.xy,look.w);
    p.zx=turn(p.zx,frame.y);n.zx=turn(n.zx,frame.y);
    p.yz=turn(p.yz,frame.z);n.yz=turn(n.yz,frame.z);
    Varying o;
    o.world=p;o.normal=n;o.color=rgba;o.uv=uv;o.kind=k;o.strand=strand;
    o.pos=float4(p.xy*frame.w,.50-p.z*.126,1);
    return o;
}
float3 face(float2 uv){
    float2 q=float2((uv.x-.5)*3.14159265,4.04-uv.y*2.);
    float a=abs(q.x);
    float on=smoothstep(.119,.20,a)*(1.-smoothstep(.77,.858,a))*smoothstep(2.415,2.491,q.y)*(1.-smoothstep(2.87,2.996,q.y));
    float3 rgb=faceTex.Sample(bilinear,uv-float2(look.x*.032,look.y*.026)*on).rgb;
    float blink=action.y;
    if(blink>.003 && a<.857 && a>.128 && q.y>2.40 && q.y<2.995){
        float center=2.575+.085*(a-.40)+.90*(a-.427)*(a-.427);
        float mask=smoothstep(.129,.204,a)*(1.-smoothstep(.78,.851,a))*smoothstep(2.410,2.470,q.y)*(1.-smoothstep(2.90,2.98,q.y));
        float3 skin=lerp(float3(1,.735,.607),float3(.985,.599,.496),smoothstep(2.49,2.89,q.y));
        float y=(q.y-center)/max(.037,1.-blink)+center;
        float eye=smoothstep(2.445,2.485,y)*(1.-smoothstep(2.86,2.99,y));
        float3 squeezed=faceTex.SampleLevel(bilinear,float2(uv.x,(4.04-y)*.5),0).rgb;
        float lash=(1.-smoothstep(.014,.038,abs(q.y-center)))*smoothstep(.154,.263,a)*(1.-smoothstep(.682,.806,a));
        float3 closed=lerp(lerp(skin,squeezed,eye*(1.-smoothstep(.77,.95,blink))),float3(.022,.012,.038),lash*smoothstep(.4,.84,blink));
        rgb=lerp(rgb,closed,mask*smoothstep(0,.30,blink));
    }
    float2 mouth=float2(q.x*1.03,q.y-2.274);
    float expression=saturate(mood.z+mood.w+.81*mood.y);
    if(a<.22 && abs(mouth.y)<.138 && expression>.01){
        float base=1.-smoothstep(.74,1.,length(mouth/float2(.193,.111)));
        float2 shape=mouth/float2(.059+.066*mood.w,.048+.038*mood.w);
        float oval=1.-smoothstep(.79,1.13,length(shape));
        float3 lip=lerp(float3(.223,.043,.069),float3(1.,.234,.252),1.-smoothstep(-.5,-.19,shape.y));
        rgb=lerp(rgb,lerp(float3(.98,.66,.55),lip,oval),expression*base);
    }
    return rgb;
}
float3 crownTone(float2 uv,float3 lit,float3 n){
    float2 r=uv-.5;
    float arc=length(r)*6.283185;
    float phi=atan2(r.y,abs(r.x)<.000001?.000001:r.x);
    float sweep=phi+.193*arc+.077*sin(3.*phi+.72*arc)+.04*sin(6.*phi-arc);
    float flow=14.*sweep;
    float seam=.5-.5*cos(flow);
    float crest=sin(flow+.56);
    float strength=smoothstep(.14,.54,arc);
    float grooves=pow(seam,12.)*.32+pow(.5+.5*cos(2.*flow+.85),8.)*.06;
    float shine=.123*crest+.049*sin(2.*flow+2.);
    lit*=1.+strength*(shine-grooves);
    float gloss=(1.-smoothstep(.012,.12,abs(arc-1.14-.041*crest)))*.126;
    lit=lerp(lit,float3(1.,.96,1.),gloss*(.58+.42*crest)*saturate(n.z));
    return lerp(lit,float3(.042,.026,.097),.62*(1.-smoothstep(.06,.26,n.z)));
}
// Highlights track the direction of each lock. Derivatives soften the thin
// accents at pet size and keep the glints stable during rotation.
float3 hairTone(Varying i,float3 lit,float3 n,float key){
    float u=i.uv.x,v=i.uv.y,phase=i.strand.x,power=i.strand.y;
    bool tail=i.kind==4;
    float across=abs(2*u-1.);
    float edge=pow(across,5.);
    float detail=1.-smoothstep(.043,.19,fwidth(u));
    float sheen=sin(6.283*(u*2.79+.028*sin(v*7.+phase*6.)+phase));
    lit*=1.-.28*edge;
    lit*=1.+.055*sheen*detail;
    float brush=abs(u-(.244+.34*phase+.044*sin(v*4.5+phase*8.)));
    float fibre=(1.-smoothstep(.0,.028+fwidth(u)*.3,brush))*smoothstep(.12,.43,v)*(1.-smoothstep(.60,.879,v));
    lit*=1.-.32*fibre*detail;
    // Broad pearl band over the fringe and two softer bands along the S.
    float h=i.strand.z;
    float bandY=(tail?4.39:4.317)+.041*n.x-.048*phase-.034*sheen;
    float d=abs(h-bandY);
    float width=fwidth(h)*.61;
    float spec=1.-smoothstep(.012,.064+width,d);
    float soft=1.-smoothstep(.022,.156,d);
    float silk=pow(saturate(1.-abs(n.y-.365)),3.)*(.67+.33*sheen);
    float faceOn=smoothstep(.16,.75,n.z);
    float streaks=(.27+.73*smoothstep(-.49,.48,sheen))*detail+(.4-.4*detail);
    float glow=.13*silk+.079*soft+.47*spec*streaks;
    if(tail){
        float k1=abs(v-.222-.041*n.x-.013*sheen);
        float k2=abs(v-.595-.057*n.x-.014*sheen);
        glow=.10*silk+.18*(1.-smoothstep(.003,.10,k1))+.16*streaks*(1.-smoothstep(.009,.071,k2));
        glow*=.32+.68*smoothstep(3.15,4.2,h);
        lit*=.83+.17*smoothstep(3.33,4.47,h);
        lit+=float3(.04,.028,.18)*(1.-smoothstep(2.98,3.63,h))*pow(saturate(1.-abs(2.*u-.82)),3.);
    }
    else lit*=1.-.28*smoothstep(4.33,4.529,h)*(1.-smoothstep(4.61,4.79,h));
    lit=lerp(lit,float3(1.,.96,1.),glow*faceOn*power);
    float rim=smoothstep(.30,.93,1.-n.z);
    lit=lerp(lit,float3(.93,.878,1.),rim*.25*saturate(key-.06));
    float outline=(1.-smoothstep(.063,.299,n.z))*.70;
    float groove=smoothstep(.82,.985,across)*.46;
    lit=lerp(lit,float3(.039,.024,.089),max(outline,groove));
    return lit;
}
float strokeLine(float2 p,float2 a,float2 b,float size,float aa){
    float2 ab=b-a;
    float2 q=p-a-ab*saturate(dot(p-a,ab)/max(.00001,dot(ab,ab)));
    return 1.-smoothstep(size-aa,size+aa,length(q));
}
float boxDist(float2 q,float2 r,float corner){
    float2 h=abs(q)-r+corner;
    return length(max(h,0.))+min(max(h.x,h.y),0.)-corner;
}
float4 screenFX(Varying i){
    float2 q=i.uv*2.-1.;
    float clock=frame.x;
    float aa=max(.008,fwidth(q.x)*.47);
    float opacity=i.color.a;
    float3 cyan=float3(.24,.966,1.);
    float3 lilac=float3(.871,.471,1.);
    if(i.kind==13){
        float3 col=lerp(float3(.16,.648,1.),float3(.76,1.,1.),.22+i.strand.x*82.);
        return float4(col,opacity);
    }
    if(i.kind==19){
        float4 paint=float4(.82,.82,1.,0.);
        if(extra.y>.001||extra.w>.001){
            float d=pow(abs(q.x),.65)+pow(abs(q.y),.65);
            paint=float4(lerp(lilac,cyan,step(.5,frac(i.strand.x*126.))),1.-smoothstep(.74,1.,d));
            paint.rgb+=.55*(1.-smoothstep(.35,.84,d));
        }else if(extra.z>.001){
            float d=min(boxDist(q-float2(0,.33),float2(.24,.53),.162),length((q+float2(0,.59))*float2(.6,1.))-.167);
            paint=float4(lerp(float3(.166,.083,.28),float3(1.,.849,.306),1.-smoothstep(-.085,.08,d)),1.-smoothstep(.12,.29,d));
        }else{
            paint=float4(.771,.869,1.,.73*(1.-smoothstep(.45,1.,length(q))));
        }
        paint.a*=opacity;
        return paint;
    }
    if(i.kind==12){
        float r=max(abs(q.x),abs(q.y));
        return float4(lerp(float3(.443,.268,1.),cyan,smoothstep(.43,.77,r)),opacity*(1.-smoothstep(.84,1.,r)));
    }
    float2 p=q*panel.zw;
    float outer=boxDist(p,panel.zw-.028,.059);
    float edge=1.-smoothstep(.006,.019+aa,abs(outer+.009));
    float rim=1.-smoothstep(.001,.009+.4*aa,abs(outer+.052));
    float glow=exp(-abs(outer)*17.);
    float scan=1.-smoothstep(.007,.058,abs(q.y+1.-2.*frac(.894*clock)));
    float3 bg=lerp(float3(.055,.311,.853),float3(.526,.187,.969),saturate(.49+.29*q.x-.28*q.y));
    float3 rgb=bg+float3(.017,.085,.196)*scan+cyan*.21*glow;
    float focus=saturate(eventFx.x+eventFx.y);
    float grid=0.,mark=0.;
    [unroll]for(int k=0;k<3;k++){
        float2 cell=q-float2((float(k)-1.)*.579,.07);
        float d=boxDist(cell,float2(.255,.633),.057);
        grid=max(grid,1.-smoothstep(.003,.023+aa,abs(d)));
        float row=floor((.663-cell.y)*5.37);
        float code=.111+.293*abs(sin(7.*row+3.9*k+floor(clock*9.)));
        float bar=strokeLine(cell,float2(-.184,.52-row*.186),float2(-.184+code,.52-row*.186),.023,aa);
        if(row>=0.&&row<6.){
            float3 hue=frac(.34*row+.72*k)<.32?lilac:cyan;
            rgb+=bar*hue*(1.-focus)*.724;
        }
    }
    float progress=strokeLine(q,float2(-.812,-.716),float2(-.813+1.61*frac(.6*clock),-.716),.031,aa);
    float2 v=p;
    float r=length(v);
    float target=1.-smoothstep(.011,.024+aa,min(abs(r-.224),abs(r-.304)));
    target=max(target,(1.-smoothstep(.012,.025+aa,min(abs(v.x),abs(v.y))))*smoothstep(.08,.23,r)*(1.-smoothstep(.32,.39,r)));
    target+=.65*(1.-smoothstep(.015,.145,r));
    float2 A=float2(-.244,.012),B=float2(-.069,-.159),C=float2(.259,.206);
    float check=max(strokeLine(v,A,B,.056,aa),strokeLine(v,B,C,.056,aa));
    check*=smoothstep(-.13,.06,eventFx.y-v.x-.54);
    float halo=1.-smoothstep(.023,.505,r);
    rgb+=(1.-focus)*(.66*grid*float3(.595,.667,1.)+.77*progress*cyan);
    float2 rightKey=float2(-.409+.149*sin(gesture.z*8.),.705);
    float2 leftKey=float2(.621+.123*sin(gesture.z*6.1),.718);
    float ripple=eventFx.z*exp(-5.*length(q-rightKey))+eventFx.w*exp(-5.*length(q-leftKey));
    rgb+=ripple*float3(.81,1.416,1.164);
    rgb+=eventFx.x*(target*float3(.959,.655,1.)+halo*lilac*.45);
    rgb+=eventFx.y*(check*float3(.347,1.51,1.35)+halo*cyan*.52);
    rgb+=edge*cyan+rim*float3(.456,.542,.898);
    float alpha=.697+.173*focus+.42*edge+.25*rim+.187*grid+.161*progress;
    return float4(saturate(rgb),opacity*saturate(alpha)*(1.-smoothstep(-.001,.018+aa,outer)));
}
float4 psMain(Varying i):SV_TARGET{
    if((i.kind>=11&&i.kind<=13)||i.kind==19)return screenFX(i);
    float3 n=normalize(i.normal);
    if(n.z<0)n=-n;
    float3 col=pow(max(.00001,i.color.rgb),2.2);
    if(i.kind==3)col=face(i.uv);
    float key=saturate(dot(n,float3(-.476,.669,.573)));
    float fill=saturate(dot(n,float3(.72,.24,.621)));
    float rim=pow(1.-saturate(n.z),2.9);
    float3 light=float3(.55,.52,.61)+float3(.587,.548,.50)*key+float3(.11,.127,.22)*fill;
    float3 lit=col*light;
    if(i.kind==4||(i.kind>=14&&i.kind<=16)){
        lit=col*(float3(.58,.55,.65)+float3(.42,.41,.385)*key+.13*fill);
        if(i.kind==16)lit=crownTone(i.uv,lit,n);
        else lit=hairTone(i,lit,n,key);
        return float4(pow(saturate(lit),1./2.2),1.);
    }
    if(i.kind==3)lit=col*(light*.55+.444);
    if(i.kind==6)lit=col*(1.07+.17*key)+.13*pow(saturate(n.y+.12),4.);
    if(i.kind<11||i.kind==17||i.kind==18){
        lit+=rim*float3(.052,.048,.11)*saturate(.26+n.y+.55*n.x);
        lit*=1.-.29*(1.-smoothstep(.01,.075,n.z));
        lit+=float3(.005,.004,.007)*key;
    }
    return float4(pow(saturate(lit),1./2.2),i.color.a);
}
