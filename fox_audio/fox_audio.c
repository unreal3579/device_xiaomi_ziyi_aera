// SPDX-License-Identifier: Apache-2.0
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <dlfcn.h>
#include "agm_api.h"

#define API(X) X(init) X(deinit) X(get_aif_info_list) X(aif_set_media_config) \
 X(aif_set_metadata) X(session_set_metadata) X(session_aif_set_metadata) \
 X(session_aif_connect) X(session_open) X(session_set_config) X(session_prepare) \
 X(session_start) X(session_write) X(session_stop) X(session_close)
#define FIELD(n) __typeof__(&agm_##n) n;
static struct { API(FIELD) } ag;
static int load(void) {
    void *lib = dlopen("libagm.so", RTLD_NOW | RTLD_LOCAL);
    if (!lib) { fprintf(stderr, "%s\n",dlerror()); return 1; }
#define LOAD(n) if (!(ag.n = dlsym(lib,"agm_" #n))) { fprintf(stderr,"%s\n",dlerror()); return 1; }
    API(LOAD)
    return 0;
}

static uint32_t le(const unsigned char *p) {
    return p[0] | p[1]<<8 | p[2]<<16 | (uint32_t)p[3]<<24;
}
enum { PERIOD=960, LIMIT=48000*2*10 };
static unsigned char pcm[LIMIT+PERIOD*6];
static size_t bytes;
static int wave(const char *file) {
    FILE *f=fopen(file,"rb");
    if (!f) { perror(file); return 1; }
    unsigned char b[16];
    int ok=0, fmt=0;
    if (fread(b,1,12,f)!=12 || memcmp(b,"RIFF",4) || memcmp(b+8,"WAVE",4)) goto end;
    uint32_t left=le(b+4);
    if (left<4 || left>LIMIT+65536) goto end;
    left-=4;
    while (left>=8 && fread(b,1,8,f)==8) {
        uint32_t n=le(b+4);
        if (n>left-8 || n+(n&1)>left-8) break;
        left-=8+n+(n&1);
        if (!memcmp(b,"fmt ",4)) {
            if (n<16 || fread(b,1,16,f)!=16 || le(b)!=0x10001 ||
                le(b+4)!=48000 || le(b+8)!=96000 || le(b+12)!=0x100002) break;
            fmt=1;
            n-=16;
        } else if (!memcmp(b,"data",4)) {
            if (!fmt || !n || n>LIMIT || n%2 || fread(pcm,1,n,f)!=n) break;
            // Attenuate by 24 dB. Pad with silence to flush queued audio.
            for (size_t i=0;i<n;i+=2) {
                int16_t v;
                memcpy(&v,pcm+i,2);
                v/=16;
                memcpy(pcm+i,&v,2);
            }
            bytes=((n+PERIOD-1)/PERIOD+5)*PERIOD;
            printf("PCM mono 48000 S16_LE, %u bytes\n",n);
            ok=1;
            break;
        }
        if (fseek(f,n+(n&1),SEEK_CUR)) break;
    }
end:
    fclose(f);
    if (!ok) fprintf(stderr,"Expected PCM RIFF WAV mono 48 kHz 16 bit, <=10s\n");
    return !ok;
}

