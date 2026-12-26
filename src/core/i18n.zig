//! i18n: все строки UI — в `i18n/*.toml` (en + ru), fallback на en.

const std = @import("std");

const i18n_data = @import("i18n_data");

const en_toml = i18n_data.en;
const ru_toml = i18n_data.ru;

pub const Lang = enum {
    en,
    ru,

    pub fn code(self: Lang) []const u8 {
        return @tagName(self);
    }
};

var current: Lang = .en;

pub fn setLocale(code: []const u8) void {
    current = if (std.mem.eql(u8, code, "ru")) .ru else .en;
}

pub fn currentLocale() Lang {
    return current;
}

/// Перевод по ключу `"section.key"`; отсутствующий ключ возвращает сам ключ.
pub fn tr(key: []const u8) []const u8 {
    return lookup(docFor(current), key) orelse lookup(en_toml, key) orelse key;
}

fn docFor(lang: Lang) []const u8 {
    return switch (lang) {
        .en => en_toml,
        .ru => ru_toml,
    };
}

fn lookup(doc: []const u8, key: []const u8) ?[]const u8 {
    const dot = std.mem.indexOfScalar(u8, key, '.') orelse return null;
    const section = key[0..dot];
    const name = key[dot + 1 ..];

    var in_section = false;
    var it = std.mem.splitScalar(u8, doc, '\n');
    while (it.next()) |raw_line| {
        const line = std.mem.trim(u8, raw_line, " \t\r");
        if (line.len == 0 or line[0] == '#') continue;
        if (line[0] == '[') {
            const end = std.mem.indexOfScalar(u8, line, ']') orelse line.len;
            in_section = std.mem.eql(u8, std.mem.trim(u8, line[1..end], " \t"), section);
            continue;
        }
        if (!in_section) continue;
        const eq = std.mem.indexOfScalar(u8, line, '=') orelse continue;
        if (!std.mem.eql(u8, std.mem.trim(u8, line[0..eq], " \t"), name)) continue;
        const value = std.mem.trim(u8, line[eq + 1 ..], " \t");
        if (value.len < 2 or value[0] != '"') return null;
        const end = std.mem.lastIndexOfScalar(u8, value, '"') orelse return null;
        if (end == 0) return null;
        return value[1..end];
    }
    return null;
}

/// Подстановка `%{name}` в шаблон (одно значение).
pub fn interpolate(buf: []u8, template: []const u8, placeholder: []const u8, value: []const u8) []const u8 {
    var token_buf: [64]u8 = undefined;
    const token = std.fmt.bufPrint(&token_buf, "%{{{s}}}", .{placeholder}) catch return template;
    const at = std.mem.indexOf(u8, template, token) orelse return template;
    return std.fmt.bufPrint(buf, "{s}{s}{s}", .{ template[0..at], value, template[at + token.len ..] }) catch template;
}

test "locales have translations" {
    setLocale("en");
    try std.testing.expectEqualStrings("Profiles", tr("nav.profiles"));
    setLocale("ru");
    try std.testing.expectEqualStrings("Профили", tr("nav.profiles"));
    setLocale("en");
}

test "missing key falls back to key" {
    setLocale("en");
    try std.testing.expectEqualStrings("definitely.absent.key", tr("definitely.absent.key"));
}

test "interpolation" {
    var buf: [128]u8 = undefined;
    const tpl = "Done: %{count} versions";
    try std.testing.expectEqualStrings("Done: 12 versions", interpolate(&buf, tpl, "count", "12"));
}
