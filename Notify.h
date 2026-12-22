#include <notify.h>
#include <CoreGraphics/CoreGraphics.h>
static inline double m01IdleSeconds(void) {
    return CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateCombinedSessionState,kCGAnyInputEventType);
}
#include <libproc.h>
static inline int m01Parent(int pid) {
    struct proc_bsdinfo detail = {0};
    if (pid <= 1 || proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &detail, sizeof(detail)) != sizeof(detail)) return 0;
    return detail.pbi_ppid;
}
