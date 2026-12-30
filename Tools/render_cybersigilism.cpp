// Offline artwork generator. Run from the repository root with
// clang++ -std=c++17 -O3 -ffast-math Tools/render_cybersigilism.cpp -framework CoreGraphics -framework ImageIO -framework CoreFoundation -o /tmp/fontbat-art
// /tmp/fontbat-art Resources/Artwork
#include <CoreGraphics/CoreGraphics.h>
#include <ImageIO/ImageIO.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <random>
#include <string>
#include <vector>

using namespace std;
constexpr float pi = 3.14159265f;
struct Vec2 {
    float x,y;
    Vec2 operator+(Vec2 p) const { return {x+p.x,y+p.y}; }
    Vec2 operator-(Vec2 p) const { return {x-p.x,y-p.y}; }
    Vec2 operator*(float s) const { return {x*s,y*s}; }
    float length() const { return sqrtf(x*x+y*y); }
};
Vec2 polar(float a, float r) { return {cosf(a)*r,sinf(a)*r}; }
float clamp01(float x) { return clamp(x,0.f,1.f); }
float sq(float x) { return x*x; }

struct Color {
    float r,g,b;
    Color operator*(float k) const { return {r*k,g*k,b*k}; }
    Color operator+(Color c) const { return {r+c.r,g+c.g,b+c.b}; }
};
struct Material {
    const char *prefix;
    Color base, glow, metal, rim;
};
const Material metals[] = {
    {"lc",{6,7,9},{20,22,26},{211,218,225},{160,181,208}},
    {"ob",{4,4,6},{15,15,22},{92,96,111},{167,175,194}},
    {"gh",{181,188,201},{62,60,54},{247,249,255},{119,149,184}},
    {"bc",{16,2,6},{62,5,15},{211,24,49},{241,78,86}},
    {"ir",{9,7,23},{27,19,56},{160,104,247},{62,239,242}},
    {"bm",{13,15,18},{35,41,51},{159,168,185},{197,216,231}},
    {"ab",{6,3,15},{32,14,62},{106,72,203},{181,120,248}},
    {"cm",{11,9,8},{43,24,17},{166,105,75},{219,178,130}}
};
struct Surface {
    int width,height,material;
    bool icon;
    vector<float> depth;
    mt19937 random;
    float scale, angle=0, stretch=1;
    Vec2 offset{0,0};

