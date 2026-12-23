#include <sys/socket.h>
#include <sys/un.h>
#include <sys/stat.h>
#include <unistd.h>
#include <string.h>
#include <stdio.h>

// Only sockets in the user's private M-01 directory may receive reply text or project names.
static inline int m01Recap(const char *dir, const char *name, const char *data) {
    struct stat st;
    if(lstat(dir,&st) || !S_ISDIR(st.st_mode) || st.st_uid!=geteuid() || (st.st_mode & 077)) return -1;
    struct sockaddr_un addr={0};
    addr.sun_family=AF_UNIX;
    addr.sun_len=sizeof(addr);
    if(snprintf(addr.sun_path,sizeof(addr.sun_path),"%s/%s",dir,name)>=sizeof(addr.sun_path)) return -1;
    int fd=socket(AF_UNIX,SOCK_DGRAM,0);
    if(fd<0) return -1;
    if(data) {
        ssize_t n=sendto(fd,data,strlen(data),MSG_DONTWAIT,(struct sockaddr *)&addr,sizeof(addr));
        close(fd);
        return n<0 ? -1:0;
    }
    if(!lstat(addr.sun_path,&st) && S_ISSOCK(st.st_mode) && st.st_uid==geteuid()) unlink(addr.sun_path);
    if(bind(fd,(struct sockaddr *)&addr,sizeof(addr))<0){close(fd);return -1;}
    return fd;
}
