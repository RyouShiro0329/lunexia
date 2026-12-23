// 礦坑的有向距離場、光線烘焙。由 cave.py 編譯與呼叫
#include <math.h>
#include <stdlib.h>
#include <string.h>
typedef float F;
static inline F hsh(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u*3u+z*1274126177u;h=(h^(h>>13))*1274126177u;return ((h^(h>>16))&0xffffff)/(F)0xffffff;}
static F ns(F x,F y,F z){int i=floorf(x),j=floorf(y),k=floorf(z);F u=x-i,v=y-j,w=z-k;u=u*u*(3-2*u);v=v*v*(3-2*v);w=w*w*(3-2*w);
#define L(a,b,t) ((a)+((b)-(a))*(t))
 return L(L(L(hsh(i,j,k),hsh(i+1,j,k),u),L(hsh(i,j+1,k),hsh(i+1,j+1,k),u),v),L(L(hsh(i,j,k+1),hsh(i+1,j,k+1),u),L(hsh(i,j+1,k+1),hsh(i+1,j+1,k+1),u),v),w);}
static F fbm(F x,F y,F z){return ns(x,y,z)*.55f+ns(x*2.1f+7,y*2.1f,z*2.1f)*.3f+ns(x*4.3f,y*4.3f+3,z*4.3f)*.15f;}
static inline F smin(F a,F b,F k){F h=fmaxf(k-fabsf(a-b),0)/k;return fminf(a,b)-h*h*k*.25f;}
// 房間 E: cx,cy,cz,rx,ry,rz,floor ；通道 T: ax,ay,az,bx,by,bz,r,fa,fb ；柱 P: x,z,r,h(>0 石筍 <0 鐘乳石)
F *E;int nE;F *T;int nT;F *P;int nP;F *B;int nB;F *W;int nW;
void setup(F*e,int ne,F*t,int nt,F*p,int np,F*b,int nb,F*w,int nw){E=e;nE=ne;T=t;nT=nt;P=p;nP=np;B=b;nB=nb;W=w;nW=nw;}
static void flr(F x,F z,F*out){F s=0,h=0;
 for(int i=0;i<nE;i++){F*e=E+i*7;F dx=(x-e[0])/e[3],dz=(z-e[2])/e[5];F q=sqrtf(dx*dx+dz*dz);F d=(q-1)*fminf(e[3],e[5]);F w=d<-1.5f?1:expf(-(d+1.5f)*(d+1.5f)/3.0f);w*=1.6f;s+=w;h+=w*e[6];}
 for(int i=0;i<nT;i++){F*t=T+i*9;F bx=t[3]-t[0],bz=t[5]-t[2];F u=((x-t[0])*bx+(z-t[2])*bz)/(bx*bx+bz*bz+1e-6f);u=u<0?0:u>1?1:u;F dx=x-t[0]-bx*u,dz=z-t[2]-bz*u;F d=sqrtf(dx*dx+dz*dz)-t[6];F w=d<-1.2f?1:expf(-(d+1.2f)*(d+1.2f)/1.8f);w+=1e-5f;s+=w;h+=w*(t[7]+(t[8]-t[7])*u);}
 F f=h/(s+1e-6f)+.22f*(fbm(x*.22f,0,z*.22f)-.5f)+.10f*(ns(x*.9f,5,z*.9f)-.5f);
 for(int i=0;i<nW;i++){F*w=W+i*4;F d=sqrtf((x-w[0])*(x-w[0])+(z-w[1])*(z-w[1]))/w[2];if(d<1.25f){F k=d<.75f?1:(1.25f-d)/.5f;k=k*k*(3-2*k);f-=w[3]*k;}}
 *out=f;}
F field(F x,F y,F z){F d=1e9f;
 for(int i=0;i<nE;i++){F*e=E+i*7;F px=x-e[0],py=y-e[1],pz=z-e[2];F a=px/e[3],b=py/e[4],c=pz/e[5];F k0=sqrtf(a*a+b*b+c*c);a/=e[3];b/=e[4];c/=e[5];F k1=sqrtf(a*a+b*b+c*c)+1e-6f;d=smin(d,k0*(k0-1)/k1,2.4f);}
 for(int i=0;i<nT;i++){F*t=T+i*9;F bx=t[3]-t[0],by=t[4]-t[1],bz=t[5]-t[2];F u=((x-t[0])*bx+(y-t[1])*by+(z-t[2])*bz)/(bx*bx+by*by+bz*bz+1e-6f);u=u<0?0:u>1?1:u;F dx=x-t[0]-bx*u,dy=(y-t[1]-by*u)*.92f,dz=z-t[2]-bz*u;d=smin(d,sqrtf(dx*dx+dy*dy+dz*dz)-t[6],1.8f);}
 F f;flr(x,z,&f);
 F lowk=(y-f)<1.6f?.45f+.55f*fmaxf(0,(y-f)/1.6f):1;                        // 近地面的牆起伏小一點，通道才不會卡住
 F n=(fbm(x*.30f,y*.34f,z*.30f)-.5f)*3.2f+(fabsf(ns(x*.62f+9,y*.8f,z*.62f)-.5f)*2-.5f)*.9f;
 F st=y*.62f+ns(x*.2f,y*.1f,z*.2f)*2.2f;st=fabsf(st-floorf(st)-.5f)*2;n+=(st-.5f)*.55f;     // 岩層
 d+=n*lowk;
 for(int i=0;i<nB;i++){F*b=B+i*7;F qx=fabsf(x-b[0])-b[3],qy=y-b[1],qz=fabsf(z-b[2])-b[4];F ox=fmaxf(qx,0),oy=fmaxf(qy,0),oz=fmaxf(qz,0);F bd=sqrtf(ox*ox+oy*oy+oz*oz)+fminf(fmaxf(qx,fmaxf(qy,qz)),0)-.35f;bd+=(fbm(x*.55f,y*.55f,z*.55f)-.5f)*b[5];d=fmaxf(d,-bd);}
 d=fmaxf(d,f-y);
 for(int i=0;i<nP;i++){F*p=P+i*5;F q=sqrtf((x-p[0])*(x-p[0])+(z-p[1])*(z-p[1]));F h=fabsf(p[3]);F t=p[3]>0?(y-f)/h:(p[4]-y)/h;if(t>1.2f)continue;F r=p[2]*(t<0?1.25f:(1-t)*(1-t*.35f)+.05f)+ (ns(x*1.3f,y*.9f,z*1.3f)-.5f)*.35f;F c=(q-r)*.8f;if(t>1)c=fmaxf(c,(t-1)*h);d=fmaxf(d,-c);}
 return d;}