    Surface(int m, bool isIcon, int seed): width(isIcon?512:1080),height(isIcon?512:1920),
        material(m),icon(isIcon),depth(width*height),random(seed),scale(width/1000.f) {}
    float rnd() { return generate_canonical<float,24>(random); }
    Vec2 project(Vec2 p) {
        p.y *= stretch;
        return Vec2{width/2.f,height/2.f} + (offset + Vec2{
            p.x*cosf(angle)-p.y*sinf(angle),p.x*sinf(angle)+p.y*cosf(angle)})*scale;
    }
    // Sweep a varying-radius sphere across the curve. The upper envelope
    // forms a continuous relief, including at overlapping branches.
    void segment(Vec2 a, Vec2 b, float ra, float rb) {
        Vec2 d=b-a;
        float r=max(ra,rb)+1;
        int left=max(0,int(min(a.x,b.x)-r)), right=min(width-1,int(max(a.x,b.x)+r));
        int top=max(0,int(min(a.y,b.y)-r)), bottom=min(height-1,int(max(a.y,b.y)+r));
        float inv=1/max(.0001f,d.x*d.x+d.y*d.y);
        for(int y=top;y<=bottom;++y) for(int x=left;x<=right;++x) {
            float t=clamp01(((x-a.x)*d.x+(y-a.y)*d.y)*inv);
            float h=sq(ra+t*(rb-ra))-sq(x-a.x-d.x*t)-sq(y-a.y-d.y*t);
            float &z=depth[y*width+x];
            if (h>z) z=h;
        }
    }
    void curve(Vec2 a, Vec2 b, Vec2 c, Vec2 d, float r, float end, float swell=0) {
        a=project(a); b=project(b); c=project(c); d=project(d);
        int steps=max(4,int(((b-a).length()+(c-b).length()+(d-c).length())/5));
        Vec2 last=a;
        float prev=r*scale;
        for(int i=1;i<=steps;++i) {
            float t=float(i)/steps, u=1-t;
            Vec2 p=a*(u*u*u)+b*(3*t*u*u)+c*(3*t*t*u)+d*(t*t*t);
            float radius=scale*(r*u+end*t+swell*4*t*u);
            segment(last,p,prev,radius);
            last=p; prev=radius;
        }
    }
    void line(Vec2 a, Vec2 b, float r) { curve(a,a,b,b,r,r); }
    void bead(Vec2 p, float r) { p=project(p); segment(p,p,r*scale,r*scale); }
    void arc(Vec2 p, float x, float y, float start, float span, float r, float end) {
        int n=max(6,int(abs(span)*max(x,y)*scale/5));
        Vec2 last{};
        for(int i=0;i<=n;i++) {
            float t=float(i)/n, a=start+span*t;
            Vec2 next=project(p+Vec2{x*cosf(a),y*sinf(a)});
            if(i) segment(last,next,(r+(end-r)*(t-1.f/n))*scale,(r+(end-r)*t)*scale);
            last=next;
        }
    }
    void ring(Vec2 p, float r, float w) { arc(p,r,r,0,2*pi,w,w); }
    void barb(Vec2 a, Vec2 b, float r, float bend) {
        Vec2 d=b-a, n={-d.y*bend,d.x*bend};
        curve(a,a+d*.31f+n,b-d*.24f+n*.3f,b,r,.25f,r*.38f);
    }
    void blade(Vec2 p, float a, float l, float w, float bend) {
        Vec2 tip=p+polar(a,l);
        barb(p,tip,w,bend);
        barb(p+polar(a+.6f,l*.18f),tip,w*.42f,-bend*.55f);
        barb(p+polar(a,l*.44f),p+polar(a+.42f,l*.82f),w*.47f,bend*.8f);
    }

