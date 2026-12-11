// Capture a single output through the compositor. Frames are kept in shared memory.
// A fixed output clock repeats the last completed frame when the desktop is static.
#define _GNU_SOURCE
#include <wayland-client.h>
#include "capture.h"
#include "source.h"
#include <sys/mman.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <poll.h>
#include <time.h>
#include <errno.h>
typedef struct ext_image_copy_capture_session_v1 Session;
typedef struct ext_image_copy_capture_frame_v1 Frame;
static struct wl_display *display;
static struct wl_shm *shm;
static struct wl_output *selected;
static struct ext_image_copy_capture_manager_v1 *manager;
static struct ext_output_image_capture_source_manager_v1 *sources;
static struct wl_buffer *buffer;
static Session *session;
static Frame *pending;
static const char *monitor;
static uint32_t width,height,format=UINT32_MAX;
static int stopped,constraints,valid;
static size_t bytes;
static unsigned char *mapping,*last;
static void name(void *d,struct wl_output *out,const char *n){if(!strcmp(n,monitor))selected=out;}
static void geometry(void*d,struct wl_output*o,int32_t x,int32_t y,int32_t w,int32_t h,int32_t s,const char*m,const char*n,int32_t t){}
static void mode(void*d,struct wl_output*o,uint32_t f,int32_t w,int32_t h,int32_t r){}
static void done(void*d,struct wl_output*o){}
static void scale(void*d,struct wl_output*o,int32_t s){}
static void description(void*d,struct wl_output*o,const char*s){}
static const struct wl_output_listener outputs={geometry,mode,done,scale,name,description};
static void global(void*d,struct wl_registry*r,uint32_t id,const char*n,uint32_t v){
    if(!strcmp(n,"wl_output") && v>=4){struct wl_output *o=wl_registry_bind(r,id,&wl_output_interface,4);wl_output_add_listener(o,&outputs,NULL);}
    if(!strcmp(n,"wl_shm"))shm=wl_registry_bind(r,id,&wl_shm_interface,1);
    if(!strcmp(n,"ext_image_copy_capture_manager_v1"))manager=wl_registry_bind(r,id,&ext_image_copy_capture_manager_v1_interface,1);
    if(!strcmp(n,"ext_output_image_capture_source_manager_v1"))sources=wl_registry_bind(r,id,&ext_output_image_capture_source_manager_v1_interface,1);
}
static void removed(void*d,struct wl_registry*r,uint32_t id){}
static const struct wl_registry_listener registry={global,removed};
static void size(void*d,Session*s,uint32_t w,uint32_t h){if(buffer && (width!=w||height!=h))stopped=1;width=w;height=h;}
static void shmformat(void*d,Session*s,uint32_t f){if(f==WL_SHM_FORMAT_XRGB8888 || (format==UINT32_MAX && f==WL_SHM_FORMAT_ARGB8888))format=f;}
static void dma(void*d,Session*s,struct wl_array*a){}
static void modifiers(void*d,Session*s,uint32_t f,struct wl_array*a){}
static void configured(void*d,Session*s){constraints=1;}
static void stop(void*d,Session*s){stopped=1;}
static const struct ext_image_copy_capture_session_v1_listener config={size,shmformat,dma,modifiers,configured,stop};
static void transform(void*d,Frame*f,uint32_t t){if(t!=WL_OUTPUT_TRANSFORM_NORMAL)stopped=1;}
static void damage(void*d,Frame*f,int32_t x,int32_t y,int32_t w,int32_t h){}
static void stamp(void*d,Frame*f,uint32_t hi,uint32_t lo,uint32_t ns){}
static void ready(void*d,Frame*f){if(!stopped){memcpy(last,mapping,bytes);valid=1;}ext_image_copy_capture_frame_v1_destroy(f);pending=NULL;}
static void failed(void*d,Frame*f,uint32_t reason){stopped=1;}
static const struct ext_image_copy_capture_frame_v1_listener frame={transform,damage,stamp,ready,failed};
static int64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1000000000LL+t.tv_nsec;}
int main(int argc,char**argv){
    if(argc!=3)return 2;
    monitor=argv[1];int fps=atoi(argv[2]);if(fps<1||fps>60)return 2;
    display=wl_display_connect(NULL);if(!display)return 1;
    wl_registry_add_listener(wl_display_get_registry(display),&registry,NULL);
    if(wl_display_roundtrip(display)<0||wl_display_roundtrip(display)<0||!manager||!sources||!selected||!shm)return 1;
    struct ext_image_capture_source_v1 *source=ext_output_image_capture_source_manager_v1_create_source(sources,selected);
    session=ext_image_copy_capture_manager_v1_create_session(manager,source,0);
    ext_image_copy_capture_session_v1_add_listener(session,&config,NULL);
    while(!constraints && !stopped)if(wl_display_dispatch(display)<0)return 1;
    if(stopped||format==UINT32_MAX||!width||!height||(uint64_t)width*height>32000000)return 1;
    bytes=(size_t)width*height*4;
    int fd=memfd_create("aura-frame",MFD_CLOEXEC);if(fd<0||ftruncate(fd,bytes))return 1;
    mapping=mmap(NULL,bytes,PROT_READ|PROT_WRITE,MAP_SHARED,fd,0);last=malloc(bytes);
    if(mapping==MAP_FAILED||!last)return 1;
    struct wl_shm_pool *pool=wl_shm_create_pool(shm,fd,bytes);
    buffer=wl_shm_pool_create_buffer(pool,0,width,height,width*4,format);wl_shm_pool_destroy(pool);close(fd);
    fprintf(stderr,"%u %u\n",width,height);fflush(stderr);
    int64_t next=now(),requestAt=0,period=1000000000LL/fps;
    while(!stopped){
        if(!pending && now()>=requestAt){
            requestAt=now()+period;
            pending=ext_image_copy_capture_session_v1_create_frame(session);
            ext_image_copy_capture_frame_v1_add_listener(pending,&frame,NULL);
            ext_image_copy_capture_frame_v1_attach_buffer(pending,buffer);
            if(!valid)ext_image_copy_capture_frame_v1_damage_buffer(pending,0,0,width,height);
            ext_image_copy_capture_frame_v1_capture(pending);
        }
        if(wl_display_flush(display)<0 && errno!=EAGAIN)return 1;
        int64_t wait=next-now();
        struct pollfd p={wl_display_get_fd(display),POLLIN,0};
        int timeout=valid?(wait<=0?0:(int)((wait+999999)/1000000)):500;
        if(poll(&p,1,timeout)>0 && wl_display_dispatch(display)<0)return 1;
        if(valid&&!stopped && now()>=next){
            size_t pos=0;
            while(pos<bytes){ssize_t n=write(STDOUT_FILENO,last+pos,bytes-pos);if(n<=0)return 1;pos+=n;}
            next+=period;if(next<now()-period)next=now();
        }
    }
    return 0;
}
