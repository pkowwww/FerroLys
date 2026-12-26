//! Встроенные ассеты (шрифты Inter, иконки) как Zig-модуль.
pub const inter_regular: []const u8 = @embedFile("fonts/Inter-Regular.ttf");
pub const inter_bold: []const u8 = @embedFile("fonts/Inter-Bold.ttf");
