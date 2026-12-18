// Offline export, using precisely the desktop model, rig and D3D effects.
#include "typing.hpp"
const int frames[]={6,8,8,4,5,8,6,6,6,8,8};
static Pose renderPose(int row,int col){
    Motion m;m.set(row==7?Role::Work:Role::Idle);m.nextBlink=30;
    const Act acts[]={Act::None,Act::RunRight,Act::RunLeft,Act::Wave,Act::Jump,Act::Fail,
                     Act::Call,Act::None,Act::Cheer,Act::None,Act::None};
    static const float phase[9][8]={
       {.01f,.51f,.95f,1.31f,1.81f,2.54f},
       {},{},
       {.31f,.61f,.85f,1.59f},
       {.16f,.341f,.484f,.819f,1.20f},
       {.13f,.31f,.51f,.72f,1.01f,1.63f,2.43f,2.99f},
       {.24f,.51f,.73f,.94f,1.21f,1.88f},
       {.68f,typing::taps[2].time,typing::taps[3].time,typing::taps[4].time,2.384f,3.168f},
       {.33f,.60f,.79f,.94f,1.34f,1.85f}
    };
    float t=row>8?.24f:(row==1||row==2)?.63f+col*6.2831853f/(8*10.75f):phase[row][col];
    if(row==7)m.work=1;
    m.play(acts[row]);
    if(row==1||row==2)m.seq.phase=.5f;
    for(int j=0,n=int(ceilf(t*120));j<n;++j)m.tick(t/n);
    Pose p=m.p;
    p.dust=p.dizzy=p.sparkle=0;
    p.scale=.302f;p.hop-=.124f;
    if(row==0){
        p.blink=col==2?1:col==3?.23f:0;
        p.turnHead+=.058f*sinf(t*2.09f);
    }
    if(row==6){p.prompt=.95f;p.nod-=.085f;}
    if(row==7){typing::apply(p);p.gazeY-=.04f;}
    if(row>=9){
        // 12 o'clock first, clockwise. Feet/hips stay fixed as the neck,
        // eyes and accessories follow the look vector.
        float theta=((row-9)*8+col)*6.28318531f/16;
        float dx=sinf(theta),dy=cosf(theta);
        p.turnHead=.54f*dx-.014f;p.nod=-.335f*dy-.054f;
        p.gazeX=.156f*dx;p.gazeY=.105f*dy;p.twist=.062f*dx;
        p.trail-=.04f*dx;p.tail+=.024f*dx;
    }
    return p;
}
int main(){
    if(FAILED(CoInitializeEx(nullptr,COINIT_APARTMENTTHREADED)))return 2;
    {
        Renderer g;
        for(int row=0;row<11;++row)for(int col=0;col<frames[row];++col){
            g.render(renderPose(row,col),832);
            wchar_t path[96]{};swprintf(path,96,L"pose-%02d-%02d.png",row,col);
            g.screen.diagnosticPNG(g.wic.Get(),path);
        }
        printf("D3D exported %u frames\n",g.frames);
    }
    CoUninitialize();return 0;
}
