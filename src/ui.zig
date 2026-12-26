//! Минималистичный монохромный интерфейс Ferrolys на dvui.
//! Только чёрный/белый/серые, тонкие линии, Inter, без лишних элементов и капса.

const std = @import("std");
const dvui = @import("dvui");
const core = @import("core");
const theme = @import("theme.zig");
const state_mod = @import("state.zig");
const State = state_mod.State;

const c = theme.mono;
const tr = core.i18n.tr;

const version_text = "v" ++ core.APP_VERSION;

fn solid(col: dvui.Color) dvui.ColorOrGradient {
    return .{ .color = col };
}

fn vgap(id: usize, h: f32) void {
    _ = dvui.spacer(@src(), .{ .id_extra = id, .min_size_content = .{ .w = 1, .h = h } });
}

fn hline(id: usize) void {
    _ = dvui.separator(@src(), .{
        .id_extra = id,
        .expand = .horizontal,
        .min_size_content = .{ .h = 1 },
        .color_fill = solid(c.line),
        .margin = .{},
        .padding = .{},
    });
}

fn vline(id: usize) void {
    _ = dvui.separator(@src(), .{
        .id_extra = id,
        .expand = .vertical,
        .min_size_content = .{ .w = 1 },
        .color_fill = solid(c.line),
        .margin = .{},
        .padding = .{},
    });
}

/// Корень окна: sidebar | линия | основная область.
pub fn draw(st: *State) void {
    var root = dvui.box(@src(), .{ .dir = .horizontal }, .{
        .expand = .both,
        .background = true,
        .color_fill = solid(c.bg),
        .padding = .{},
        .margin = .{},
        .border = .{},
    });
    defer root.deinit();

    {
        var side = dvui.box(@src(), .{}, .{
            .expand = .vertical,
            .min_size_content = .{ .w = 196 },
            .background = true,
            .color_fill = solid(c.panel),
            .padding = .{},
            .margin = .{},
            .border = .{},
        });
        defer side.deinit();
        drawSidebar(st);
    }

    vline(0);

    {
        var main = dvui.box(@src(), .{}, .{
            .expand = .both,
            .background = true,
            .color_fill = solid(c.bg),
            .padding = .{},
            .margin = .{},
            .border = .{},
        });
        defer main.deinit();

        var scroll = dvui.scrollArea(@src(), .{}, .{
            .expand = .both,
            .background = true,
            .color_fill = solid(c.bg),
            .style = .window,
            .corners = .square,
            .padding = .{},
            .margin = .{},
            .border = .{},
        });
        defer scroll.deinit();

        var outer = dvui.box(@src(), .{}, .{
            .expand = .horizontal,
            .padding = .{ .x = 36, .y = 30, .w = 36, .h = 40 },
            .margin = .{},
            .background = false,
        });
        defer outer.deinit();

        var content = dvui.box(@src(), .{}, .{
            .expand = .horizontal,
            .max_size_content = dvui.Options.MaxSize.width(760),
            .gravity_x = 0.5,
            .margin = .{},
            .padding = .{},
            .background = false,
        });
        defer content.deinit();

        switch (st.page) {
            .profiles => drawProfiles(),
            .accounts => drawAccounts(),
            .settings => drawSettings(st),
        }
    }
}

// ---------------------------------------------------------------------------
// Sidebar
// ---------------------------------------------------------------------------

fn drawSidebar(st: *State) void {
    {
        var brand = dvui.box(@src(), .{}, .{
            .expand = .horizontal,
            .padding = .{ .x = 18, .y = 28, .w = 18, .h = 0 },
            .margin = .{},
            .background = false,
        });
        defer brand.deinit();

        dvui.labelNoFmt(@src(), tr("ui.brand"), .{}, .{
            .font = theme.font(10.5, .bold, 0.0),
            .color_text = solid(c.text),
            .margin = .{},
        });
    }

    vgap(0, 28);

    if (navRow(0, tr("nav.profiles"), st.page == .profiles)) st.page = .profiles;
    if (navRow(1, tr("nav.accounts"), st.page == .accounts)) st.page = .accounts;
    if (navRow(2, tr("nav.settings"), st.page == .settings)) st.page = .settings;

    _ = dvui.spacer(@src(), .{ .expand = .vertical });

    {
        var foot = dvui.box(@src(), .{}, .{
            .expand = .horizontal,
            .padding = .{ .x = 18, .y = 0, .w = 18, .h = 20 },
            .margin = .{},
            .background = false,
        });
        defer foot.deinit();

        dvui.labelNoFmt(@src(), version_text, .{}, .{
            .font = theme.font(8.0, .normal, 0.02),
            .color_text = solid(c.dim),
            .margin = .{},
        });
    }
}

