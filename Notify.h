#include "Recap.h"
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

#include <Carbon/Carbon.h>
typedef void (*M01Recall)(void);
static OSStatus m01HandleRecall(EventHandlerCallRef next, EventRef event, void *context) {
    EventHotKeyID key;
    if (GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID,
                          NULL, sizeof(key), NULL, &key) != noErr ||
        key.signature != 'M01R' || key.id != 1) return eventNotHandledErr;
    ((M01Recall)context)();
    return noErr;
}
static inline bool m01RegisterRecall(M01Recall callback) {
    EventTypeSpec type = {kEventClassKeyboard, kEventHotKeyPressed};
    EventHotKeyID key = {'M01R', 1};
    EventHotKeyRef ref = NULL;
    if (InstallApplicationEventHandler(m01HandleRecall, 1, &type, (void *)callback, NULL) != noErr) return false;
    return RegisterEventHotKey(kVK_ANSI_M, controlKey | optionKey | cmdKey, key,
                               GetApplicationEventTarget(), 0, &ref) == noErr;
}
