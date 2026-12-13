#define _GNU_SOURCE
#include <string.h>
#include <sys/mman.h>
#include <stdlib.h>
#include <stdint.h>
#include <stdio.h>
#include <unistd.h>
#include <time.h>
#include <assert.h>
#include "grab.h"
static struct wl_display *d;
static struct wl_shm *s;
static struct wl_output *o;
static struct zwlr_screencopy_manager_v1 *m;
static struct wl_buffer *buffer;
static unsigned char *pixels;
static int done,flip;
static unsigned int W,H,S,F;
static double now(void){struct timespec ts;clock_gettime(CLOCK_REALTIME,&ts);return ts.tv_sec+ts.tv_nsec/1e9;}
static void announce(void *u, struct wl_registry*r,uint32_t n,const char *iface,uint32_t v){
 if(!strcmp(iface,"wl_shm"))s=wl_registry_bind(r,n,&wl_shm_interface,1);
 if(!strcmp(iface,"wl_output")){assert(!o);o=wl_registry_bind(r,n,&wl_output_interface,1);}
 if(!strcmp(iface,"zwlr_screencopy_manager_v1"))m=wl_registry_bind(r,n,&zwlr_screencopy_manager_v1_interface,1);
}
static void removed(void *u,struct wl_registry*r,uint32_t n){}
static void allocated(void*u,struct zwlr_screencopy_frame_v1*f,uint32_t fmt,uint32_t w,uint32_t h,uint32_t stride){
 if(!buffer){
  W=w;H=h;F=fmt;S=stride;
  fprintf(stderr,"%u %u stride %u fmt %08x\n",W,H,S,F);
  int fd=memfd_create("frame",MFD_CLOEXEC);assert(fd>=0);if(ftruncate(fd,H*S))exit(5);
  pixels=mmap(NULL,H*S,PROT_READ|PROT_WRITE,MAP_SHARED,fd,0);
  struct wl_shm_pool *pool=wl_shm_create_pool(s,fd,H*S);
  buffer=wl_shm_pool_create_buffer(pool,0,W,H,S,F);wl_shm_pool_destroy(pool);close(fd);
 }
 assert(W==w&&H==h&&S==stride&&F==fmt);
 zwlr_screencopy_frame_v1_copy(f,buffer);
}
static void flags(void*u,struct zwlr_screencopy_frame_v1*f,uint32_t val){flip=val&1;}
static void ready(void*u,struct zwlr_screencopy_frame_v1*f,uint32_t hi,uint32_t lo,uint32_t ns){done=1;}
static void fail(void*u,struct zwlr_screencopy_frame_v1*f){exit(4);}
int main(int argc, char **argv){
 int x0=0,y0=0,w=1920,h=1080;
 if(argc==5){
  x0=atoi(argv[1]);y0=atoi(argv[2]);w=atoi(argv[3]);h=atoi(argv[4]);
 }
 if(argc!=5 && argc!=1)return 2;

 if(!getenv("XDG_RUNTIME_DIR") || strncmp(getenv("XDG_RUNTIME_DIR"),"/tmp/aq-",8) || access(".aura-test-session",F_OK))return 2;
 d=wl_display_connect(NULL);assert(d);
 struct wl_registry*r=wl_display_get_registry(d);
 struct wl_registry_listener rl={announce,removed};wl_registry_add_listener(r,&rl,NULL);
 wl_display_roundtrip(d);assert(o&&s&&m);
 struct zwlr_screencopy_frame_v1_listener listener={.buffer=allocated,.flags=flags,.ready=ready,.failed=fail};
 double t0=now();
 for(int i=0;now()<t0+7 && i<240;i++){
  double start=now();
  struct zwlr_screencopy_frame_v1*f=zwlr_screencopy_manager_v1_capture_output(m,0,o);
  done=0;zwlr_screencopy_frame_v1_add_listener(f,&listener,NULL);
  while(!done)assert(wl_display_dispatch(d)>=0);
  zwlr_screencopy_frame_v1_destroy(f);
  printf("%.6f\n",now());fflush(stdout);
  char path[64];snprintf(path,sizeof(path),"%03d.ppm",i);
  if(x0<0||y0<0||w<1||h<1||w>W||h>H||x0>W-w||y0>H-h)return 3;
  FILE*out=fopen(path,"wb");assert(out);fprintf(out,"P6\n%d %d\n255\n",w,h);
  unsigned char row[3*w];
  for(int y=y0;y<y0+h;y++){
   const unsigned char*src=pixels+S*(flip?H-y-1:y);
   for(int x=x0,j=0;x<x0+w;x++,j+=3){
    for(int c=0;c<3;c++)row[j+c]=src[x*4+2-c];
   }
   fwrite(row,1,sizeof(row),out);
  }
  fclose(out);
  double dt=start+1./32-now();
  if(dt>0)usleep(dt*1000000);
  if(access("stop-film",F_OK)==0)break;
 }
 return 0;
}
