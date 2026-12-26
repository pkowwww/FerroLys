//! Состояние приложения: пути, настройки, активная страница.
//! Вся память путей/строк живёт в arena до выхода.

const std = @import("std");
const core = @import("core");
const Io = std.Io;

pub const Page = enum(u8) {
    profiles = 0,
    accounts = 1,
    settings = 2,
};

pub const State = struct {
    arena: std.heap.ArenaAllocator,
    io: Io,
    paths: core.FerrolysPaths,
    settings: core.Settings,
    settings_file: []const u8,
    data_dir: []const u8,
    config_dir: []const u8,
    log_dir: []const u8,
    page: Page = .profiles,

    pub fn init(io: Io, environ: std.process.Environ) !State {
        var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
        errdefer arena.deinit();
        const a = arena.allocator();

        const paths = try core.FerrolysPaths.discover(a, environ);
        const settings_file = try paths.settingsFile(a);
        const settings = core.Settings.loadFrom(io, a, settings_file, core.settings.guessLocale(environ));
        core.i18n.setLocale(settings.locale.code());

        return .{
            .arena = arena,
            .io = io,
            .paths = paths,
            .settings = settings,
            .settings_file = settings_file,
            .data_dir = try paths.dataDir(a),
            .config_dir = try paths.configDir(a),
            .log_dir = try paths.logDir(a),
        };
    }

    pub fn deinit(self: *State) void {
        self.arena.deinit();
    }

    pub fn persist(self: *State) void {
        var scratch = std.heap.ArenaAllocator.init(std.heap.page_allocator);
        defer scratch.deinit();
        self.settings.saveTo(self.io, scratch.allocator(), self.settings_file) catch |err| {
            std.log.err("failed to save settings: {s}", .{@errorName(err)});
        };
    }

    pub fn setLocale(self: *State, locale: core.Locale) void {
        if (self.settings.locale == locale) return;
        self.settings.locale = locale;
        core.i18n.setLocale(locale.code());
        self.persist();
    }

    pub fn toggleVerbose(self: *State, value: bool) void {
        if (self.settings.verbose_logging == value) return;
        self.settings.verbose_logging = value;
        self.persist();
    }
};
