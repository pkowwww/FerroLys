//! Встраивает словари i18n/*.toml в бинарник как модуль.
pub const en: []const u8 = @embedFile("en.toml");
pub const ru: []const u8 = @embedFile("ru.toml");
