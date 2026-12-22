#include <notify.h>
#include <CoreGraphics/CoreGraphics.h>
static inline double m01IdleSeconds(void) {
    return CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateCombinedSessionState,kCGAnyInputEventType);
}
