// Per-app injection for the jailbreak's own whitelist (RootHide's
// cn.zqbb.inject.plist), the list the injected systemhook reads at spawn.

#import <UIKit/UIKit.h>

@interface EKRHAppsController : UITableViewController

// `entries` is the whitelist: executable name -> @YES.
- (instancetype)initWithEntries:(NSDictionary *)entries
                    whitelistOn:(BOOL)whitelistOn
                         onSave:(void (^)(NSDictionary *entries))onSave;
@end