void grid(F*o,int nx,int ny,int nz,F x0,F y0,F z0,F s){for(int i=0;i<nx;i++)for(int j=0;j<ny;j++)for(int k=0;k<nz;k++)o[(i*ny+j)*nz+k]=field(x0+i*s,y0+j*s,z0+k*s);}
void floors(F*o,F*xz,int n){for(int i=0;i<n;i++)flr(xz[i*2],xz[i*2+1],o+i);}
static F*G;static int gx,gy,gz;static F ox,oy,oz,gs;
void setgrid(F*g,int a,int b,int c,F x,F y,F z,F s){G=g;gx=a;gy=b;gz=c;ox=x;oy=y;oz=z;gs=s;}
static F smp(F x,F y,F z){x=(x-ox)/gs;y=(y-oy)/gs;z=(z-oz)/gs;int i=x,j=y,k=z;if(x<0||y<0||z<0||i>=gx-1||j>=gy-1||k>=gz-1)return 1;F u=x-i,v=y-j,w=z-k;
#define A(a,b,c) G[((i+a)*gy+j+b)*gz+k+c]
 return L(L(L(A(0,0,0),A(1,0,0),u),L(A(0,1,0),A(1,1,0),u),v),L(L(A(0,0,1),A(1,0,1),u),L(A(0,1,1),A(1,1,1),u),v),w);}
// 光源 l: x,y,z,r,g,b,radius,kind(0 冷光 1 火把)；輸出 冷光 rgb、火光、遮蔽、火光方向 xyz
void light(F*v,F*n,int c,F*l,int nl,F*o,int shadow){for(int i=0;i<c;i++){F x=v[i*3],y=v[i*3+1],z=v[i*3+2],a=n[i*3],b=n[i*3+1],d=n[i*3+2];int flat=(a==0&&b==0&&d==0);F px=x+a*.22f,py=y+b*.22f,pz=z+d*.22f;F R=0,Gc=0,Bc=0,W_=0,wx=0,wy=0,wz=0;
 for(int k=0;k<nl;k++){F*q=l+k*8;F dx=q[0]-px,dy=q[1]-py,dz=q[2]-pz;F r=sqrtf(dx*dx+dy*dy+dz*dz)+1e-4f;if(r>q[6])continue;dx/=r;dy/=r;dz/=r;F nl_=flat?.8f:a*dx+b*dy+d*dz;nl_=(nl_+.35f)/1.35f;if(nl_<=0)continue;
  F sh=1;if(shadow){F t=.25f;while(t<r-.45f){F s=-smp(px+dx*t,py+dy*t,pz+dz*t);if(s<.02f){sh=0;break;}sh=fminf(sh,s*7/t+.12f);t+=fmaxf(.22f,s*.85f);}if(sh>1)sh=1;}
  F w=1-r/q[6];w=w*w*(3-2*w);F at=w/(1+r*r*.055f)*sh*nl_;if(q[7]>.5f){W_+=at*q[3];wx+=dx*at;wy+=dy*at;wz+=dz*at;}else{R+=at*q[3];Gc+=at*q[4];Bc+=at*q[5];}}
 F ao=1;if(!flat){ao=0;F ww=0;for(int s=1;s<=6;s++){F t=s*.42f;F e=-smp(x+a*t,y+b*t,z+d*t);F k=1.f/s;ao+=k*fminf(1,fmaxf(0,e/t));ww+=k;}ao/=ww;}
 o[i*8]=R;o[i*8+1]=Gc;o[i*8+2]=Bc;o[i*8+3]=W_;o[i*8+4]=ao;o[i*8+5]=wx;o[i*8+6]=wy;o[i*8+7]=wz;}}
void normals(F*v,int c,F*o){for(int i=0;i<c;i++){F x=v[i*3],y=v[i*3+1],z=v[i*3+2],e=.18f;F a=field(x+e,y,z)-field(x-e,y,z),b=field(x,y+e,z)-field(x,y-e,z),d=field(x,y,z+e)-field(x,y,z-e);F l=sqrtf(a*a+b*b+d*d)+1e-6f;o[i*3]=-a/l;o[i*3+1]=-b/l;o[i*3+2]=-d/l;}}
