/*
 * ChfSettingsWindow -- see SettingsWindow.h.
 *
 * Same keys and defaults as the other frontends' Preferences, so a machine
 * configured in one comes up the same in another. The picture, the volume, the
 * right stick and the player a gamepad drives apply at once; the machine, the
 * BIOS and the host options power-cycle the console when the window closes.
 *
 * Copyright (C) 2026 Thomas Cherryhomes
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#import "SettingsWindow.h"

#import "help/HelpWindow.h"

FUJI_SETTINGS_STORE(store, chfsession);
FUJI_SETTINGS_PADS(pads, chfsession);
FUJI_SETTINGS_ROMS(roms, chfsession);

@implementation ChfSettingsWindow {
    chfsession *_session;
    NSGridRow *_machineNote, *_biosNote;
}

+ (NSArray<NSString *> *)paneNames
{
    return @[ @"Machine", @"Display & Audio", @"Input", @"FujiNet", @"ROMs" ];
}

- (instancetype)initWithSession:(chfsession *)session
{
    self = [super initWithSession:session store:&store pads:&pads];
    if (!self) return nil;
    _session = session;
    return self;
}

- (NSButton *)helpButton { return ChfHelpButton(nil); }
- (void)setHelpContext:(NSString *)context
{
    /* one Help topic covers both */
    if ([context isEqual:@"prefs/Display & Audio"]) context = @"prefs/Display";
    ChfSetHelpContext(self.window, context);
}
- (void)resetBindings { chfsession_bindings_reset(_session); }

- (void)set:(NSString *)key value:(int)value
{
    if ([key isEqual:@"right_stick"]) {
        chfsession_set_right_stick(_session, value);
        return;
    }
    if ([key isEqual:@"volume"]) {
        chfsession_set_volume(_session, value);
        return;
    }
    [super set:key value:value];
    if ([key isEqual:@"machine"] || [key isEqual:@"bios"]) [self refreshRoms];
}

/* ---- Machine ------------------------------------------------------------- */

/* What the machine is, and which BIOS the choice would run. */
- (void)refreshRoms
{
    [super refreshRoms];
    if (!self.built) return;
    const int machine = [self get:@"machine" fallback:CHF_MACHINE_CHANNELF];
    [FujiSettingsForm setNote:_machineNote text:chf_machine_is_pal(machine)
        ? @"PAL: the F3850 at 2 MHz, 312 lines, 50 frames a second."
        : @"NTSC: the F3850 at 1.79 MHz, 264 lines, 60.5 frames a second."];
    [FujiSettingsForm setNote:_biosNote text:chfsession_have_bios(_session, machine)
        ? @"A real BIOS is imported and runs at the next power cycle."
        : @"No real BIOS for this choice: the app's stand-in runs (CONFIG and FujiNet apps only). "
          @"Import the BIOS in ROMs for the Videocarts."];
    [self fitWindow];
}

- (NSView *)buildMachinePane
{
    FujiSettingsForm *form = [self form];
    [form addLabel:@"Machine" control:[self popUp:FujiSettingsCountedNames(chf_machine_name, CHF_MACHINE_COUNT)
                                              key:@"machine" fallback:CHF_MACHINE_CHANNELF]];
    _machineNote = [form addNote:@""];
    [form addLabel:@"BIOS" control:[self popUp:FujiSettingsCountedNames(chf_bios_choice_name, CHF_BIOS_CHOICE_COUNT)
                                           key:@"bios" fallback:CHF_BIOS_AUTO]];
    _biosNote = [form addNote:@""];
    [form beginGroup];
    [form addNote:@"These apply with a power cycle when this window closes."];
    return form;
}

/* ---- the others ---------------------------------------------------------- */

- (NSView *)buildDisplayPane
{
    FujiSettingsForm *form = [self form];
    [form addHeading:@"Display"];
    [self addAspects:@[ @"Television (4:3)", @"Square pixels" ] key:@"aspect" smooth:@"smooth" into:form];
    [form addNote:@"These apply at once."];
    [form addHeading:@"Audio"];
    [self addVolumeInto:form];
    [form addNote:@"Applies at once."];
    [form addLabel:nil control:[self box:@"Enable audio" key:@"enable_audio" fallback:1]];
    [form addNote:@"Applies with a power cycle when this window closes."];
    return form;
}

- (NSView *)buildInputPane
{
    FujiSettingsForm *form = [self form];
    [form addLabel:nil control:[self box:@"Right stick works the knob" key:@"right_stick" fallback:1]];
    [self addPads:@[ @"Automatic", @"Player 1", @"Player 2" ] label:@"Plays as" into:form];
    [form addNote:@"These apply at once."];
    [form beginGroup];
    [form addLabel:nil control:[self box:@"Enable gamepads" key:@"enable_gamepad" fallback:1]];
    [form addNote:@"Applies with a power cycle when this window closes."];
    [form beginGroup];
    [self addControlsInto:form];
    return form;
}

- (NSView *)buildFujiNetPane
{
    FujiSettingsForm *form = [self form];
    [form addLabel:nil control:[self box:@"Enable FujiNet" key:@"enable_fujinet" fallback:1]];
    [form beginGroup];
    [self addExternal:@"127.0.0.1:11526" into:form];
    [form addNote:@"Where the other FujiNet listens: its [BOIP] port."];
    [form beginGroup];
    [form addNote:@"These apply with a power cycle when this window closes."];
    [form beginGroup];
    [self addWebUIInto:form];
    return form;
}

- (NSView *)buildRomsPane
{
    FujiSettingsForm *form = [self form];
    [form addNote:@"The console's BIOS is not part of the app. CONFIG and the FujiNet apps run on the "
                  @"app's own stand-in; the Videocarts need the real one. Import your own dumps from "
                  @"files, a zip or a folder; they are recognised by their checksums. A new BIOS takes "
                  @"effect at the next power cycle."];
    [form beginGroup];
    [self addRoms:&roms path:chfsession_roms_path(_session) into:form];
    return form;
}

- (NSView *)buildPane:(NSString *)name
{
    if ([name isEqual:@"Machine"]) return [self buildMachinePane];
    if ([name isEqual:@"Display & Audio"]) return [self buildDisplayPane];
    if ([name isEqual:@"Input"]) return [self buildInputPane];
    if ([name isEqual:@"FujiNet"]) return [self buildFujiNetPane];
    return [self buildRomsPane];
}
@end