    void wallpaper(int design) {
        const int m=material;
        angle=(rnd()-.5f)*.26f;
        stretch=.93f+.23f*rnd();
        offset.y=45+rnd()*110;
        float w=13+9*rnd();
        int count=5+(m+design)%4;
        // The collections use different structural details in addition to
        // material changes: shards, filaments, ribs, satellites and fractures.
        if(m==1) w*=.75f;
        if(m==2) w*=.63f;
        if(m==5) w*=1.22f;
        if(m==7) angle+=.18f;
        if(design==5) {
            // A vortex of independently tapered ribbons.
            angle+=m*.43f;
            int arms=3+m%4;
            for(int i=0;i<arms;i++) {
                float a=i*2*pi/arms;
                Vec2 p=polar(a,48);
                for(int j=1;j<=7;j++) {
                    float t=j/7.f;
                    float f=a+t*(3.1f+.14f*m);
                    Vec2 q=polar(f,48+370*t);
                    Vec2 tangent=polar(f+pi/2,44+112*t);
                    curve(p,p+polar(f+pi/2-.5f,48+104*t),q-tangent,q,
                          w*(1.6f-t),w*(1.45f-t),w*.6f);
                    if(j>2) barb(q,q+polar(f+.56f,83+111*rnd()),w*.54f,.54f);
                    p=q;
                }
            }
            bead({},w);
        } else if(design==1 || design==3 || design==6 || design==10) {
            int rays=design==3?4:design==6?2:count+2;
            if(design==10) rays=3+m%4;
            float radius=design==1?128:design==6?97:175;
            float turn=design==10?1.25f:design==3?.31f:.7f;
            for(int i=0;i<rays;i++) {
                float a=2*pi*i/rays-pi/2;
                float length=design==6?335:design==3?(i%2?310:570):220+95*rnd();
                Vec2 base=polar(a,radius);
                if(design==6) {
                    for(int j=0;j<count;j++) {
                        float t=float(j)/count;
                        float side=i?1:-1;
                        Vec2 root={side*(46+86*t),-140+372*t};
                        Vec2 tip={side*(390-90*t*t),-560+900*t};
                        curve(root,root+Vec2{side*220,35},tip+Vec2{-side*56,143},tip,
                              w*.7f,.2f,w*.46f);
                        barb(root,tip+Vec2{-side*34,78},w*.48f,-side*.22f);
                    }
                    barb({i?65.f:-65.f,150},{i?270.f:-270.f,510},w,.38f*(i?1:-1));
                    continue;
                }
                blade(base,a+turn*.43f,length,w,turn*.6f);
                barb(base,polar(a-1.12f,340),w*.63f,-.49f);
                if(design==10) {
                    arc({},radius+72,radius+72,a,1.8f,w*.6f,.3f);
                    arc({},radius+123,radius+123,a-.3f,1.2f,w*.44f,.3f);
                }
                bead(polar(a, radius+length+32),4+rnd()*7);
            }
            if(design==3) {
                barb({0,-510},{0,590},w,.08f);
                for(int i=0;i<7;i++) {
                    float y=i*131-383;
                    for(float side:{-1.f,1.f}) barb({0,y},{side*(70+94*rnd()),y-155},w*.56f,-side*.44f);
                }
            }
            if(design!=6) {
                ring({},radius,w*.73f);
                for(int i=0;i<count;i++) {
                    float a=i*2*pi/count;
                    barb(polar(a,radius),polar(a+2, radius),w*.61f,-.53f);
                }
                ring({},radius*.39f,w*.27f);
                bead({},w*.64f);
            }
        } else if(design==2 || design==8) {
            float freq=design==2?3.8f:5.7f;
            float amp=design==2?220:125;
            angle+=design==2?-.42f:.17f;
            for(int j=0;j<count;j++) {
                float shift=(j-count*.5f)*38;
                Vec2 last{};
                for(int i=0;i<=18;i++) {
                    float t=i/18.f;
                    Vec2 p={shift+amp*sinf(t*freq*2+shift*.009f),t*1450-720};
                    if(i) {
                        Vec2 d={amp*freq*2/54*cosf(t*freq*2+shift*.009f),1450.f/54};
                        curve(last,last+d,p-d,p,w*.6f,w*.6f,w*.38f);
                        if(i%3==j%3) {
                            float side=j%2?1:-1;
                            barb(p,p+Vec2{side*(102+120*rnd()),-140+60*rnd()},w*.69f,side*.45f);
                        }
                    }
                    last=p;
                }
            }
        } else if(design==4 || design==9) {
            int loops=design==4?count:3+m%3;
            for(int j=0;j<loops;j++) {
                float a=j*pi/loops;
                Vec2 p=design==4?Vec2{110*sinf(a*6),float(j-loops/2)*170}:Vec2{};
                angle=design==4?.22f*sinf(2*a+m):a+.13f*m;
                float r=design==4?198:326;
                arc(p,r,r*(.45f+.22f*rnd()),0,2*pi,w*.83f,w*.83f);
                for(int k=0;k<4;k++) {
                    float f=k*pi/2;
                    Vec2 anchor=p+Vec2{cosf(f)*r,sinf(f)*r*.5f};
                    blade(anchor,f+.62f,90+85*rnd(),w*.52f,.39f);
                }
            }
            angle=0;
        } else {
            // Paired openwork, with the crown and the lower point separated.
            for(float side:{-1.f,1.f}) {
                float y=-255;
                Vec2 root={0,design==7?468.f:585.f};
                Vec2 crown={side*220,y-130};
                curve(root,{side*55,130},{side*355,y+230},crown,1,w*.35f,w*1.17f);
                for(int j=0;j<count;j++) {
                    float t=float(j)/count;
                    Vec2 base={side*(84+125*t),321-550*t};
                    Vec2 tip={side*(391+44*sinf(t*7)),115-560*t};
                    barb(base,tip,w*.74f,side*.58f);
                    barb(base,{side*(202+84*t),base.y-225},w*.56f,-side*.38f);
                    barb(base,{0,base.y-120},w*.42f,-side*.48f);
                    if(design==7) bead(tip+Vec2{side*4,-44},5+6*rnd());
                }
                barb({0,-55},{side*114,-503},w*.82f,-side*.33f);
                barb({0,325},{side*374,395},w*.67f,side*.36f);
            }
            barb({0,410},{0,-540},w*.72f,.027f);
            ring({0,-74},94,w*.53f);
        }
        angle=0;
        if(m==1) {
            for(int j=0;j<8;j++) {
                float a=j*pi/4+.16f*design;
                Vec2 p=polar(a,112);
                blade(p,a,208+110*rnd(),w*.83f,-.21f);
                barb(p,polar(a-.17f,355),w*.41f,.05f);
            }
        } else if(m==2) {
            for(int j=0;j<4;j++) {
                float r=235+39*j;
                arc({},r,r*1.45f,design*.53f+j,4.5f,5,.2f);
            }
        } else if(m==3) {
            for(float s:{-1.f,1.f}) {
                for(int j=0;j<5;j++) {
                    float h=90+101*j;
                    barb({s*(80+56*j),h-350},{s*366,h-170},w*.56f,s*.62f);
                    bead({s*366,h-143},11);
                }
                curve({s*101,60},{s*128,290},{s*264,369},{s*144,625},w,.3f,w*.75f);
            }
        } else if(m==4) {
            for(int j=0;j<6;j++) {
                angle=pi*j/6+design*.43f;
                arc({},367,197,.16f,pi*1.83f,8,.4f);
            }
            angle=0;
        } else if(m==6) {
            for(int j=0;j<7;j++) {
                float a=j*2*pi/7;
                arc({},376,466,a,.7f,14,.4f);
                blade(polar(a,330),a+.7f,142,13,.54f);
                bead(polar(a-.13f,403),14);
            }
        } else if(m==7) {
            for(int j=0;j<6;j++) {
                float a=j*pi/3;
                Vec2 p=polar(a,192);
                for(int k=0;k<5;k++) {
                    Vec2 tip=p+polar(a+1.1f*rnd()-.55f,59+44*rnd());
                    barb(p,tip,17-3*k,.1f);
                    p=tip;
                }
            }
        } else if(m==5) {
            for(int i=0;i<9;i++) {
                float y=156-i*42;
                for(float side:{-1.f,1.f}) barb({0,y},{side*(85+2*i*i),y-116},w*.67f,side*.41f);
            }
        }
        for(int i=0;i<28;i++) {
            Vec2 p={rnd()*880-440,rnd()*1260-630};
            float r=1+7*rnd()*rnd();
            if(m==7 || m==1) barb(p,p+polar(rnd()*6,18+rnd()*49),r,.21f);
            else bead(p,r);
        }
    }