fn navRow(id: usize, text: []const u8, active: bool) bool {
    var b = dvui.box(@src(), .{ .dir = .horizontal }, .{
        .id_extra = id,
        .expand = .horizontal,
        .min_size_content = .{ .h = 32 },
        .padding = .{ .x = 18, .y = 0, .w = 18, .h = 0 },
        .margin = .{},
        .border = .{},
        .corners = .square,
        .background = true,
        .color_fill = solid(if (active) c.hover else c.panel),
    });
    defer b.deinit();

    dvui.tabIndexSet(b.data().id, b.data().options.tab_index, b.data().rectScale().r);

    var hovered = false;
    const clicked = dvui.clicked(b.data(), .{ .hovered = &hovered });
    const pressed = dvui.captured(b.data().id);

    const fill = if (active) c.hover else if (pressed) c.press else if (hovered) c.hover else c.panel;
    const txt = if (active) c.text else if (hovered or pressed) c.text else c.muted;

    b.data().options.color_fill = solid(fill);
    b.data().borderAndBackground(.{});

    dvui.labelNoFmt(@src(), text, .{}, .{
        .gravity_y = 0.5,
        .font = theme.font(9.2, .normal, 0.0),
        .color_text = solid(txt),
        .margin = .{},
        .padding = .{},
    });

    return clicked;
}

// ---------------------------------------------------------------------------
// Общие блоки страниц
// ---------------------------------------------------------------------------

fn pageHeader(title: []const u8, desc: ?[]const u8) void {
    var head = dvui.box(@src(), .{}, .{
        .expand = .horizontal,
        .margin = .{},
        .padding = .{},
        .background = false,
    });
    defer head.deinit();

    dvui.labelNoFmt(@src(), title, .{}, .{
        .font = theme.font(14.0, .bold, 0.0),
        .color_text = solid(c.text),
        .margin = .{},
    });

    if (desc) |text| {
        dvui.labelNoFmt(@src(), text, .{}, .{
            .font = theme.font(9.2, .normal, 0.0),
            .color_text = solid(c.muted),
            .margin = .{ .y = 7 },
        });
    }
}

fn tableCell(id: usize, text: []const u8, font: dvui.Font, color: dvui.Color, pad_y: f32) void {
    var cell = dvui.box(@src(), .{}, .{
        .id_extra = id,
        .expand = .horizontal,
        .gravity_y = 0.5,
        .padding = .{ .x = 0, .y = pad_y, .w = 0, .h = pad_y },
        .margin = .{},
        .background = false,
    });
    defer cell.deinit();
    dvui.labelNoFmt(@src(), text, .{}, .{
        .font = font,
        .color_text = solid(color),
        .margin = .{},
    });
}

fn tableHead(headers: []const []const u8) void {
    var head = dvui.box(@src(), .{ .dir = .horizontal, .equal_space = true }, .{
        .expand = .horizontal,
        .background = false,
        .padding = .{},
        .margin = .{},
    });
    defer head.deinit();

    for (headers, 0..) |text, i| {
        tableCell(i, text, theme.font(8.2, .normal, 0.01), c.dim, 9);
    }
}

fn tableRow(row_id: usize, vals: []const []const u8, pad_y: f32) void {
    var row = dvui.box(@src(), .{ .dir = .horizontal, .equal_space = true }, .{
        .id_extra = row_id,
        .expand = .horizontal,
        .background = false,
        .padding = .{},
        .margin = .{},
    });
    defer row.deinit();

    for (vals, 0..) |text, i| {
        tableCell(row_id + i, text, theme.font(9.3, .normal, 0.0), if (i == 0) c.text else c.muted, pad_y);
    }
}

