#include "agm_api.h"
#include <stdio.h>
#include <string.h>
#include <assert.h>
static int state;
int agm_init(void){return 0;}
int agm_deinit(void){assert(!state);puts("cleanup OK");return 0;}
int agm_get_aif_info_list(struct aif_info *a,size_t *n){
    *n=2;
    if(a){ a[0].dir=TX; strcpy(a[0].aif_name,"mic"); a[1].dir=RX; strcpy(a[1].aif_name,"test");}
    return 0;
}
int agm_aif_set_media_config(uint32_t i,struct agm_media_config *m){assert(i==1 && m->rate==48000);return 0;}
int agm_aif_set_metadata(uint32_t i,uint32_t n,uint8_t *m){return 0;}
int agm_session_set_metadata(uint32_t i,uint32_t n,uint8_t *m){return 0;}
int agm_session_aif_set_metadata(uint32_t i,uint32_t j,uint32_t n,uint8_t *m){return 0;}
int agm_session_aif_connect(uint32_t s,uint32_t i,bool on){assert(state==!on);state=on;return 0;}
int agm_session_open(uint32_t i,enum agm_session_mode m,uint64_t *h){assert(state==1);state=2;*h=77;return 0;}
int agm_session_set_config(uint64_t h,struct agm_session_config *s,struct agm_media_config *m,struct agm_buffer_config *b){assert(h==77 && s->dir==RX && b->size==960);return 0;}
int agm_session_prepare(uint64_t h){return 0;}
int agm_session_start(uint64_t h){state=3;return 0;}
int agm_session_write(uint64_t h,void *b,size_t *n){
    assert(state==3);
    if(getenv("FAIL_WRITE"))return -5;
    if(*n>480)*n=480;
    for(size_t i=0;i<*n/2;i++)assert(abs(((int16_t*)b)[i])<=2048);
    return 0;
}
int agm_session_stop(uint64_t h){assert(state==3);state=2;return 0;}
int agm_session_close(uint64_t h){assert(state==2);state=1;return 0;}