    void glyph(int id, int pack) {
        // Two distinct surrounds per collection, with open space for the mark.
        int points=4+material%3;
        for(int j=0;j<points;j++) {
            float a=j*2*pi/points+pi/4;
            Vec2 p=polar(a,354);
            if(pack==1) {
                blade(p,a+.36f,101,11,.36f);
                arc({},383,383,a-.4f,1.03f,11,.2f);
                barb(p,polar(a-.56f,465),9,-.26f);
            } else {
                barb(p,polar(a+.61f,471),12,.32f);
                barb(p,polar(a-.61f,471),12,-.32f);
                bead(polar(a,415),14);
            }
        }
        float w=23;
        auto box=[&](float x,float y,float r) {
            line({-x+r,-y},{x-r,-y},w);
            line({-x+r,y},{x-r,y},w);
            line({-x,-y+r},{-x,y-r},w);
            line({x,-y+r},{x,y-r},w);
            for(int i=0;i<4;i++) {
                float a=i*pi/2;
                arc({cosf(a+pi/4)>0?x-r:r-x,sinf(a+pi/4)>0?y-r:r-y},r,r,a,pi/2,w,w);
            }
        };
        auto poly=[&](initializer_list<Vec2> points) {
            Vec2 last=*points.begin();
            for(auto p:points) { line(last,p,w); last=p; }
        };
        switch(id) {
        case 0: // Phone
            curve({-151,-178},{-220,6},{0,220},{182,153},42,41,-18);
            line({-152,-175},{-92,-101},45);
            line({119,96},{181,146},45);
            break;
        case 1: // Messages
            arc({0,-21},216,161,1.18f,6.28f,w,w);
            poly({{83,130},{-62,212},{-34,140}});
            for(float x:{-94.f,0.f,94.f}) bead({x,-15},26);
            break;
        case 2: // Camera
            box(220,142,45); ring({},91,w); bead({151,-76},19);
            poly({{-94,-143},{-56,-197},{56,-197},{94,-143}});
            break;
        case 3: // Music
            poly({{-99,124},{-99,-143},{143,-197},{143,78}});
            line({-99,-77},{143,-131},w);
            for(Vec2 p: {Vec2{-151,143},Vec2{91,93}}) {
                line(p,p+Vec2{49,-18},51);
            }
            break;
        case 4: // Mail
            box(222,154,35); poly({{-199,-126},{0,24},{199,-126}}); break;
        case 5: // Clock
            ring({},213,w); poly({{0,-133},{0,0},{101,62}});
            for(int i=0;i<12;i++) bead(polar(i*pi/6,162),9);
            break;
        case 6: // Photos
            for(int i=0;i<8;i++) {
                float a=i*pi/4;
                curve(polar(a-.4f,39),polar(a-.63f,318),polar(a+.63f,318),polar(a+.4f,39),18,18);
            }
            bead({},36); break;
        case 7: // Notes
            box(172,209,33);
            for(float y:{-99.f,-9.f,81.f}) line({-97,y},{y==81?24.f:97.f,y},18);
            break;
        case 8: // Calendar
            box(192,181,42); line({-190,-66},{190,-66},w);
            for(float x:{-94.f,94.f}) line({x,-223},{x,-147},w);
            for(float x:{-96.f,0.f,96.f}) for(float y:{17.f,104.f}) bead({x,y},22);
            break;
        case 9: // Maps
            arc({0,-60},144,144,2.49f,pi*2-1.84f,w,w);
            poly({{-114,27},{0,222},{114,27}}); ring({0,-60},54,18); break;
        case 10: // Contacts
            ring({0,-97},107,w); arc({0,205},212,142,pi,pi,w,w);
            break;
        case 11: // Settings
            ring({},85,w); ring({},165,31);
            for(int i=0;i<10;i++) line(polar(i*pi/5,166),polar(i*pi/5,217),30);
            break;
        case 12: // Browser
            ring({},209,w); arc({},96,209,0,2*pi,18,18);
            line({-207,0},{207,0},17); line({0,-207},{0,207},16); break;
        case 13: // Files
            poly({{-216,145},{-216,-169},{-49,-169},{11,-111},{214,-111},{214,145},{-216,145}});
            line({-215,-34},{213,-34},18); break;
        case 14: // Calculator
            box(169,213,36); line({-96,-121},{96,-121},24);
            for(float x:{-90.f,0.f,90.f}) for(float y:{-36.f,47.f,122.f}) bead({x,y},21);
            break;
        case 15: // Weather
            arc({-96,-56},108,108,2.7f,2.9f,w,w);
            for(float a:{3.1f,3.8f,4.5f,5.2f}) line(Vec2{-96,-56}+polar(a,156),Vec2{-96,-56}+polar(a,196),14);
            curve({-112,151},{-287,135},{-208,-36},{-112,-6},w,w);
            curve({-112,-6},{-44,-154},{122,-107},{123,-7},w,w);
            curve({123,-7},{262,-11},{249,145},{133,151},w,w);
            line({-112,151},{133,151},w); break;
        case 16: // Podcasts
            for(float r:{131.f,214.f}) arc({},r,r,2.11f,5.2f,18,18);
            bead({},57); line({0,107},{0,205},36); break;
        case 17: // Reminders
            for(float y:{-144.f,0.f,144.f}) {
                poly({{-209,y},{-157,y+43},{-75,y-41}});
                line({9,y},{206,y},w);
            }
            break;
        case 18: // Home
            poly({{-221,-8},{0,-218},{221,-8}});
            poly({{-162,-58},{-162,183},{-50,183},{-50,58},{50,58},{50,183},{162,183},{162,-58}});
            break;
        case 19: // Video
            box(216,158,52); poly({{-46,-78},{88,0},{-46,78},{-46,-78}}); break;
        case 20: // Wallet
            box(212,165,37); line({-195,-91},{195,-91},w);
            poly({{210,99},{75,99},{75,-21},{210,-21}}); bead({141,39},19); break;
        case 21: // Books
            for(float side:{-1.f,1.f}) {
                curve({0,-139},{side*81,-184},{side*111,-188},{side*214,-152},w,w);
                curve({0,187},{side*81,142},{side*111,138},{side*214,174},w,w);
                line({side*214,-152},{side*214,174},w);
            }
            line({0,-139},{0,187},w); break;
        case 22: // Compass
            ring({},218,18); poly({{-114,145},{-44,-42},{113,-145},{44,42},{-114,145}});
            line({-44,-42},{44,42},18); break;
        case 23: // Health
            for(float side:{-1.f,1.f}) {
                curve({0,-98},{side*112,-286},{side*338,-112},{side*143,70},w,w);
                line({side*143,70},{0,204},w);
            }
            break;
        case 24: // Search
            ring({-51,-51},156,w); line({63,63},{194,194},34); break;
        case 25: // Chat
            arc({-49,-61},170,126,.4f,5.8f,w,w);
            poly({{119,-70},{-26,64},{-152,107},{-128,51}});
            curve({-42,129},{-9,179},{77,162},{169,207},w,w);
            curve({169,207},{112,109},{305,100},{181,-56},w,w);
            break;
        case 26: // Fitness
            line({-217,0},{217,0},w);
            for(float side:{-1.f,1.f}) {
                line({side*113,-119},{side*113,119},32);
                line({side*177,-82},{side*177,82},26);
            }
            break;
        case 27: // Store
            poly({{-161,-93},{161,-93},{196,198},{-196,198},{-161,-93}});
            arc({0,-85},95,116,pi,pi,w,w); break;
        case 28: // Travel
            line({0,-204},{0,199},30);
            for(float side:{-1.f,1.f}) {
                line({0,-75},{side*224,57},26);
                line({0,118},{side*90,184},18);
            }
            break;
        case 29: // Social
            for(int i=0;i<3;i++) {
                Vec2 p=polar(i*2*pi/3,161);
                line(p,polar((i+1)*2*pi/3,161),18); bead(p,56);
            }
            break;
        }
    }

