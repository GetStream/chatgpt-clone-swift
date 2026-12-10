#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Touches on the screen, played through XCTest's own event synthesis: the one its taps and
/// drags go through, which its public API keeps to its own pace.
///
/// XCTest plays the touches one after another, each starting about 5 ms after the one before
/// it lifts, whatever time it is given: only the times within a touch are kept. And it plays one
/// script at a time, so a script can only start once the one before it is done, about 0.25 s
/// after its last touch lifts.
@interface TouchScript : NSObject

/// Starts a touch at `point`, in screen points, at `time` seconds.
- (void)downAt:(CGPoint)point time:(NSTimeInterval)time NS_SWIFT_NAME(down(at:time:));

/// Moves the touch to `point` by `time`.
- (void)moveTo:(CGPoint)point time:(NSTimeInterval)time NS_SWIFT_NAME(move(to:time:));

/// Lifts the touch at `time`.
- (void)upAtTime:(NSTimeInterval)time NS_SWIFT_NAME(up(at:));

/// Plays every touch, and returns once the last is done.
- (BOOL)runAndReturnError:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
