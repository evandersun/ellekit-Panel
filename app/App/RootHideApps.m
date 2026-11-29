// Per-app injection, on the jailbreak's own whitelist.
//
// The roothide-patched systemhook looks at
// <jbroot>/var/mobile/Library/RootHide/cn.zqbb.inject.plist at every spawn:
// while that file exists it injects a process only when the process's
// executable name is one of its keys. `cn.zqbb.inject.system.plist` is the
// separate list of system processes, and is left alone here.

#import "RootHideApps.h"

@interface EKRHAppsController ()
- (NSString *)executableForApp:(id)proxy;
@end

@implementation EKRHAppsController {
    NSMutableDictionary *_entries;
    NSArray *_apps;          // @{ name, exec }
    BOOL _whitelistOn;
    void (^_onSave)(NSDictionary *);
}

- (instancetype)initWithEntries:(NSDictionary *)entries
                    whitelistOn:(BOOL)whitelistOn
                         onSave:(void (^)(NSDictionary *))onSave {
    if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) {
        _entries = [entries mutableCopy] ?: [NSMutableDictionary dictionary];
        _whitelistOn = whitelistOn;
        _onSave = [onSave copy];
    }
    return self;
}

- (NSString *)executableForApp:(id)proxy {
    if ([proxy respondsToSelector:@selector(bundleExecutable)]) {
        NSString *exe = [proxy performSelector:@selector(bundleExecutable)];
        if (exe.length) return exe;
    }
    if ([proxy respondsToSelector:@selector(executableURL)]) {
        NSURL *url = [proxy performSelector:@selector(executableURL)];
        if ([url isKindOfClass:[NSURL class]]) {
            NSString *last = url.lastPathComponent;
            if (last.length) return last;
        }
    }
    return nil;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Whitelist";

    NSMutableArray *rows = [NSMutableArray array];
    Class wsClass = NSClassFromString(@"LSApplicationWorkspace");
    if (wsClass != Nil) {
        id workspace = [wsClass performSelector:@selector(defaultWorkspace)];
        NSArray *installed = [workspace performSelector:@selector(allInstalledApplications)];
        for (id proxy in installed) {
            NSString *name = [proxy performSelector:@selector(localizedName)];
            NSString *exe = [self executableForApp:proxy];
            if (name.length == 0 || exe.length == 0) continue;
            [rows addObject:@{@"name": name, @"exec": exe}];
        }
    }
    [rows sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
    }];
    _apps = rows;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return 1; }

- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s {
    if (!_whitelistOn) {
        return @"RootHide is not in whitelist mode right now (the list file is "
                "missing), so these switches have no effect yet.";
    }
    return @"Only the apps switched on get tweaks; everything else starts "
            "clean. A change applies the next time an app starts.";
}

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    return _apps.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [[UITableViewCell alloc]
        initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    NSDictionary *row = _apps[ip.row];
    NSString *exe = row[@"exec"];

    cell.textLabel.text = row[@"name"];
    cell.detailTextLabel.text = exe;
    cell.detailTextLabel.font = [UIFont monospacedSystemFontOfSize:11
                                                          weight:UIFontWeightRegular];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];

    UISwitch *sw = [[UISwitch alloc] init];
    sw.on = [_entries[exe] boolValue];
    sw.onTintColor = [UIColor systemGreenColor];
    sw.tag = ip.row;
    sw.enabled = _whitelistOn;
    [sw addTarget:self action:@selector(toggle:)
        forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = sw;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    return cell;
}

- (void)toggle:(UISwitch *)sw {
    if (sw.tag < 0 || sw.tag >= (NSInteger)_apps.count) return;
    NSString *exe = _apps[sw.tag][@"exec"];
    if (sw.on) {
        _entries[exe] = @YES;
    } else {
        [_entries removeObjectForKey:exe];
    }
    if (_onSave) _onSave([_entries copy]);
}

@end
