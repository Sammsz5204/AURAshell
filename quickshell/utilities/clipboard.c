// A Wayland data-control client for systems without wl-clipboard.
// copy holds an anonymous file descriptor until the compositor replaces the selection.
// watch hands supported offers to the bounded local history importer.
#define _GNU_SOURCE
#include "data-control.h"
#include <fcntl.h>
#include <signal.h>
#include <sys/prctl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <errno.h>

static struct wl_seat *seat;
static struct zwlr_data_control_manager_v1 *manager;
static struct zwlr_data_control_device_v1 *device;
static int reading, files, listening, watching, alive = 1, input = -1;
static char **args;
struct offer { int image, text, utf8, secret, uri, gnome; };

static void global(void *d,struct wl_registry *r,uint32_t id,const char *name,uint32_t ver) {
    if (!seat && !strcmp(name,"wl_seat")) seat=wl_registry_bind(r,id,&wl_seat_interface,1);
    if (!manager && !strcmp(name,"zwlr_data_control_manager_v1"))
        manager=wl_registry_bind(r,id,&zwlr_data_control_manager_v1_interface,1);
}
static void gone(void *d,struct wl_registry *r,uint32_t id) {}
static const struct wl_registry_listener registry={global,gone};
static void mime(void *data,struct zwlr_data_control_offer_v1 *offer,const char *type) {
    struct offer *o=data;
    if (!strcmp(type,"text/uri-list")) o->uri=1;
    if (!strcmp(type,"x-special/gnome-copied-files")) o->gnome=1;
    if (!strcmp(type,"image/png")) o->image=1;
    if (!strcmp(type,"text/plain")) o->text=1;
    if (!strcasecmp(type,"text/plain;charset=utf-8")) o->utf8=1;
    if (strcasestr(type,"secret") || strcasestr(type,"password") || strcasestr(type,"sensitive") ||
        strcasestr(type,"x-kde-passwordmanagerhint") || strcasestr(type,"concealed")) o->secret=1;
}
static const struct zwlr_data_control_offer_v1_listener types={mime};
static void offered(void *d,struct zwlr_data_control_device_v1 *dev,struct zwlr_data_control_offer_v1 *offer) {
    struct offer *o=calloc(1,sizeof *o);
    if (!o) exit(1);
    zwlr_data_control_offer_v1_add_listener(offer,&types,o);
}
static void selection(void *d,struct zwlr_data_control_device_v1 *dev,struct zwlr_data_control_offer_v1 *offer) {
    if(!offer) return;
    struct offer *o=zwlr_data_control_offer_v1_get_user_data(offer);
    const char *type=o->image?"image/png":o->utf8?"text/plain;charset=utf-8":o->text?"text/plain":NULL;
    if (reading && !o->secret && (o->gnome || o->uri)) {
        zwlr_data_control_offer_v1_receive(offer,o->gnome?"x-special/gnome-copied-files":"text/uri-list",STDOUT_FILENO);
        reading=0;
    }
    int pipefd[2];
    if(listening && watching && !o->secret && type && !pipe2(pipefd,O_CLOEXEC)) {
        pid_t owner=getpid(),pid=fork();
        if(!pid) {
            prctl(PR_SET_PDEATHSIG,SIGTERM);if(getppid()!=owner)_exit(0);
            signal(SIGCHLD,SIG_DFL);
            dup2(pipefd[0],STDIN_FILENO);close(pipefd[0]);close(pipefd[1]);
            execlp("python3","python3","-B",args[2],"store",args[3],type,args[4],args[5],NULL);_exit(1);
        }
        if(pid>0) zwlr_data_control_offer_v1_receive(offer,type,pipefd[1]);
        close(pipefd[0]);close(pipefd[1]);
    }
    free(o);zwlr_data_control_offer_v1_destroy(offer);
}
static void finished(void *d,struct zwlr_data_control_device_v1 *dev){alive=0;}
static const struct zwlr_data_control_device_v1_listener events={.data_offer=offered,.selection=selection,.finished=finished};
static void send_data(void *d,struct zwlr_data_control_source_v1 *src,const char *type,int fd) {
    // Separate readers can paste the same selection concurrently.
    if(!fork()) {
        char buf[32768];off_t offset=0;ssize_t n;
        if(files && !strcmp(type,"x-special/gnome-copied-files")) {
            const char *action=!strcmp(args[2],"cut")?"cut\n":"copy\n";
            if(write(fd,action,strlen(action))<0)_exit(1);
        }
        while((n=pread(input,buf,sizeof buf,offset))>0) {
            for(ssize_t used=0;used<n;) {ssize_t k=write(fd,buf+used,n-used);if(k<0 && errno==EINTR)continue;if(k<=0)_exit(1);used+=k;}
            offset+=n;
        }
        _exit(0);
    }
    close(fd);
}
static void cancelled(void *d,struct zwlr_data_control_source_v1 *src){alive=0;}
static const struct zwlr_data_control_source_v1_listener source_events={send_data,cancelled};
int main(int argc,char **argv) {
    args=argv;watching=argc==6 && !strcmp(argv[1],"watch");
    reading=argc==2 && !strcmp(argv[1],"read-files");
    files=argc==4 && !strcmp(argv[1],"files");
    if(!reading && !files && !watching && (argc!=4 || strcmp(argv[1],"copy")))return 2;
    signal(SIGCHLD,SIG_IGN);signal(SIGPIPE,SIG_IGN);
    struct wl_display *display=wl_display_connect(NULL);if(!display)return 1;
    struct wl_registry *r=wl_display_get_registry(display);
    wl_registry_add_listener(r,&registry,NULL);
    if(wl_display_roundtrip(display)<0 || !seat || !manager)return 1;
    device=zwlr_data_control_manager_v1_get_data_device(manager,seat);
    zwlr_data_control_device_v1_add_listener(device,&events,NULL);
    if(reading) {
        if(wl_display_roundtrip(display)<0)return 1;
        wl_display_flush(display);
        return 0;
    }
    if(!watching) {
        input=open(argv[3],O_RDONLY|O_CLOEXEC|O_NOFOLLOW);
        if(input<0)return 1;
        struct zwlr_data_control_source_v1 *src=zwlr_data_control_manager_v1_create_data_source(manager);
        zwlr_data_control_source_v1_add_listener(src,&source_events,NULL);
        if(files) {
            zwlr_data_control_source_v1_offer(src,"text/uri-list");
            zwlr_data_control_source_v1_offer(src,"x-special/gnome-copied-files");
        } else zwlr_data_control_source_v1_offer(src,argv[2]);
        if(!strcmp(argv[2],"text/plain")) zwlr_data_control_source_v1_offer(src,"text/plain;charset=utf-8");
        zwlr_data_control_device_v1_set_selection(device,src);
    }
    if(wl_display_roundtrip(display)<0)return 1;
    listening=1;
    if(!watching){puts("ready");fflush(stdout);close(STDOUT_FILENO);}
    while(alive && wl_display_dispatch(display)>=0){}
    return 0;
}