fn emptyBlock(title: []const u8, body: []const u8) void {
    var col = dvui.box(@src(), .{}, .{
        .expand = .horizontal,
        .gravity_x = 0.5,
        .padding = .{ .x = 0, .y = 0, .w = 0, .h = 24 },
        .margin = .{},
        .background = false,
    });
    defer col.deinit();

    dvui.labelNoFmt(@src(), title, .{}, .{
        .gravity_x = 0.5,
        .font = theme.font(10.5, .bold, 0.0),
        .color_text = solid(c.text),
        .margin = .{},
    });
    dvui.labelNoFmt(@src(), body, .{}, .{
        .gravity_x = 0.5,
        .font = theme.font(9.2, .normal, 0.0),
        .color_text = solid(c.muted),
        .margin = .{ .y = 7 },
    });
}

// ---------------------------------------------------------------------------
// Profiles
// ---------------------------------------------------------------------------

fn drawProfiles() void {
    pageHeader(tr("profiles.title"), tr("profiles.empty-body"));

    vgap(100, 28);

    hline(101);

    tableHead(&.{
        tr("ui.profile-status"),
        tr("ui.profile-instances"),
        tr("ui.profile-runtimes"),
        tr("ui.profile-accounts"),
    });

    hline(102);
    tableRow(110, &.{ tr("ui.profile-wave"), "0", "0", "0" }, 12);
    hline(103);

    vgap(104, 56);
    emptyBlock(tr("profiles.empty-title"), tr("ui.profiles-empty-body"));
}

// ---------------------------------------------------------------------------
// Accounts
// ---------------------------------------------------------------------------

fn drawAccounts() void {
    pageHeader(tr("accounts.title"), tr("accounts.empty-body"));

    vgap(120, 28);

    hline(121);

    tableHead(&.{
        tr("ui.account-method"),
        tr("ui.account-status"),
    });

    hline(122);
    tableRow(130, &.{ tr("ui.account-ely"), tr("ui.account-planned") }, 12);
    hline(123);
    tableRow(140, &.{ tr("ui.account-offline"), tr("ui.account-planned") }, 12);
    hline(124);

    vgap(125, 56);
    emptyBlock(tr("accounts.empty-title"), tr("ui.accounts-empty-body"));
}

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

fn drawSettings(st: *State) void {
    pageHeader(tr("settings.title"), null);

    sectionLabel(0, tr("settings.appearance"), 28);

    languageRow(0, st);

    sectionLabel(1, tr("ui.diagnostics"), 28);

    verboseRow(0, st);

    sectionLabel(2, tr("ui.folders"), 28);

    pathRow(0, tr("ui.data-title"), st.data_dir);
    hline(160);
    pathRow(1, tr("ui.config-title"), st.settings_file);
    hline(161);
    pathRow(2, tr("ui.logs-title"), st.log_dir);

    sectionLabel(3, tr("settings.about"), 28);

    kvRow(0, tr("settings.version"), core.APP_VERSION);
    hline(170);
    kvRow(1, tr("ui.license"), tr("ui.license-value"));
    hline(171);
    kvRow(2, tr("ui.telemetry"), tr("ui.telemetry-value"));
}

fn sectionLabel(id: usize, text: []const u8, margin_top: f32) void {
    dvui.labelNoFmt(@src(), text, .{}, .{
        .id_extra = id,
        .font = theme.font(8.8, .bold, 0.0),
        .color_text = solid(c.muted),
        .margin = .{ .y = margin_top, .h = 8 },
    });
}

fn titleBlock(title: []const u8, desc: []const u8) void {
    var col = dvui.box(@src(), .{}, .{
        .expand = .horizontal,
        .gravity_y = 0.5,
        .margin = .{},
        .padding = .{},
        .background = false,
    });
    defer col.deinit();

    dvui.labelNoFmt(@src(), title, .{}, .{
        .font = theme.font(9.3, .normal, 0.0),
        .color_text = solid(c.text),
        .margin = .{},
    });
    dvui.labelNoFmt(@src(), desc, .{}, .{
        .font = theme.font(8.4, .normal, 0.0),
        .color_text = solid(c.muted),
        .margin = .{ .y = 4 },
    });
}

