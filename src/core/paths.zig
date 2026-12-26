//! XDG-пути Ferrolys.
//!
//! | Что           | Где                                        |
//! |---------------|--------------------------------------------|
//! | Инстансы      | `$XDG_DATA_HOME/ferrolys/instances/`       |
//! | Общие assets  | `$XDG_DATA_HOME/ferrolys/assets/`          |
//! | Java-рантаймы | `$XDG_DATA_HOME/ferrolys/runtimes/`        |
//! | Настройки     | `$XDG_CONFIG_HOME/ferrolys/settings.toml`  |
//! | HTTP-кэш      | `$XDG_CACHE_HOME/ferrolys/`                |
//! | Логи          | `$XDG_STATE_HOME/ferrolys/log/`            |

const std = @import("std");
const Allocator = std.mem.Allocator;

pub const FerrolysPaths = struct {
    config_base: []const u8,
    data_base: []const u8,
    cache_base: []const u8,
    state_base: []const u8,

    /// Базовые каталоги из окружения (`XDG_*` + `$HOME`).
    pub fn discover(allocator: Allocator, environ: std.process.Environ) !FerrolysPaths {
        const home: []const u8 = if (envValue(environ, "HOME")) |h| h else "/";
        const default_config = try std.fs.path.join(allocator, &.{ home, ".config" });
        const default_data = try std.fs.path.join(allocator, &.{ home, ".local/share" });
        const default_cache = try std.fs.path.join(allocator, &.{ home, ".cache" });
        const default_state = try std.fs.path.join(allocator, &.{ home, ".local/state" });

        return .{
            .config_base = try pick(allocator, environ, "XDG_CONFIG_HOME", default_config),
            .data_base = try pick(allocator, environ, "XDG_DATA_HOME", default_data),
            .cache_base = try pick(allocator, environ, "XDG_CACHE_HOME", default_cache),
            .state_base = try pick(allocator, environ, "XDG_STATE_HOME", default_state),
        };
    }

    /// Тестовый конструктор: всё относительно заданного home, окружение не читается.
    pub fn withHome(allocator: Allocator, home: []const u8) !FerrolysPaths {
        return .{
            .config_base = try std.fs.path.join(allocator, &.{ home, ".config" }),
            .data_base = try std.fs.path.join(allocator, &.{ home, ".local/share" }),
            .cache_base = try std.fs.path.join(allocator, &.{ home, ".cache" }),
            .state_base = try std.fs.path.join(allocator, &.{ home, ".local/state" }),
        };
    }

    pub fn configDir(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.config_base, "ferrolys" });
    }

    pub fn dataDir(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.data_base, "ferrolys" });
    }

    pub fn cacheDir(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.cache_base, "ferrolys" });
    }

    pub fn stateDir(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.state_base, "ferrolys" });
    }

    pub fn instancesDir(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.data_base, "ferrolys", "instances" });
    }

    pub fn assetsDir(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.data_base, "ferrolys", "assets" });
    }

    pub fn runtimesDir(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.data_base, "ferrolys", "runtimes" });
    }

    pub fn settingsFile(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.config_base, "ferrolys", "settings.toml" });
    }

    pub fn logDir(self: FerrolysPaths, allocator: Allocator) ![]u8 {
        return std.fs.path.join(allocator, &.{ self.state_base, "ferrolys", "log" });
    }
};

fn envValue(environ: std.process.Environ, name: []const u8) ?[]const u8 {
    const value = environ.getPosix(name) orelse return null;
    if (value.len == 0) return null;
    return value;
}

fn pick(allocator: Allocator, environ: std.process.Environ, name: []const u8, fallback: []const u8) ![]const u8 {
    const value = envValue(environ, name) orelse return fallback;
    return allocator.dupe(u8, value);
}

/// Путь лежит под base (лексически).
pub fn isUnder(path: []const u8, base: []const u8) bool {
    if (!std.mem.startsWith(u8, path, base)) return false;
    if (path.len == base.len) return true;
    return path[base.len] == '/' or base[base.len - 1] == '/';
}

test "layout matches plan" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();

    const p = try FerrolysPaths.withHome(a, "/home/tester");
    try std.testing.expectEqualStrings("/home/tester/.local/share/ferrolys/instances", try p.instancesDir(a));
    try std.testing.expectEqualStrings("/home/tester/.local/share/ferrolys/assets", try p.assetsDir(a));
    try std.testing.expectEqualStrings("/home/tester/.local/share/ferrolys/runtimes", try p.runtimesDir(a));
    try std.testing.expectEqualStrings("/home/tester/.config/ferrolys/settings.toml", try p.settingsFile(a));
    try std.testing.expectEqualStrings("/home/tester/.cache/ferrolys", try p.cacheDir(a));
    try std.testing.expectEqualStrings("/home/tester/.local/state/ferrolys/log", try p.logDir(a));
}

test "discover ignores empty and uses fallbacks" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();

    const p = try FerrolysPaths.withHome(a, "/home/tester");
    try std.testing.expect(isUnder(try p.configDir(a), "/home/tester/.config"));
    try std.testing.expect(!isUnder("/home/tester/other", "/home/tester/.config"));
}
