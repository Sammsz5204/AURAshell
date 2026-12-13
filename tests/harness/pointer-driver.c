#include <wayland-client.h>
#include <linux/input-event-codes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "pointer.h"
static struct zwlr_virtual_pointer_manager_v1 *manager;
static struct wl_seat *seat;
static void add(void *d, struct wl_registry *r, uint32_t n, const char *i, uint32_t v) {
    if (!strcmp(i,"zwlr_virtual_pointer_manager_v1")) manager=wl_registry_bind(r,n,&zwlr_virtual_pointer_manager_v1_interface,1);
    if (!strcmp(i,"wl_seat")) seat=wl_registry_bind(r,n,&wl_seat_interface,1);
}
static void removed(void *d,struct wl_registry *r,uint32_t n){}
int main(int argc,char **argv) {
    if(access(".aura-test-session",F_OK)||!getenv("XDG_RUNTIME_DIR")||strncmp(getenv("XDG_RUNTIME_DIR"),"/tmp/aq-",8))return 2;
    struct wl_display *d=wl_display_connect(NULL);
    struct wl_registry *r=wl_display_get_registry(d);
    static struct wl_registry_listener l={add,removed}; wl_registry_add_listener(r,&l,NULL); wl_display_roundtrip(d);
    if(!manager || !seat)return 3;
    struct zwlr_virtual_pointer_v1 *p=zwlr_virtual_pointer_manager_v1_create_virtual_pointer(manager,seat);
    unsigned x,y,t;
    char op;
    while(scanf(" %c %u %u %u",&op,&t,&x,&y)==4){
        if(op=='m')zwlr_virtual_pointer_v1_motion_absolute(p,t,x,y,1920,1080);
        else zwlr_virtual_pointer_v1_button(p,t,x,op=='d'?WL_POINTER_BUTTON_STATE_PRESSED:WL_POINTER_BUTTON_STATE_RELEASED);
        zwlr_virtual_pointer_v1_frame(p);
        if(wl_display_roundtrip(d)<0)return 4;
        puts("ok");
        fflush(stdout);
    }
    wl_display_disconnect(d);
}