fn segButton(id: usize, text: []const u8, active: bool) bool {
    return dvui.button(@src(), text, .{}, .{
        .id_extra = id,
        .margin = .{ .x = 2 },
        .padding = .{ .x = 11, .y = 5, .w = 11, .h = 5 },
        .min_size_content = .{ .w = 20, .h = 8 },
        .gravity_y = 0.5,
        .corners = .square,
        .border = .all(1),
        .background = true,
        .color_border = solid(if (active) c.text else c.line_strong),
        .color_fill = solid(if (active) c.text else c.bg),
        .color_fill_hover = solid(if (active) c.text else c.hover),
        .color_fill_press = solid(if (active) c.muted else c.press),
        .color_text = solid(if (active) c.bg else c.muted),
        .color_text_hover = solid(if (active) c.bg else c.text),
        .color_text_press = solid(if (active) c.bg else c.text),
        .style = .control,
        .font = theme.font(8.2, .bold, 0.02),
    });
}

fn languageRow(id: usize, st: *State) void {
    var row = dvui.box(@src(), .{ .dir = .horizontal }, .{
        .id_extra = id,
        .expand = .horizontal,
        .padding = .{ .x = 0, .y = 11, .w = 0, .h = 11 },
        .margin = .{},
        .background = false,
    });
    defer row.deinit();

    titleBlock(tr("ui.language"), tr("ui.language-desc"));

    if (segButton(1, "EN", st.settings.locale == .en)) st.setLocale(.en);
    if (segButton(2, "RU", st.settings.locale == .ru)) st.setLocale(.ru);
}

fn kvRow(id: usize, title: []const u8, value: []const u8) void {
    var row = dvui.box(@src(), .{ .dir = .horizontal }, .{
        .id_extra = id,
        .expand = .horizontal,
        .padding = .{ .x = 0, .y = 10, .w = 0, .h = 10 },
        .margin = .{},
        .background = false,
    });
    defer row.deinit();

    dvui.labelNoFmt(@src(), title, .{}, .{
        .expand = .horizontal,
        .gravity_y = 0.5,
        .font = theme.font(9.3, .normal, 0.0),
        .color_text = solid(c.text),
        .margin = .{},
    });
    dvui.labelNoFmt(@src(), value, .{}, .{
        .gravity_y = 0.5,
        .font = theme.font(9.0, .normal, 0.0),
        .color_text = solid(c.muted),
        .margin = .{},
    });
}

fn pathRow(id: usize, title: []const u8, path: []const u8) void {
    var row = dvui.box(@src(), .{}, .{
        .id_extra = id,
        .expand = .horizontal,
        .padding = .{ .x = 0, .y = 10, .w = 0, .h = 10 },
        .margin = .{},
        .background = false,
    });
    defer row.deinit();

    dvui.labelNoFmt(@src(), title, .{}, .{
        .font = theme.font(9.3, .normal, 0.0),
        .color_text = solid(c.text),
        .margin = .{},
    });
    dvui.labelNoFmt(@src(), path, .{}, .{
        .font = theme.font(8.4, .normal, 0.0),
        .color_text = solid(c.muted),
        .margin = .{ .y = 4 },
    });
}

fn verboseRow(id: usize, st: *State) void {
    var row = dvui.box(@src(), .{ .dir = .horizontal }, .{
        .id_extra = id,
        .expand = .horizontal,
        .padding = .{ .x = 0, .y = 11, .w = 0, .h = 11 },
        .margin = .{},
        .background = false,
    });
    defer row.deinit();

    titleBlock(tr("ui.verbose"), tr("ui.verbose-desc"));

    const on = st.settings.verbose_logging;
    const label = if (on) tr("ui.on") else tr("ui.off");
    const clicked = dvui.button(@src(), label, .{}, .{
        .margin = .{},
        .padding = .{ .x = 11, .y = 5, .w = 11, .h = 5 },
        .min_size_content = .{ .w = 36, .h = 8 },
        .gravity_y = 0.5,
        .corners = .square,
        .border = .all(1),
        .background = true,
        .color_border = solid(if (on) c.text else c.line_strong),
        .color_fill = solid(if (on) c.text else c.bg),
        .color_fill_hover = solid(if (on) c.text else c.hover),
        .color_fill_press = solid(if (on) c.muted else c.press),
        .color_text = solid(if (on) c.bg else c.muted),
        .color_text_hover = solid(if (on) c.bg else c.text),
        .color_text_press = solid(if (on) c.bg else c.text),
        .style = .control,
        .font = theme.font(8.2, .bold, 0.02),
    });
    if (clicked) st.toggleVerbose(!on);
}