    void save(const string &path) {
        const Material &mat=metals[material];
        vector<unsigned char> rgba(width*height*4);
        for(float &z:depth) z=sqrtf(z);
        for(int y=0;y<height;y++) for(int x=0;x<width;x++) {
            int i=y*width+x;
            float u=float(x)/width-.5f, v=float(y)/height-.5f;
            float grain=(rnd()+rnd()-1)*2.7f;
            float halo=expf(-5*(u*u+v*v));
            Color color=mat.base+mat.glow*(halo*(.52f+.12f*sinf(10*u+5*v)));
            float z=depth[i];
            if(z>0) {
                float dx=depth[i+(x<width-1)]-depth[i-(x>0)];
                float dy=depth[i+(y<height-1)*width]-depth[i-(y>0)*width];
                float inv=1/sqrtf(4+dx*dx+dy*dy);
                float nx=dx*inv, ny=dy*inv, nz=2*inv;
                float h=nx*.64f+ny*.76f;
                float band=2*h*nz+.13f*sinf(12*u-4*v+1.5f*nx);
                float light=.10f+.14f*nz+.52f*expf(-sq((band-.63f)*3.7f))
                    +.55f*expf(-sq((band+.69f)*5.6f))+.26f*expf(-sq((band+.26f)*12));
                float shine=expf(-sq((band-.82f)*13))+.76f*expf(-sq((band+.46f)*17));
                float rim=powf(1-nz,2)*.9f+.32f*expf(-sq((band+.9f)*9));
                if(material==5) light+=.14f*sinf(z*1.4f);
                if(material==7) light*=.82f+.29f*sinf(43*u+14*v);
                if(icon && hypotf(u,v)<.32f) light+=.44f;
                if(icon && material==2) light*=.59f;
                color=mat.metal*light+mat.rim*rim+Color{246,248,255}*(shine*.85f);
                if(material==2) color=color*.82f+Color{40,49,65};
                if(icon && material==2) color=color*.66f;
                if(material==4) color=color+Color{95,17,75}*(.5f+.5f*sinf(8*band+12*v));
                if(material==7 || material==5) grain*=3;
            }
            auto channel=[&](float c){return static_cast<unsigned char>(clamp(c+grain,0.f,255.f));};
            rgba[i*4]=channel(color.r); rgba[i*4+1]=channel(color.g);
            rgba[i*4+2]=channel(color.b); rgba[i*4+3]=255;
        }
        auto space=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        auto ctx=CGBitmapContextCreate(rgba.data(),width,height,8,width*4,space,kCGImageAlphaNoneSkipLast);
        auto image=CGBitmapContextCreateImage(ctx);
        auto url=CFURLCreateFromFileSystemRepresentation(nullptr,(const UInt8*)path.c_str(),path.size(),false);
        auto dest=CGImageDestinationCreateWithURL(url,CFSTR("public.jpeg"),1,nullptr);
        double quality=icon?.94:.95;
        auto value=CFNumberCreate(nullptr,kCFNumberDoubleType,&quality);
        const void *key=kCGImageDestinationLossyCompressionQuality;
        const void *val=value;
        auto options=CFDictionaryCreate(nullptr,&key,&val,1,nullptr,nullptr);
        CGImageDestinationAddImage(dest,image,options);
        if(!CGImageDestinationFinalize(dest)) throw runtime_error(path);
        CFRelease(options); CFRelease(value); CFRelease(dest); CFRelease(url);
        CGImageRelease(image); CGContextRelease(ctx); CGColorSpaceRelease(space);
    }
};

