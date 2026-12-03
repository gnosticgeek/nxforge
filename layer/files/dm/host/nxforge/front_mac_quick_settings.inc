// NXForge: included by front_mac.m at the place this code stood (it shares that file's statics). Kept out of
// upstream's file so a merge of nxnative meets one #include line. See UPSTREAM.md, Thin fork.
// Quick settings: a sidebar over the right of the game picture (Esc, ⇧⌘G or the Graphics menu opens it; Esc, its close button or Resume game closes it), fullscreen too. The sidebar itself is
// SwiftUI (quick_settings_mac.swift: the system's controls on a Liquid Glass panel); this side opens and closes it, draws the frame-rate counter and loads the mods at launch. Kept per game in the
// user defaults (the app bundle's own domain; the keys name the game for a bare dmhost); a setting the environment names wins over its saved value and is not saved.
// - Graphics & shaders: the present filter (front.h mtl_present_filter_set, nvn_mtl.m), from the next frame, so the game runs on behind the sidebar and shows the change at once.
//   DM_PRESENT_FILTER / DM_PRESENT_FILTER_STRENGTH / DM_PRESENT_SCANLINE in the environment.
// - Performance: a frame-rate counter in a corner of the game picture, the frames put on screen in the last second (nvn_mtl.m mtl_present_count, as on the iPhone). DM_SHOW_FPS=0 / 1.
// - Mods: each folder in ~/Library/Application Support/nxnative/<title ID>/mods is a mod, the game's RomFS files it replaces either in it, in its romfs folder (the layout other
//   Switch tools use) or in Atmosphere's atmosphere/contents/<title ID>/romfs (mod_root). The enabled ones are overlaid on the RomFS at launch in name order, the first one holding a file winning (hle_fs.c DM_ROMFS_OVERLAY, which names them),
//   so a change applies on the next launch. DM_ROMFS_OVERLAY in the environment replaces them.
// - Cheats: this build's Atmosphère cheat file (hle_cheats.c), a switch per cheat, the same rows as the Cheats menu; the host keeps the toggles beside the file (<build ID>.enabled).
// While the sidebar is up the game sees what it sees when its window loses focus: its input is released as under a modal dialog (input_sync with modal set, front_mac_input.h) and its focus state is out of focus (dm_focus_set 2), so a game
// that pauses for the HOME menu pauses; the keyboard goes to the sidebar's controls. The game itself is not suspended, so the filter shows live
static NSString *const g_pfx_title[DM_PFX_N] = {@"Off", @"Sharpen", @"Pixel-perfect", @"CRT", @"CRT-Lottes", @"LCD Grid"};
static NSString *pfx_key(NSString *what) { return [NSString stringWithFormat:@"DMPresentFilter.%@.%s", what, DM_GAME_NAME]; }
static NSString *opt_key(NSString *what) { return [NSString stringWithFormat:@"DMQuickSettings.%@.%s", what, DM_GAME_NAME]; }

static NSString *mods_dir(void) {
    NSURL *u = [NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask].firstObject;
    return [u.path stringByAppendingFormat:@"/nxnative/%s/mods", DM_GAME_ID];
}
static NSArray<NSString *> *mods_list(void) {   // the mod folders, in the order they are overlaid (quick_settings_mac.swift lists them the same way)
    NSMutableArray *r = [NSMutableArray array]; NSString *d = mods_dir();
    if (!d) return r;   // no Application Support folder: no mods
    for (NSString *n in [NSFileManager.defaultManager contentsOfDirectoryAtPath:d error:nil] ?: @[]) {
        BOOL dir = NO;
        if (![n hasPrefix:@"."] && [NSFileManager.defaultManager fileExistsAtPath:[d stringByAppendingPathComponent:n] isDirectory:&dir] && dir) [r addObject:n];
    }
    r = [[r sortedArrayUsingSelector:@selector(localizedStandardCompare:)] mutableCopy];
    // the load order the sidebar's Mods page set (modOrder: names, first loads first); a mod it has not placed yet comes after those, in name order
    NSArray *order = [NSUserDefaults.standardUserDefaults arrayForKey:opt_key(@"modOrder")] ?: @[]; NSMutableArray *o = [NSMutableArray array];
    for (NSString *n in order) if ([n isKindOfClass:NSString.class] && [r containsObject:n] && ![o containsObject:n]) [o addObject:n];
    for (NSString *n in r) if (![o containsObject:n]) [o addObject:n];
    return o;
}
// A mod's RomFS files: its romfs folder, or the one in the Atmosphere layout a mod is usually downloaded in (atmosphere/contents/<title ID>/romfs,
// contents/<title ID>/romfs or <title ID>/romfs, after the NxNative Launcher's mod manager), or else the mod folder itself
static NSString *mod_root(NSString *name) {
    NSString *p = [mods_dir() stringByAppendingPathComponent:name], *tid = @DM_GAME_ID;
    for (NSString *sub in @[@"romfs", [NSString stringWithFormat:@"atmosphere/contents/%@/romfs", tid], [NSString stringWithFormat:@"contents/%@/romfs", tid],
                            [NSString stringWithFormat:@"%@/romfs", tid]]) {
        NSString *rf = [p stringByAppendingPathComponent:sub]; BOOL dir = NO;
        if ([NSFileManager.defaultManager fileExistsAtPath:rf isDirectory:&dir] && dir) return rf;
    }
    return p;
}
static NSSet<NSString *> *g_mods_run;   // the mods this launch overlaid (nil: DM_ROMFS_OVERLAY came from the environment)
static NSArray<NSString *> *g_mods_run_order;   // the same, in the order they were overlaid
static void mods_start(void) {   // main thread, before the guest runs (the game mounts its RomFS later, hle_fs.c h_fs_MountRom)
    if (getenv("DM_ROMFS_OVERLAY")) { LOG("front end: RomFS overlay from DM_ROMFS_OVERLAY; this game's enabled mods are not used"); return; }
    NSArray *want = [NSUserDefaults.standardUserDefaults arrayForKey:opt_key(@"mods")] ?: @[];
    NSMutableArray *roots = [NSMutableArray array]; NSMutableSet *on = [NSMutableSet set]; size_t len = 0;
    for (NSString *n in mods_list()) {
        if (![want containsObject:n]) continue;
        NSString *r = mod_root(n); size_t k = strlen(r.fileSystemRepresentation) + 1;
        if ([r containsString:@":"]) { LOG("[RED] mod '%s' not used: its path has a ':' (the overlay list separator)", n.UTF8String); continue; }
        if (len + k > 4096) { LOG("[RED] mod '%s' and the ones after it not used: the overlay list is full (4,096 bytes of paths)", n.UTF8String); break; }
        [roots addObject:r]; [on addObject:n]; len += k;
    }
    g_mods_run = on; g_mods_run_order = [mods_list() filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSString *n, NSDictionary *b) { (void)b; return [on containsObject:n]; }]];
    if (!roots.count) return;
    setenv("DM_ROMFS_OVERLAY", [roots componentsJoinedByString:@":"].fileSystemRepresentation, 1);
    LOG("front end: %lu mod%s over the RomFS (Quick settings): %s", (unsigned long)roots.count, roots.count == 1 ? "" : "s", [on.allObjects componentsJoinedByString:@", "].UTF8String);
}

