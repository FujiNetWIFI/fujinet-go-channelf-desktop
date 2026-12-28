/*
 * settings_test: every pane of the Settings window is laid out cleanly; what applies
 * at once does; changes that wait for the window restart once when it closes;
 * and the controls still work when it is opened again.
 *
 * Copyright (C) 2026 Thomas Cherryhomes
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#import "SettingsWindow.h"
#import "settings/SettingsChecks.h"

#include <string.h>

static void test(BOOL window, NSString *config, NSString *data, NSString *folder)
{
    chfsession_paths paths;
    memset(&paths, 0, sizeof paths);
    paths.config_dir = config.fileSystemRepresentation;
    paths.data_dir = data.fileSystemRepresentation;
    paths.fujinet_lib = "";
    chfsession *session = chfsession_new(&paths);
    check(session != NULL, @"a session");
    if (!session) return;

    __block int restarts = 0, displays = 0, opened = 0;
    ChfSettingsWindow *settings = [[ChfSettingsWindow alloc] initWithSession:session];
    settings.onRestart = ^{ restarts++; };
    settings.onDisplay = ^{ displays++; };
    settings.onControls = ^(BOOL open) { opened += open; };

    __block int imports = 0;
    settings.onImport = ^(BOOL folder) { imports += folder ? 10 : 1; };
    checkPanes(settings, window, folder, @"channelf");
    if (window) {
        [settings showPane:@"Display & Audio"];
        check(choose(settings.pane, @"Square pixels") && displays == 1 &&
              chfsession_get_int(session, "aspect", 0) == 1, @"the aspect ratio applies at once");
        chfsession_set_int(session, "smooth", 1);
        [settings refreshDisplay];
        check(toggle(settings.pane, @"Smooth scaling") && chfsession_get_int(session, "smooth", 1) == 0,
              @"the pane followed the View menu");
        [settings showPane:@"ROMs"];
        check(shows(settings.pane, @"Not imported"), @"a missing ROM says so");
        check(toggle(settings.pane, @"Import\u2026") &&
              toggle(settings.pane, @"Import a Folder\u2026") && imports == 11, @"both Import buttons ask");
        [settings showPane:@"Machine"];
        check(choose(settings.pane, @(chf_bios_choice_name(CHF_BIOS_CHOICE_COUNT - 1))) &&
              chfsession_get_int(session, "bios", 0) == CHF_BIOS_CHOICE_COUNT - 1,
              @"a BIOS can be chosen");
        [settings.window close];
        check(restarts == 1, @"which waited for the window to close");
        restarts = 0;
        [settings.window close];
        check(restarts == 0, @"what applies at once restarts nothing");

        [settings showPane:@"FujiNet"];
        check(toggle(settings.pane, @"Use external FujiNet") && restarts == 0,
              @"nothing restarts while the window is open");
        [settings.window close];
        check(restarts == 1, @"closing restarts once");
        [settings showPane:@"Input"];
        check(toggle(settings.pane, @"Open Controllers") && opened == 1,
              @"the Input pane works after the window was closed");
        [settings.window close];
        check(restarts == 1, @"closing with nothing to apply restarts nothing");
    }
    chfsession_free(session);
}

int main(int argc, const char *argv[])
{
    return settingsTestMain(argc, argv, test);
}
