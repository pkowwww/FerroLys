//! Ferrolys core — платформенно-независимая логика без UI.
//! UI вызывает только эти функции; ядро не знает про dvui/SDL.

pub const paths = @import("core/paths.zig");
pub const settings = @import("core/settings.zig");
pub const i18n = @import("core/i18n.zig");

pub const FerrolysPaths = paths.FerrolysPaths;
pub const Settings = settings.Settings;
pub const Locale = settings.Locale;

pub const APP_VERSION = "0.1.0";
pub const APP_USER_AGENT = "Ferrolys/" ++ APP_VERSION;

test {
    _ = paths;
    _ = settings;
    _ = i18n;
}