#include "front_mac_settings_file.inc"
#include "front_mac_launcher_sync.inc"

@interface DmSettings : NSObject
@property NSView *view; @property NSMutableArray<NSMenuItem *> *items; @property NSTextField *fpsLabel; @property NSTimer *fpsTimer; @property uint64_t fpsN0; @property double fpsT0;
- (void)toggle:(id)sender; - (void)fpsCounter;
@end
static DmSettings *g_opts;
static void qs_close(void) { if (g_menu_open) [g_opts toggle:nil]; }
// Record frame times (Quick settings › Performance, from the next launch; after NX2Apple's FrameTimes.swift, MIT): the host's per-frame timing rows (hle_nvn.c DM_NVN_TSV,
// timing rows only) go to a new file per launch in the game folder's "Frame times" (DM_GAME_FOLDER), else <DM_ROOT>/frame-times (Application Support/nxnative/<title ID>),
// named like the captures. DM_FRAME_TIMES=1 / 0 turns it on or off for one run without saving; a DM_NVN_TSV the environment sets wins over both. scripts/bench.py's
// percentiles, and the NXForge Converter's Builds page sums the newest recording up the same way
static void frame_times_begin(void) {
    if (getenv("DM_NVN_TSV")) return;
    const char *e = getenv("DM_FRAME_TIMES");
    if (!(e ? atoi(e) != 0 : [NSUserDefaults.standardUserDefaults boolForKey:opt_key(@"frameTimes")])) return;
    const char *g = getenv("DM_GAME_FOLDER"), *root = getenv("DM_ROOT");
    NSString *dir = g && *g ? [@(g) stringByAppendingPathComponent:@"Frame times"] : root && *root ? [@(root) stringByAppendingPathComponent:@"frame-times"] : nil;
    if (!dir || ![NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil]) { LOG("[RED] front end: no folder for frame times (DM_GAME_FOLDER and DM_ROOT unset or not writable)"); return; }
    NSDateFormatter *f = [NSDateFormatter new]; f.dateFormat = @"yyyy-MM-dd 'at' HH.mm.ss";
    NSString *name = [[NSString stringWithFormat:@"%s %@.tsv", DM_GAME_NAME, [f stringFromDate:NSDate.date]] stringByReplacingOccurrencesOfString:@"/" withString:@"-"];
    NSString *path = [dir stringByAppendingPathComponent:name];
    setenv("DM_NVN_TSV", path.fileSystemRepresentation, 1); setenv("DM_NVN_TSV_CALLS", "0", 0);
    LOG("front end: recording frame times to %s", path.fileSystemRepresentation);
}
static void qs_toggle(void) { [g_opts toggle:nil]; }
static void qs_fps(void) { [g_opts fpsCounter]; }
static void toast(NSString *msg) { dm_qs_toast((__bridge void *)g_win.contentView, msg.UTF8String); }
// Capture (capture_mac.m): from the sidebar's Capture section, the Capture menu (⇧⌘S, ⇧⌘R) or a controller (front_controller); a toast says where the file went
static NSString *where(NSString *path) {   // a saved file's folder for a toast: its last two folders ("Curse of the Moon › Screenshots")
    NSArray *c = path.stringByDeletingLastPathComponent.pathComponents; NSUInteger n = c.count;
    return n >= 2 ? [NSString stringWithFormat:@"%@ › %@", c[n - 2], c[n - 1]] : path.stringByDeletingLastPathComponent;
}
static int g_paused;
static void qs_pause(int on);
void front_qs_screenshot(void) {
    int was = g_paused; if (was) qs_pause(0);   // the screenshot is the next frame presented: a paused game presents none
    capture_screenshot(DM_GAME_NAME, ^(NSString *path, NSString *err) {
        dispatch_async(dispatch_get_main_queue(), ^{ if (was && g_menu_open) qs_pause(1); dm_qs_captures_changed(); });
        toast(path ? [@"Screenshot saved to " stringByAppendingString:where(path)] : err); });
}
// A quick-save slot's picture (Sidebar 0.9.0): the game as it is now, small, beside the slot's save (quick_settings_mac.swift SaveSlots). A paused game draws its picture once
// more for it (front_qs_live_changed's redraw, its clock still stopped); done on the main thread, ok 0 when no frame came
void front_qs_slot_shot(const char *path, void (*done)(int ok)) {
    capture_picture_to(@(path), 360, ^(NSString *p, NSString *err) { (void)err; dispatch_async(dispatch_get_main_queue(), ^{ done(p != nil); }); });
    front_qs_live_changed();
}
void front_qs_record(void) {
    if (capture_recording()) { capture_record_stop(); toast(@"Saving the recording…"); return; }
    capture_record_start(DM_GAME_NAME, ^(NSString *path, NSString *err) { toast(path ? [@"Recording saved to " stringByAppendingString:where(path)] : err); if (g_menu_open) { dm_qs_refresh(); dm_qs_captures_changed(); } });
    if (capture_recording()) toast(@"Recording — Shift-Command-R stops");
}
int front_qs_recording(void) { return capture_recording(); }
// The Game Boy Advance player's rows (quick_settings_mac.h): none in a Switch game
int front_qs_gba(void) { return 0; }
int front_qs_gba_opt(int which) { (void)which; return 0; }
void front_qs_gba_opt_set(int which, int on) { (void)which; (void)on; }
int front_qs_gba_state(int slot, int op) { (void)slot; (void)op; return 0; }
const char *front_qs_gba_sound(void) { return ""; }
int front_qs_gba_value(int which) { (void)which; return 0; }
void front_qs_gba_value_set(int which, int v) { (void)which; (void)v; }
// Instant replay (capture_mac.m): the sidebar's switch (saved per game, off unless turned on) and Save the last 30 seconds (the Capture menu's ⇧⌘L, or a controller's
// Capture button held: front_mac_pad_nav.inc)
int front_qs_replay(void) { return capture_replay_on(); }
void front_qs_replay_set(int on) {
    [NSUserDefaults.standardUserDefaults setBool:on != 0 forKey:opt_key(@"replay")];
    if (capture_replay_set(on) != (on != 0)) toast(@"Instant replay could not start");
}
void front_qs_replay_save(void) {
    if (!capture_replay_on()) { toast(@"Instant replay is off: turn it on in the sidebar's Capture page"); return; }
    toast(@"Saving the last 30 seconds…");
    capture_replay_save(DM_GAME_NAME, ^(NSString *path, NSString *err) { toast(path ? [@"Replay saved to " stringByAppendingString:where(path)] : err); if (path) dm_qs_captures_changed(); });
}
// Restart game (Quick settings, for the settings that apply at the next launch): the app's launcher (dm/mac/launcher.c) names a file in DM_LAUNCHER_RESTART; the host makes it
// and quits as ⌘Q does, and the launcher, finding the file, starts the host again with the same environment. A bare dmhost has no launcher and no restart
int front_qs_can_restart(void) { const char *e = getenv("DM_LAUNCHER_RESTART"); return e && *e; }
void front_qs_restart(void) {
    const char *rf = getenv("DM_LAUNCHER_RESTART"); if (!rf || !*rf) return;
    int fd = open(rf, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) { LOG("[RED] front end: Restart game: cannot write %s: %s", rf, strerror(errno)); toast(@"Restart did not work: quit and open the game again"); return; }
    close(fd); LOG("front end: Restart game (Quick settings)"); qs_pause(0); [NSApp terminate:nil];
}
// Where captures go, for the Capture section: the folder chosen for this game (saved), or none for the default
const char *front_qs_capture_folder(int video) { return capture_folder(video).fileSystemRepresentation; }
int front_qs_capture_custom(void) { return [NSUserDefaults.standardUserDefaults stringForKey:opt_key(@"captureDir")].length > 0; }
void front_qs_capture_folder_set(const char *dir) {
    NSString *d = dir && *dir ? @(dir) : nil;
    if (d) [NSUserDefaults.standardUserDefaults setObject:d forKey:opt_key(@"captureDir")]; else [NSUserDefaults.standardUserDefaults removeObjectForKey:opt_key(@"captureDir")];
    capture_folder_set(d);
}
// While the sidebar is up the game picture moves aside into the window's left part (front.h mtl_present_inset), sliding with it unless Reduce Motion is on
static float g_inset_now, g_inset_to; static NSTimer *g_inset_timer;
static void inset_to(float share) {
    g_inset_to = share; [g_inset_timer invalidate]; g_inset_timer = nil;
    if (NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion) { g_inset_now = share; mtl_present_inset(share); return; }
    float from = g_inset_now; double t0 = CACurrentMediaTime();
    g_inset_timer = [NSTimer scheduledTimerWithTimeInterval:1 / 120.0 repeats:YES block:^(NSTimer *t) {
        double u = fmin(1, (CACurrentMediaTime() - t0) / 0.25); u = 1 - pow(1 - u, 3);   // ease out over a quarter second
        g_inset_now = from + (g_inset_to - from) * (float)u; mtl_present_inset(g_inset_now);
        if (u >= 1) { [t invalidate]; g_inset_timer = nil; } }];
}
// Pause while open (the sidebar's General page, on unless turned off): once the picture has slid aside, the game stops as when the window is minimized: its sound (dm_audio_suspend),
// its clock (guest_clock_freeze_for, reason 3: the sidebar) and its graphics (dm_gfx_suspend: a submit or present waits). Closing the sidebar, quitting or a screenshot taken from
// it starts it again first. Un-minimizing the window resumes sound and graphics (front_mac.m), so while the sidebar is up they are stopped again after it
static BOOL qs_pause_wanted(void) { id v = [NSUserDefaults.standardUserDefaults objectForKey:opt_key(@"pauseOpen")]; return v ? [v boolValue] : YES; }
static int g_redraw, g_redraw_clock;   // front_qs_live_changed: graphics let through for a moment while paused (and the guest clock with them)
static void qs_pause(int on) {
    if (g_redraw && !on) { g_redraw = 0; g_redraw_clock = 0; }   // resuming lets everything through anyway
    if (on == g_paused) return;
    static int observed;
    if (!observed) { observed = 1;   // after front_mac.m's own observers: those resume, this stops again
        [NSNotificationCenter.defaultCenter addObserverForName:NSWindowDidDeminiaturizeNotification object:g_win queue:nil usingBlock:^(NSNotification *n) { (void)n; if (g_paused) { dm_audio_suspend(1); dm_gfx_suspend(1); } }];
        [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationWillTerminateNotification object:nil queue:nil usingBlock:^(NSNotification *n) { (void)n; qs_pause(0); }];
    }
    g_paused = on;
    if (on) { dm_audio_suspend(1); guest_clock_freeze_for(3, 1); dm_gfx_suspend(1); LOG("front end: game paused while Quick settings is open"); }
    else { if (!g_win.miniaturized) { dm_gfx_suspend(0); dm_audio_suspend(0); } guest_clock_freeze_for(3, 0); LOG("front end: game resumed"); }
}
// Pause once the picture has slid aside and a frame has been presented there (a window macOS has hidden presents nothing meanwhile, so it waits up to 2 s, then pauses anyway)
static void qs_pause_when_aside(int tries) {
    static uint64_t seen;
    if (!g_menu_open || g_peek || !qs_pause_wanted() || g_paused) return;
    if (tries == 0) seen = 0;
    if (g_inset_timer) seen = 0;
    else if (!seen) seen = mtl_present_count() + 1;   // the inset is final: the next present shows it
    if ((seen && mtl_present_count() > seen) || tries >= 40) { qs_pause(1); dm_qs_refresh(); return; }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 50 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ qs_pause_when_aside(tries + 1); });
}
int front_qs_paused(void) { return g_paused; }
// Hold to peek (Sidebar 0.5.0): while held, the sidebar fades out, the picture slides back to the whole window and the game runs (a paused game shows nothing new), its input still
// released, so the player sees what a graphics change did at full size; let go and the sidebar comes back, the picture slides aside and the game pauses again when that is on.
// The header's eye button (quick_settings_mac.swift), P (qs_key) or a controller's top face button (front_mac_pad_nav.inc pad_nav) hold it; g_peek is there
static void qs_peek(int on) {
    if (!g_menu_open || !g_opts.view) on = 0;
    if (on == g_peek) return;
    g_peek = on;
    NSView *v = g_opts.view, *gv = g_win.contentView; BOOL still = NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) { c.duration = still ? 0 : 0.18; v.animator.alphaValue = on ? 0 : 1; } completionHandler:nil];
    if (on) { qs_pause(0); inset_to(0); LOG("front end: Quick settings peek"); }
    else if (g_menu_open) {
        CGFloat W = gv.bounds.size.width, w = v.frame.size.width;
        inset_to(w < W ? (float)(w / W) : 0);
        if (qs_pause_wanted()) qs_pause_when_aside(0);
    }
    if (g_opts.fpsLabel) [g_opts fpsCounter];   // the counter back in its corner while the sidebar has faded
    dm_qs_peeked(on);
}
void front_qs_peek(int on) { qs_peek(on != 0); }
// Hold to compare (Sidebar 0.9.0): while held (the Graphics page's Compare button, C, or a controller's left face button) the game shows full size, as a peek, with the graphics
// settings at their defaults (no CRT, MetalFX on, no HDR, …), so the player sees what their changes do; let go and theirs are back. quick_settings_mac.swift dm_qs_compare
// swaps the settings without saving them; g_compare (front_mac_pad_nav.inc) says one is held
static void qs_compare(int on) {
    if (!g_menu_open || !g_opts.view) on = 0;
    if (on == g_compare) return;
    g_compare = on; dm_qs_compare(on);
}
void front_qs_compare(int on) { qs_compare(on != 0); }
// Keys while the sidebar is up (front_mac.m's key monitor, before its arrow keys): 1 taken here, -1 for the sidebar's text field (the search, the cheats' search) as it is, 0 the
// monitor's own handling (arrows, Return, Tab move the selection). P held peeks, C held compares, / starts a search. While a text field has the typing, Space and the left and right
// arrows are the field's (up, down and Return still move through the search's results)
static int qs_key(NSEvent *e) {
    BOOL typing = [g_win.firstResponder isKindOfClass:NSText.class];
    if (e.keyCode == 35 && e.type == NSEventTypeKeyUp && g_peek && !g_compare) { qs_peek(0); return 1; }   // P let go
    if (e.keyCode == 8 && e.type == NSEventTypeKeyUp && g_compare) { qs_compare(0); return 1; }   // C let go
    if (typing) return e.keyCode == 49 || e.keyCode == 123 || e.keyCode == 124 ? -1 : 0;
    if (e.modifierFlags & (NSEventModifierFlagCommand | NSEventModifierFlagControl | NSEventModifierFlagOption)) return 0;
    if (e.keyCode == 35) { if (e.type == NSEventTypeKeyDown && !e.isARepeat && !g_compare) qs_peek(1); return 1; }   // P
    if (e.keyCode == 8) { if (e.type == NSEventTypeKeyDown && !e.isARepeat) qs_compare(1); return 1; }   // C
    if (e.keyCode == 44) { if (e.type == NSEventTypeKeyDown) dm_qs_search_focus(); return 1; }   // /
    return 0;
}
// Library keeps the game (the sidebar's Library button, quick_settings_mac.swift quitToLibrary): the game pauses at once whatever Pause the game says and the app hides, so the
// NXForge library comes to the front with the game where it was; the library's Resume brings the app back (NSRunningApplication activate), and then the sidebar is as it was left:
// still paused when Pause the game is on, running behind it when off, and org.nxforge.gameResumed (object: the app's path) tells the library. The game keeps its memory meanwhile
static int g_suspended;
void front_qs_suspend(void) {
    if (!g_menu_open) return;
    static int observed;
    if (!observed) { observed = 1;
        [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *n) { (void)n;
            if (!g_suspended) return;
            g_suspended = 0; if (g_menu_open && g_paused && !qs_pause_wanted()) qs_pause(0);
            [NSDistributedNotificationCenter.defaultCenter postNotificationName:@"org.nxforge.gameResumed" object:NSBundle.mainBundle.bundlePath userInfo:nil deliverImmediately:YES];   // the library drops its Resume
            LOG("front end: back from the library"); dm_qs_refresh(); }];
    }
    g_suspended = 1; if (!g_paused) qs_pause(1);
    LOG("front end: kept for the library (paused, the sidebar up)"); dm_qs_refresh();
}
void front_qs_pause_set(int on) {   // the General page's switch, while the sidebar is up: applies at once
    [NSUserDefaults.standardUserDefaults setBool:on != 0 forKey:opt_key(@"pauseOpen")];
    if (g_menu_open) { if (on) qs_pause_when_aside(0); else qs_pause(0); }
}
// A graphics setting changed while the game is paused (quick_settings_mac.swift, any change the present pass shows: filter, strength, scanlines, pixel art, picture size, MetalFX,
// anti-aliasing, HDR highlights, frame interpolation, presets, Put it all back). A paused game presents nothing (dm_gfx_suspend), so the change only showed after Resume or a peek (Sidebar 0.7.1).
// The graphics gate opens for a moment, the game's sound stays off and its clock stays frozen, so the game draws the same moment again through the new setting and is stopped once two
// frames have reached the screen. A game that draws nothing with its clock stopped (none seen in 250 ms) gets its clock for the rest of the moment too, so it moves a few frames on.
// Every change in the moment (a slider dragged) starts the count again; after 1.5 s it stops anyway
static uint64_t g_redraw_from; static double g_redraw_t;
static void qs_redraw_tick(void) {
    if (!g_redraw) return;
    if (!g_paused || !g_menu_open) { g_redraw = 0; return; }
    double el = CACurrentMediaTime() - g_redraw_t; uint64_t n = mtl_present_count() - g_redraw_from;
    if (!n && el > 0.25 && !g_redraw_clock) { g_redraw_clock = 1; guest_clock_freeze_for(3, 0); LOG("front end: paused game drew nothing with its clock stopped; letting its clock run for the redraw"); }
    if ((n >= 2 && el >= 0.1) || el > 1.5) {
        g_redraw = 0; dm_gfx_suspend(1); if (g_redraw_clock) { g_redraw_clock = 0; guest_clock_freeze_for(3, 1); }
        LOG("front end: paused game redrawn with the new setting (%llu frames, %.0f ms)", (unsigned long long)n, el * 1000); return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 30 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ qs_redraw_tick(); });
}
void front_qs_live_changed(void) {
    if (!g_paused || !g_menu_open || g_peek || g_suspended || g_win.miniaturized) return;   // running: the next frame shows it; hidden: nobody sees it
    g_redraw_from = mtl_present_count(); g_redraw_t = CACurrentMediaTime();
    if (g_redraw) return;
    g_redraw = 1; dm_gfx_suspend(0); qs_redraw_tick();
}
// Quieter while open: the game's sound at a quarter of its volume while the sidebar is up and the game is not paused
static void qs_volume_apply(void) {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    float v = [d objectForKey:opt_key(@"volume")] ? [d floatForKey:opt_key(@"volume")] : 1;
    if ([d boolForKey:opt_key(@"muted")]) v = 0;
    if (g_menu_open && [d boolForKey:opt_key(@"duckOpen")]) v *= 0.25f;
    dm_audio_volume_set(v);
}
void front_qs_volume_apply(void) { qs_volume_apply(); }
// Full screen from the Display section
int front_qs_fullscreen(void) { return g_fullscreen; }
void front_qs_fullscreen_toggle(void) { [g_win toggleFullScreen:nil]; }
// Where this game's settings file is ("" when there is none: DM_SETTINGS_FILE=0 or no folder), and my defaults
const char *front_qs_settings_path(void) { NSString *p = settings_file_path(); return p ? p.fileSystemRepresentation : ""; }
const char *front_qs_defaults_path(void) { NSString *p = defaults_file_path(); return p ? p.fileSystemRepresentation : ""; }
int front_qs_defaults_exist(void) { NSString *p = defaults_file_path(); return p && [NSFileManager.defaultManager fileExistsAtPath:p]; }
static void settings_apply(int start);
void front_qs_defaults_save(void) { settings_file_write_to(defaults_file_path(), 1); toast(@"Saved as my defaults for every game"); }
void front_qs_defaults_use(void) {
    if (!settings_file_read(defaults_file_path(), 1)) { toast(@"No defaults saved yet"); return; }
    settings_apply(0); settings_file_write(); toast(@"My defaults applied to this game");
}
@implementation DmSettings
- (BOOL)fpsOn {
    const char *e = getenv("DM_SHOW_FPS"); if (e) return atoi(e) != 0;
    return [NSUserDefaults.standardUserDefaults boolForKey:opt_key(@"fps")];
}
// The frame-rate counter, in the chosen corner of the game view, under the sidebar
- (void)fpsCounter {
    if (!self.fpsOn) { [self.fpsTimer invalidate]; self.fpsTimer = nil; [self.fpsLabel removeFromSuperview]; self.fpsLabel = nil; return; }
    NSView *gv = g_win.contentView;
    if (!self.fpsLabel) {
        NSTextField *l = [NSTextField labelWithString:@"-- FPS · --.- ms"]; l.font = [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightSemibold]; l.textColor = NSColor.whiteColor;
        NSShadow *sh = [NSShadow new]; sh.shadowColor = [NSColor colorWithWhite:0 alpha:0.8]; sh.shadowBlurRadius = 2; sh.shadowOffset = NSMakeSize(0, -1); l.shadow = sh;
        if (self.view.superview) [gv addSubview:l positioned:NSWindowBelow relativeTo:self.view]; else [gv addSubview:l];
        self.fpsLabel = l; self.fpsN0 = mtl_present_count(); self.fpsT0 = CACurrentMediaTime();
        __weak DmSettings *me = self;
        self.fpsTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *t) {
            (void)t; DmSettings *s = me; if (!s) return;
            uint64_t n = mtl_present_count(); double now = CACurrentMediaTime();
            double fps = (n - s.fpsN0) / (now - s.fpsT0);
            if (now - s.fpsT0 < 1.5) s.fpsLabel.stringValue = [NSUserDefaults.standardUserDefaults boolForKey:opt_key(@"fpsMs")] && fps > 0   // a longer span was a stall (minimized): no reading
                ? [NSString stringWithFormat:@"%.0f FPS · %.1f ms", fps, 1000 / fps] : [NSString stringWithFormat:@"%.0f FPS", fps];
            s.fpsN0 = n; s.fpsT0 = now;
        }];
        LOG("front end: frame-rate counter on");
    }
    [self.fpsLabel sizeToFit];
    int c = (int)MIN(MAX([NSUserDefaults.standardUserDefaults integerForKey:opt_key(@"fpsPos")], 0), 3);
    NSSize b = gv.bounds.size, s = self.fpsLabel.frame.size; s.width += 24;   // room for wider readings
    // A right-hand corner while the sidebar is up: beside the panel instead of under it (Sidebar 0.9.0), back in the corner when it closes or fades for a peek
    CGFloat right = g_menu_open && !g_peek && self.view.superview == gv ? NSMinX(self.view.frame) + 6 : b.width - 12;
    self.fpsLabel.frame = NSMakeRect(c & 1 ? right - s.width : 12, c & 2 ? 10 : b.height - s.height - 10, s.width, s.height);
    self.fpsLabel.alignment = c & 1 ? NSTextAlignmentRight : NSTextAlignmentLeft;
    self.fpsLabel.autoresizingMask = (c & 1 ? NSViewMinXMargin : NSViewMaxXMargin) | (c & 2 ? NSViewMaxYMargin : NSViewMinYMargin);
}
- (void)toggle:(id)sender {
    (void)sender;
    if (!g_menu_open) {
        if (!self.view) {
            NSString *run = g_mods_run ? [g_mods_run_order componentsJoinedByString:@"\n"] : nil;   // in load order
            self.view = (__bridge_transfer NSView *)dm_qs_make(DM_GAME_NAME, mods_dir().fileSystemRepresentation, run.UTF8String, qs_close, qs_fps);
            self.view.autoresizingMask = NSViewMinXMargin | NSViewHeightSizable;
            NSView *gv = g_win.contentView; gv.postsFrameChangedNotifications = YES;
            [NSNotificationCenter.defaultCenter addObserverForName:NSViewFrameDidChangeNotification object:gv queue:nil usingBlock:^(NSNotification *n) {   // a resize while it is up: the picture keeps beside it
                (void)n; if (!g_menu_open || g_inset_timer || g_peek) return; CGFloat W = gv.bounds.size.width, sw = self.view.frame.size.width;
                g_inset_now = g_inset_to = sw < W ? (float)(sw / W) : 0; mtl_present_inset(g_inset_now); }];
        }
        NSView *gv = g_win.contentView; CGFloat w = MIN(460, gv.bounds.size.width);
        self.view.frame = NSMakeRect(gv.bounds.size.width - w, 0, w, gv.bounds.size.height);
        if (settings_file_changed() && settings_file_read(settings_file_path(), 0)) { settings_apply(0); settings_file_write(); toast(@"Settings file read again"); }   // edited while the game ran
        dm_qs_opened(g_open_by_pad); dm_qs_refresh();
        [gv addSubview:self.view]; g_menu_open = 1; if (self.fpsLabel) [self fpsCounter];
        inset_to(w < gv.bounds.size.width ? (float)(w / gv.bounds.size.width) : 0);   // a sidebar as wide as the window covers the game instead
        input_sync(g_win.isKeyWindow, g_win.miniaturized, 1); dm_focus_set(2);   // as when the window loses focus: nothing stays held, and a game that pauses for the HOME menu pauses
        qs_volume_apply();
        if (qs_pause_wanted()) qs_pause_when_aside(0);
        LOG("front end: Quick settings open");
    } else {
        qs_pause(0);
        if (g_compare) qs_compare(0);   // the player's own graphics again before the sidebar goes
        if (g_peek) { g_peek = 0; self.view.alphaValue = 1; dm_qs_peeked(0); }
        [self.view removeFromSuperview]; g_menu_open = 0; if (self.fpsLabel) [self fpsCounter]; inset_to(0); g_pad_quiet = 1; g_assign = -1; qs_volume_apply();
        [g_win makeFirstResponder:g_win.contentView];
        input_sync(g_win.isKeyWindow, g_win.miniaturized, g_text_box); if (g_win.isKeyWindow) dm_focus_set(1);   // not key: the window's becoming key resumes them
        LOG("front end: Quick settings closed");
    }
}
- (void)pickItem:(NSMenuItem *)it {
    float k; mtl_present_filter(&k); mtl_present_filter_set((int)it.tag, k);
    if (!getenv("DM_PRESENT_FILTER")) { NSUserDefaults *d = NSUserDefaults.standardUserDefaults; [d setInteger:it.tag forKey:pfx_key(@"mode")]; [d setFloat:k forKey:pfx_key(@"strength")]; }
    if (g_menu_open) dm_qs_refresh();
}
- (BOOL)validateMenuItem:(NSMenuItem *)it {   // check marks: the filter now, and the sidebar while it is up
    if (it.action == @selector(toggle:)) it.state = g_menu_open ? NSControlStateValueOn : NSControlStateValueOff;
    else if (it.action == @selector(record:)) it.title = capture_recording() ? @"Stop Recording" : @"Start Recording";
    else if (it.action == @selector(pickItem:)) it.state = it.tag == mtl_present_filter(NULL) ? NSControlStateValueOn : NSControlStateValueOff;
    return YES;
}
- (void)screenshot:(id)sender { (void)sender; front_qs_screenshot(); }
- (void)record:(id)sender { (void)sender; front_qs_record(); if (g_menu_open) dm_qs_refresh(); }
- (void)replaySave:(id)sender { (void)sender; front_qs_replay_save(); }
- (void)slotSave:(NSMenuItem *)it { dm_qs_slot_save((int)it.tag); }
- (void)slotLoad:(NSMenuItem *)it { dm_qs_slot_load((int)it.tag); }
- (void)menuIn:(NSMenu *)bar {
    NSMenu *gm = [[NSMenu alloc] initWithTitle:@"Graphics"]; self.items = [NSMutableArray array];
    [[bar addItemWithTitle:@"Graphics" action:nil keyEquivalent:@""] setSubmenu:gm];
    for (int i = 0; i < DM_PFX_N; i++) {
        if (i != DM_PFX_OFF && i != DM_PFX_CRT) continue;   // the player picks off or CRT; the others stay for DM_PRESENT_FILTER
        NSMenuItem *it = [gm addItemWithTitle:[NSString stringWithFormat:@"Filter: %@", g_pfx_title[i]] action:@selector(pickItem:) keyEquivalent:@""];
        it.target = self; it.tag = i; [self.items addObject:it];
    }
    [gm addItem:NSMenuItem.separatorItem];
    NSMenuItem *it = [gm addItemWithTitle:@"Quick Settings" action:@selector(toggle:) keyEquivalent:@"g"];   // ⇧⌘G (and Esc in the game window), checked while the sidebar is up (validateMenuItem)
    it.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagShift; it.target = self;
    NSMenu *cm = [[NSMenu alloc] initWithTitle:@"Capture"];   // ⇧⌘S and ⇧⌘R: ⌘ shortcuts never reach the game
    [[bar addItemWithTitle:@"Capture" action:nil keyEquivalent:@""] setSubmenu:cm];
    NSMenuItem *sh = [cm addItemWithTitle:@"Take Screenshot" action:@selector(screenshot:) keyEquivalent:@"s"], *rc = [cm addItemWithTitle:@"Start Recording" action:@selector(record:) keyEquivalent:@"r"];
    NSMenuItem *rp = [cm addItemWithTitle:@"Save the Last 30 Seconds" action:@selector(replaySave:) keyEquivalent:@"l"];   // Instant replay; says so when it is off
    for (NSMenuItem *x in @[sh, rc, rp]) { x.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagShift; x.target = self; }
    // Quick-save slots (quick_settings_mac.swift SaveSlots): ⌘1–⌘3 save the game's save into a slot, ⌥⌘1–⌥⌘3 load one (pressed twice; the game restarts)
    NSMenu *sm = [[NSMenu alloc] initWithTitle:@"Save Slots"];
    [[bar addItemWithTitle:@"Save Slots" action:nil keyEquivalent:@""] setSubmenu:sm];
    for (int load = 0; load < 2; load++) {
        if (load) [sm addItem:NSMenuItem.separatorItem];
        for (int n = 1; n <= 3; n++) {
            NSMenuItem *x = [sm addItemWithTitle:[NSString stringWithFormat:load ? @"Load Slot %d" : @"Save to Slot %d", n] action:load ? @selector(slotLoad:) : @selector(slotSave:)
                                   keyEquivalent:[NSString stringWithFormat:@"%d", n]];
            x.keyEquivalentModifierMask = NSEventModifierFlagCommand | (load ? NSEventModifierFlagOption : 0); x.target = self; x.tag = n;
        }
    }
    // After a slot was loaded (the launcher swapped it in before this start: DM_SLOT_LOADED is the slot's folder, or "!" and why it could not), say so once the window is up
    const char *sl = getenv("DM_SLOT_LOADED");
    if (sl && *sl) {
        NSString *msg = *sl == '!' ? [@"The slot was not loaded: " stringByAppendingString:@(sl + 1)]
                                   : [NSString stringWithFormat:@"Loaded slot %@", @(sl).stringByDeletingLastPathComponent.lastPathComponent];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ toast(msg); });
    }
    g_opts = self; g_menu_toggle = qs_toggle; [self fpsCounter];
}
@end
// The saved settings put to work: at launch (start: also the mods, the capture folder and anisotropic filtering, which take effect only then), and after the settings file or
// my defaults were read while the game runs. A setting the environment names wins over its saved value
static void settings_apply(int start) {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    if (start) {
        mods_start();
        capture_folder_set([d stringForKey:opt_key(@"captureDir")]);
        // Anisotropic filtering: 16x unless this game's saved choice says otherwise (the Mac has the GPU time to spare; "Game default" is saved as 0). Taken at the game's first sampler: before the guest runs
        if (!getenv("DM_ANISO")) mtl_aniso_set([d objectForKey:opt_key(@"aniso")] ? (int)[d integerForKey:opt_key(@"aniso")] : 16);
    } else if (!getenv("DM_ANISO")) mtl_aniso_set([d objectForKey:opt_key(@"aniso")] ? (int)[d integerForKey:opt_key(@"aniso")] : 16);   // logs that it applies at the next launch
    controls_load();
    // Upscaling: MetalFX unless the settings window's saved choice (launcher.DM_PRESENT_UPSCALE, which Quick settings writes too) says off. The window puts it into the environment too,
    // but only the launch environment and env.txt fix it (env_fixed): a Restart game, which starts with the same environment, keeps a change the sidebar made
    if (!env_fixed("DM_PRESENT_UPSCALE")) { NSString *u = [d stringForKey:@"launcher.DM_PRESENT_UPSCALE"]; mtl_present_upscale_set(u ? [u isEqualToString:@"metalfx"] : 1); }
    if (!env_fixed("DM_PRESENT_AA")) mtl_present_aa_set([d objectForKey:opt_key(@"aa")] ? (int)[d integerForKey:opt_key(@"aa")] : DM_PAA_OFF);
    if (capture_replay_on() != [d boolForKey:opt_key(@"replay")]) capture_replay_set([d boolForKey:opt_key(@"replay")]);   // Instant replay: off unless saved on
    // EDR highlights: off unless this game's saved choice says on; strength 50 % unless saved (present_edr.inc)
    if (!env_fixed("DM_PRESENT_EDR")) mtl_present_edr_set([d boolForKey:opt_key(@"edr")]);
    if (!env_fixed("DM_PRESENT_EDR_STRENGTH")) mtl_present_edr_strength_set([d objectForKey:opt_key(@"edrStrength")] ? (int)lround([d doubleForKey:opt_key(@"edrStrength")] * 100) : 50);
    // Frame interpolation: off unless this game's saved choice says on or auto (frame_interp.inc)
    if (!env_fixed("DM_PRESENT_INTERP")) mtl_present_interp_set((int)[d integerForKey:opt_key(@"interp")]);
    // Pixel art: auto (on once the picture shows a steady pixel grid) unless this game's saved choice says otherwise (pixel_art.inc)
    if (!env_fixed("DM_PIXEL_ART")) mtl_present_pixel_set([d objectForKey:opt_key(@"pixel")] ? (int)[d integerForKey:opt_key(@"pixel")] : DM_PIXEL_AUTO);
    if (!getenv("DM_PRESENT_SCALE")) mtl_present_scale_set([d objectForKey:opt_key(@"scale")] ? (int)[d integerForKey:opt_key(@"scale")] : DM_PSCALE_FIT);
    // Border fill (border_fill.inc): black bars unless this game's saved choice says glow or art. The art is the game's wide art, else its box front, from the media
    // folder NXForge keeps beside the app ("media", or "<App> media" in a folder shared by several apps), else a banner in the app itself; none: art is glow
    if (!getenv("DM_PRESENT_BORDER")) mtl_present_border_set((int)[d integerForKey:opt_key(@"border")]);
    { NSString *app = NSBundle.mainBundle.bundlePath, *dir = app.stringByDeletingLastPathComponent, *own = app.lastPathComponent.stringByDeletingPathExtension, *art = nil;
      NSMutableArray<NSString *> *tries = [NSMutableArray array];
      for (NSString *m in @[@"media", [own stringByAppendingString:@" media"]]) for (NSString *n in @[@"wide-art.jpg", @"wide-art.png", @"cover-front.jpg", @"cover-front.png"])
          [tries addObject:[[dir stringByAppendingPathComponent:m] stringByAppendingPathComponent:n]];
      for (NSString *n in @[@"dm/banner.jpg", @"dm/banner.png"]) [tries addObject:[(NSBundle.mainBundle.resourcePath ?: app) stringByAppendingPathComponent:n]];
      for (NSString *f in tries) if (!art && [NSFileManager.defaultManager fileExistsAtPath:f]) art = f;
      mtl_present_border_art(art.fileSystemRepresentation); }
    qs_volume_apply();
    if (!getenv("DM_PRESENT_SCANLINE")) mtl_present_scanline_set([d objectForKey:pfx_key(@"scanline")] ? (int)[d integerForKey:pfx_key(@"scanline")] : 0);
    if (!start && g_opts) [g_opts fpsCounter];
    if (getenv("DM_PRESENT_FILTER")) return;
    if (![d objectForKey:pfx_key(@"mode")]) { if (!start) mtl_present_filter_set(DM_PFX_OFF, 0.5f); return; }
    int m = (int)[d integerForKey:pfx_key(@"mode")]; if (m != DM_PFX_CRT) m = DM_PFX_OFF;   // a choice saved before Sharpen, Pixel-perfect, CRT-Lottes and LCD Grid left the menus: off
    float k = [d objectForKey:pfx_key(@"strength")] ? [d floatForKey:pfx_key(@"strength")] : 0.5f;
    mtl_present_filter_set(m, k); LOG("front end: present filter from the saved choice for this game (Quick settings)");
}
static void graphics_start(void) {   // main thread, before the guest runs: the settings file, then the saved filter, anisotropic filtering, upscaling, anti-aliasing, volume, controls and mods
    settings_file_start();
    launcher_sync(1); launcher_sync_watch();   // what the settings window changed, then the window's store kept in step with the sidebar (front_mac_launcher_sync.inc)
    settings_apply(1);
}
const char *front_qs_title_id(void) { return DM_GAME_ID; }   // the save backups' manifest and the mods' Atmosphere folders
void front_qs_toast_text(const char *msg) { toast(@(msg)); }
// Undo this session (quick_settings_mac.swift undoSession): the user defaults are back as the game started them; put them to work and write the settings file, as after reading it
void front_qs_settings_reapply(void) { settings_apply(0); settings_file_write(); }   // the sidebar's own toasts (a save backed up, a capture copied)
// GPU memory at the driver's low-water mark with the game slow (nvn_mtl.m guard_low_tick, from its timer's thread): macOS's GPU driver frees at every command buffer from about half
// the working set, and the game drops to about 10 fps (Ocarina of Time in Hyrule Field after 15 minutes, 24 GB M4 Pro). Nothing the player can change in the run brings it back,
// so a toast that stays 8 seconds says what does, and the sidebar's Performance page keeps the note
void front_gpu_memory_low(unsigned long long used_mb, unsigned long long low_mb) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!g_win) return;
        LOG("front end: GPU memory is nearly full and the game is slow; telling the player");
        dm_qs_toast_long((__bridge void *)g_win.contentView, "GPU memory is nearly full, so the game is slow. Save and restart the game to free it.", 8);
        dm_qs_gpu_memory_low(used_mb, low_mb);
    });
}
