const std = @import("std");
const dvui = @import("dvui");
const theme = @import("theme.zig");
const state_mod = @import("state.zig");
const ui = @import("ui.zig");

pub const dvui_app: dvui.App = .{
    .config = .{
        .options = .{
            .size = .{ .w = 1120, .h = 740 },
            .min_size = .{ .w = 860, .h = 600 },
            .title = "Ferrolys",
            .app = "Ferrolys",
            .org = "dev.ferrolys",
        },
    },
    .frameFn = frame,
    .initFn = init,
    .deinitFn = deinit,
};
pub const main = dvui.App.main;
pub const panic = dvui.App.panic;

pub const std_options: std.Options = .{
    .logFn = dvui.App.logFn,
    .log_level = .info,
};

var app_state: ?state_mod.State = null;

fn init(win: *dvui.Window) !void {
    win.themeSet(theme.strict);
    const process_init = dvui.App.main_init orelse return error.MissingProcessInit;
    app_state = try state_mod.State.init(process_init.io, process_init.minimal.environ);
}

fn deinit(win: *dvui.Window) void {
    _ = win;
    if (app_state) |*s| {
        s.deinit();
        app_state = null;
    }
}

fn frame() !dvui.App.Result {
    if (app_state) |*s| {
        ui.draw(s);
    }
    return .ok;
}