// AGM serialized metadata: GKV count + pairs, CKV count + pairs, property id + count + values.
struct meta { uint32_t w[256], len; };
static int readmeta(const char *file, struct meta *m) {
    FILE *f=fopen(file,"rb");
    if (!f) { perror(file); return 1; }
    size_t n=fread(m->w,1,sizeof(m->w),f);
    int bad=fgetc(f)!=EOF || ferror(f);
    fclose(f);
    if (bad || n%4 || n<16) return 1;
    m->len=n;
    n/=4;
    size_t i=0;
    for (int k=0;k<2;k++) {
        if (i>=n || m->w[i]>48) return 1;
        i+=1+2*m->w[i];
    }
    return i+2>n || m->w[i+1]!=n-i-2;
}
#define TRY(call) do { int e=ag.call; if(e){fprintf(stderr,#call " returned %d\n",e);goto done;} } while(0)
#define CLEAN(call) do { int e=ag.call; if(e){fprintf(stderr,#call " returned %d\n",e);rc=1;} } while(0)
int main(int argc,char **argv) {
    setbuf(stdout,NULL);
    int probe=argc==2 && !strcmp(argv[1],"--probe");
    int check=argc==3 && !strcmp(argv[1],"--check");
    int play=argc==10 && !strcmp(argv[1],"--play");
    if (!probe && !check && !play) {
        fprintf(stderr,"fox_audio --probe | --check WAV | --play WAV RX_NAME SID BE_CHANNELS BE_BITS DEVICE.bin STREAM.bin LINK.bin|-\n");
        return 2;
    }
    if (!probe && wave(argv[2])) return 2;
    if (check) return 0;
    struct meta dev={0},stream={0},linkmd={0};
    unsigned sid=0;
    struct agm_media_config media={48000,1,AGM_FORMAT_PCM_S16_LE,AGM_DATA_FORMAT_FIXED_POINT};
    struct agm_media_config be=media;
    if (play) {
        char *end;
        unsigned long num=strtoul(argv[4],&end,10);
        if (!*argv[4] || *end || num>255) return 2;
        sid=num;
        if (!strcmp(argv[5],"2")) be.channels=2;
        else if (strcmp(argv[5],"1")) return 2;
        if (!strcmp(argv[6],"24")) be.format=AGM_FORMAT_PCM_S24_LE;
        else if (!strcmp(argv[6],"32")) be.format=AGM_FORMAT_PCM_S32_LE;
        else if (strcmp(argv[6],"16")) return 2;
        if (readmeta(argv[7],&dev) || readmeta(argv[8],&stream) ||
            (strcmp(argv[9],"-") && readmeta(argv[9],&linkmd))) {
            fprintf(stderr,"Invalid AGM metadata\n"); return 2;
        }
    }
    if (load()) return 1;
    int rc=1,connected=0,opened=0,started=0;
    uint64_t h=0;
    size_t n=0;
    unsigned id=~0u;
    struct aif_info *list=NULL;
    struct agm_session_config cfg={.dir=RX,.sess_mode=AGM_SESSION_DEFAULT,.data_mode=AGM_DATA_BLOCKING};
    struct agm_buffer_config buf={.count=4,.size=PERIOD};
    puts("agm_init");
    int err=ag.init();
    if (err) { fprintf(stderr,"agm_init returned %d\n",err); return 1; }
    TRY(get_aif_info_list(NULL,&n));
    if (!n || n>4096 || !(list=calloc(n,sizeof(*list)))) { puts("No usable AIF list"); goto done; }
    size_t cap=n;
    TRY(get_aif_info_list(list,&n));
    if (n>cap) goto done;
    for (unsigned i=0;i<n;i++) {
        printf("%u %s %.*s\n",i,list[i].dir==RX?"RX":"TX",AIF_NAME_MAX_LEN,list[i].aif_name);
        if (play && list[i].dir==RX && strlen(argv[3])<AIF_NAME_MAX_LEN &&
            !strncmp(argv[3],list[i].aif_name,AIF_NAME_MAX_LEN)) id=i;
    }
    if (probe) { rc=0; goto done; }
    if (id==~0u) { puts("Requested RX missing"); goto done; }
    TRY(aif_set_media_config(id,&be));
    TRY(aif_set_metadata(id,dev.len,(uint8_t*)dev.w));
    TRY(session_set_metadata(sid,stream.len,(uint8_t*)stream.w));
    if (linkmd.len) TRY(session_aif_set_metadata(sid,id,linkmd.len,(uint8_t*)linkmd.w));
    TRY(session_aif_connect(sid,id,true));
    connected=1;
    TRY(session_open(sid,AGM_SESSION_DEFAULT,&h));
    opened=1;
    TRY(session_set_config(h,&cfg,&media,&buf));
    TRY(session_prepare(h));
    TRY(session_start(h));
    started=1;
    for (size_t i=0;i<bytes;) {
        size_t count=PERIOD-i%PERIOD;
        TRY(session_write(h,pcm+i,&count));
        if (!count || count>PERIOD-i%PERIOD || count%2) { puts("Bad write size"); goto done; }
        i+=count;
    }
    usleep(60000);
    puts("AGM accepted PCM");
    rc=0;
done:
    if (started) CLEAN(session_stop(h));
    if (opened) CLEAN(session_close(h));
    if (connected) CLEAN(session_aif_connect(sid,id,false));
    CLEAN(deinit());
    free(list);
    return rc;
}
