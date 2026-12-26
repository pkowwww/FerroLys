//! Строгая монохромная тема Ferrolys: только чёрный/белый/серые,
//! острые углы, тонкие линии, Inter. Никакого Material Design.

const dvui = @import("dvui");
const assets = @import("assets");

pub const Palette = struct {
    bg: dvui.Color,
    panel: dvui.Color,
    hover: dvui.Color,
    press: dvui.Color,
    line: dvui.Color,
    line_strong: dvui.Color,
    text: dvui.Color,
    muted: dvui.Color,
    dim: dvui.Color,
};

pub const mono = blk: {
    @setEvalBranchQuota(100_000);
    break :blk Palette{
        .bg = dvui.Color.fromHex("#0b0b0b"),
        .panel = dvui.Color.fromHex("#0e0e0e"),
        .hover = dvui.Color.fromHex("#1a1a1a"),
        .press = dvui.Color.fromHex("#242424"),
        .line = dvui.Color.fromHex("#1f1f1f"),
        .line_strong = dvui.Color.fromHex("#343434"),
        .text = dvui.Color.fromHex("#ededed"),
        .muted = dvui.Color.fromHex("#8f8f8f"),
        .dim = dvui.Color.fromHex("#5c5c5c"),
    };
};

pub fn font(size: f32, weight: dvui.Font.Weight, letter_spacing: f32) dvui.Font {
    return dvui.Font.find(.{
        .family = "Inter",
        .size = size,
        .weight = weight,
        .line_height_factor = 1.22,
    }).withLetterSpacing(letter_spacing);
}

const embedded_fonts: []const dvui.Font.Source = &.{
    .{
        .family = dvui.Font.array("Inter"),
        .bytes = assets.inter_regular,
    },
    .{
        .family = dvui.Font.array("Inter"),
        .weight = .bold,
        .bytes = assets.inter_bold,
    },
};

pub const strict: dvui.Theme = blk: {
    @setEvalBranchQuota(4000);
    break :blk .{
        .name = "Ferrolys Strict Monochrome",
        .dark = true,
        .embedded_fonts = embedded_fonts,

        .font_body = dvui.Font.find(.{ .family = "Inter", .size = 11 }),
        .font_heading = dvui.Font.find(.{ .family = "Inter", .size = 11, .weight = .bold }),
        .font_title = dvui.Font.find(.{ .family = "Inter", .size = 20, .weight = .bold }),
        .font_mono = dvui.Font.find(.{ .family = "Inter", .size = 10 }),

        .fill = mono.bg,
        .fill_hover = mono.hover,
        .fill_press = mono.press,
        .text = mono.text,
        .text_select = dvui.Color.fromHex("#3d3d3d"),
        .border = mono.line,

        .focus = mono.muted,
        .corner = .square,

        .control = .{
            .fill = mono.bg,
            .fill_hover = mono.hover,
            .fill_press = mono.press,
            .text = mono.text,
            .border = mono.line_strong,
        },
        .window = .{
            .fill = mono.bg,
            .text = mono.text,
            .border = mono.line,
        },
        .highlight = .{
            .fill = mono.text,
            .fill_hover = mono.text,
            .fill_press = mono.muted,
            .text = mono.bg,
            .text_press = mono.bg,
            .border = mono.text,
        },
        .err = .{
            .fill = mono.text,
            .fill_hover = mono.text,
            .fill_press = mono.muted,
            .text = mono.bg,
            .border = mono.text,
        },
        .app1 = .{ .fill = mono.panel, .text = mono.text, .border = mono.line },
        .app2 = .{ .fill = mono.bg, .text = mono.muted, .border = mono.line },
        .app3 = .{ .fill = mono.text, .text = mono.bg, .border = mono.text },
    };
};
