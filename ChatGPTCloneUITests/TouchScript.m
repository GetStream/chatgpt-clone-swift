#import "TouchScript.h"

#import <UIKit/UIKit.h>

// XCTest's event synthesis is not public: these are the selectors XCUIAutomation's classes
// answer to. The classes are looked up by name, so nothing links against them.
@protocol TSPointerEventPath <NSObject>
- (instancetype)initForTouchAtPoint:(CGPoint)point offset:(double)offset;
- (void)moveToPoint:(CGPoint)point atOffset:(double)offset;
- (void)liftUpAtOffset:(double)offset;
@end

@protocol TSSynthesizedEventRecord <NSObject>
- (instancetype)initWithName:(NSString *)name interfaceOrientation:(UIInterfaceOrientation)orientation;
- (void)addPointerEventPath:(id<TSPointerEventPath>)path;
- (BOOL)synthesizeWithError:(NSError **)error;
@end

@implementation TouchScript {
    NSMutableArray<id<TSPointerEventPath>> *_touches;
}

- (instancetype)init {
    if ((self = [super init])) {
        _touches = [NSMutableArray array];
    }
    return self;
}

- (void)downAt:(CGPoint)point time:(NSTimeInterval)time {
    Class pathClass = NSClassFromString(@"XCPointerEventPath");
    NSAssert(pathClass != nil, @"This XCTest has no XCPointerEventPath.");
    [_touches addObject:[(id<TSPointerEventPath>)[pathClass alloc] initForTouchAtPoint:point offset:time]];
}

- (void)moveTo:(CGPoint)point time:(NSTimeInterval)time {
    NSAssert(_touches.count > 0, @"No touch has started.");
    [_touches.lastObject moveToPoint:point atOffset:time];
}

- (void)upAtTime:(NSTimeInterval)time {
    NSAssert(_touches.count > 0, @"No touch has started.");
    [_touches.lastObject liftUpAtOffset:time];
}

- (BOOL)runAndReturnError:(NSError **)error {
    NSAssert(_touches.count > 0, @"No touch has started.");
    Class recordClass = NSClassFromString(@"XCSynthesizedEventRecord");
    NSAssert(recordClass != nil, @"This XCTest has no XCSynthesizedEventRecord.");
    id<TSSynthesizedEventRecord> record = [(id<TSSynthesizedEventRecord>)[recordClass alloc]
        initWithName:@"Touch script" interfaceOrientation:UIInterfaceOrientationPortrait];
    for (id<TSPointerEventPath> touch in _touches) {
        [record addPointerEventPath:touch];
    }
    return [record synthesizeWithError:error];
}

@end
