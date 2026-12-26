//! Настройки: `~/.config/ferrolys/settings.toml`.
//! Неизвестные поля игнорируются, битый файл → значения по умолчанию.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;

const paths_mod = @import("paths.zig");

pub const LOCALES = [_][]const u8{ "en", "ru" };

pub const Locale = enum {
    en,
    ru,

    pub fn code(self: Locale) []const u8 {
        return switch (self) {
            .en => "en",
            .ru => "ru",
        };
    }

    pub fn parse(text: []const u8) ?Locale {
        for (LOCALES) |loc_code| {
            if (std.mem.eql(u8, loc_code, text)) {
                return if (std.mem.eql(u8, loc_code, "ru")) .ru else .en;
            }
        }
        return null;
    }
};

pub const Settings = struct {
    locale: Locale = .en,
    verbose_logging: bool = false,

    /// Значения по умолчанию с угаданной локалью из окружения.
    pub fn defaults(environ: std.process.Environ) Settings {
        return .{ .locale = guessLocale(environ) };
    }

    /// Загрузить из `paths.settings_file()`; при ошибке — defaults.
    pub fn load(io: Io, allocator: Allocator, paths: paths_mod.FerrolysPaths, environ: std.process.Environ) Settings {
        const file = paths.settingsFile(allocator) catch return defaults(environ);
        return loadFrom(io, allocator, file, guessLocale(environ));
    }

    /// Загрузка из конкретного файла (для тестов и приложения).
    pub fn loadFrom(io: Io, allocator: Allocator, file: []const u8, fallback_locale: Locale) Settings {
        var out = Settings{ .locale = fallback_locale };
        const raw = Io.Dir.cwd().readFileAlloc(io, file, allocator, .limited(1024 * 1024)) catch return out;
        defer allocator.free(raw);

        var saw_assignment = false;
        var it = std.mem.splitScalar(u8, raw, '\n');
        while (it.next()) |raw_line| {
            const line = std.mem.trim(u8, raw_line, " \t\r");
            if (line.len == 0 or line[0] == '#' or line[0] == '[') continue;
            const eq = std.mem.indexOfScalar(u8, line, '=') orelse continue;
            saw_assignment = true;
            const key = std.mem.trim(u8, line[0..eq], " \t");
            const value = std.mem.trim(u8, line[eq + 1 ..], " \t");

            if (std.mem.eql(u8, key, "locale")) {
                if (parseQuoted(value)) |text| {
                    if (Locale.parse(text)) |loc| out.locale = loc;
                }
            } else if (std.mem.eql(u8, key, "verbose_logging")) {
                if (std.mem.eql(u8, value, "true")) out.verbose_logging = true else if (std.mem.eql(u8, value, "false")) out.verbose_logging = false;
            }
        }
        if (!saw_assignment) return .{ .locale = fallback_locale };
        return out;
    }

    /// Сохранить в `paths.settings_file()` (атомарно: tmp + rename).
    pub fn save(self: Settings, io: Io, allocator: Allocator, paths: paths_mod.FerrolysPaths) !void {
        const file = try paths.settingsFile(allocator);
        try self.saveTo(io, allocator, file);
    }

    pub fn saveTo(self: Settings, io: Io, allocator: Allocator, file: []const u8) !void {
        if (std.fs.path.dirname(file)) |dir| {
            try Io.Dir.cwd().createDirPath(io, dir);
        }
        const raw = try std.fmt.allocPrint(allocator, "locale = \"{s}\"\nverbose_logging = {s}\n", .{
            self.locale.code(),
            if (self.verbose_logging) "true" else "false",
        });
        const tmp = try std.fmt.allocPrint(allocator, "{s}.tmp", .{file});
        try Io.Dir.cwd().writeFile(io, .{ .sub_path = tmp, .data = raw });
        try Io.Dir.renameAbsolute(tmp, file, io);
    }
};

fn parseQuoted(value: []const u8) ?[]const u8 {
    if (value.len < 2) return null;
    if (value[0] != '"' or value[value.len - 1] != '"') return null;
    return value[1 .. value.len - 1];
}

/// `LC_ALL` → `LC_MESSAGES` → `LANG`; только ru/en, по умолчанию English.
pub fn guessLocale(environ: std.process.Environ) Locale {
    for ([_][]const u8{ "LC_ALL", "LC_MESSAGES", "LANG" }) |name| {
        const value = environ.getPosix(name) orelse continue;
        if (value.len >= 2 and std.ascii.eqlIgnoreCase(value[0..2], "ru")) return .ru;
        if (value.len >= 2 and std.ascii.eqlIgnoreCase(value[0..2], "en")) return .en;
    }
    return .en;
}

test "defaults when file missing" {
    const io = std.testing.io;
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();

    const s = Settings.loadFrom(io, a, "/tmp/ferrolys-does-not-exist.toml", .en);
    try std.testing.expectEqual(Locale.en, s.locale);
    try std.testing.expect(!s.verbose_logging);
}

test "save and load roundtrip" {
    const io = std.testing.io;
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();

    const file = "/tmp/ferrolys-settings-test.toml";
    defer Io.Dir.cwd().deleteFile(io, file) catch {};
    defer Io.Dir.cwd().deleteFile(io, "/tmp/ferrolys-settings-test.toml.tmp") catch {};

    const source = Settings{ .locale = .ru, .verbose_logging = true };
    try source.saveTo(io, a, file);

    const loaded = Settings.loadFrom(io, a, file, .en);
    try std.testing.expectEqual(Locale.ru, loaded.locale);
    try std.testing.expect(loaded.verbose_logging);
}

test "unknown fields and corrupt file are tolerated" {
    const io = std.testing.io;
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();

    const good = "/tmp/ferrolys-settings-good.toml";
    defer Io.Dir.cwd().deleteFile(io, good) catch {};
    try Io.Dir.cwd().writeFile(io, .{ .sub_path = good, .data = "locale = \"ru\"\nfont_family = \"Inter\"\nfuture = 42\n" });
    const loaded = Settings.loadFrom(io, a, good, .en);
    try std.testing.expectEqual(Locale.ru, loaded.locale);

    const bad = "/tmp/ferrolys-settings-bad.toml";
    defer Io.Dir.cwd().deleteFile(io, bad) catch {};
    try Io.Dir.cwd().writeFile(io, .{ .sub_path = bad, .data = "locale = [this is not valid\n" });
    const fallback = Settings.loadFrom(io, a, bad, .en);
    try std.testing.expectEqual(Locale.en, fallback.locale);
}