const char *names[]={"Phone","Messages","Camera","Music","Mail","Clock","Photos","Notes",
    "Calendar","Maps","Contacts","Settings","Browser","Files","Calculator","Weather",
    "Podcasts","Reminders","Home","Video","Wallet","Books","Compass","Health","Search",
    "Chat","Fitness","Store","Travel","Social"};

int main(int argc,char **argv) {
    if(argc!=2 || !filesystem::is_directory(argv[1])) return 1;
    for(int m=0;m<8;m++) {
        string prefix=string(argv[1])+"/"+metals[m].prefix;
        for(int i=1;i<=10;i++) {
            if(m==0 && i!=7 && i!=10) continue;
            string path=prefix+"_wp_"+(i<10?"0":"")+to_string(i)+".jpg";
            if(filesystem::exists(path)) continue;
            Surface art(m,false,100*m+i);
            art.wallpaper(i);
            art.save(path);
        }
        for(int pack=0;pack<2;pack++) for(int id=0;id<30;id++) {
            string path=prefix+"_ip_"+to_string(pack+1)+"-"+names[id]+".jpg";
            if(filesystem::exists(path)) continue;
            Surface art(m,true,1000*m+100*pack+id);
            art.glyph(id,pack);
            art.save(path);
        }
        printf("%s finished\n",metals[m].prefix);
        fflush(stdout);
    }
}
