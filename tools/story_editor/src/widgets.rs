//! Small pieces of the window that several pages use.

use crate::fits::Ruler;
use crate::play::Said;
use crate::project::Project;
use crate::sheets::Sheets;
use eframe::egui::{self, Align2, Color32, FontFamily, FontId, Pos2, Rect, RichText, Stroke, StrokeKind, Ui, Vec2, pos2, vec2};

pub const ACCENT: Color32 = Color32::from_rgb(255, 150, 70);
pub const WRONG: Color32 = Color32::from_rgb(255, 105, 100);
pub const LOOK: Color32 = Color32::from_rgb(245, 200, 90);
pub const GOOD: Color32 = Color32::from_rgb(120, 210, 140);
pub const FAINT: Color32 = Color32::from_rgb(150, 150, 170);
const COMM: Color32 = Color32::from_rgb(107, 235, 255);

pub fn words_font() -> FontFamily {
    FontFamily::Name("words".into())
}
pub fn names_font() -> FontFamily {
    FontFamily::Name("names".into())
}

/// The game's own fonts, for the picture of the caption box.
pub fn load_fonts(ctx: &egui::Context, root: Option<&std::path::Path>) {
    let mut fonts = egui::FontDefinitions::default();
    let usual = fonts.families[&FontFamily::Proportional].clone();
    for (family, file) in [("words", "BarlowCondensed-Medium.ttf"), ("names", "BarlowCondensed-BoldItalic.ttf")] {
        let mut list = usual.clone();
        if let Some(data) = root.and_then(|r| std::fs::read(r.join("assets/fonts").join(file)).ok()) {
            fonts.font_data.insert(family.into(), egui::FontData::from_owned(data).into());
            list.insert(0, family.into());
        }
        fonts.families.insert(FontFamily::Name(family.into()), list);
    }
    ctx.set_fonts(fonts);
}

pub fn color_of(p: &Project, who: &str) -> Color32 {
    p.speakers.get(&who.to_uppercase()).map_or(Color32::from_rgb(217, 217, 242), |s| Color32::from_rgb(s.color[0], s.color[1], s.color[2]))
}

/// The caption box the way the game draws it. `at` is its top left corner, `z`
/// how many screen points a game pixel is. The box is 448 by 62.
pub fn caption(painter: &egui::Painter, p: &Project, sheets: &Sheets, ruler: &Ruler, said: &Said, at: Pos2, z: f32) {
    let col = color_of(p, &said.who);
    let edge = if said.comm { COMM } else { col };
    let r = Rect::from_min_size(at, vec2(448.0, 62.0) * z);
    painter.rect_filled(r.expand(2.0 * z), 0.0, Color32::from_black_alpha(130));
    painter.rect_filled(r, 0.0, Color32::from_rgba_unmultiplied(9, 6, 19, 240));
    painter.rect_filled(Rect::from_min_size(at, vec2(448.0, 2.0) * z), 0.0, edge);
    painter.rect_filled(Rect::from_min_size(at, vec2(3.0, 62.0) * z), 0.0, edge);
    let face = Rect::from_min_size(at + vec2(5.0, 6.0) * z, Vec2::splat(50.0 * z));
    painter.rect_filled(face, 0.0, edge.gamma_multiply(0.22));
    let sheet = p.speakers.get(&said.who).and_then(|s| s.sheet.as_deref());
    if let Some(t) = sheets.face(&said.who, sheet, painter.ctx()) {
        let tint = if said.comm { Color32::from_rgb(158, 242, 255) } else { Color32::WHITE };
        painter.image(t.id(), face.shrink(z), Rect::from_min_max(pos2(0.0, 0.0), pos2(1.0, 1.0)), tint);
    } else {
        painter.circle_filled(face.center() - vec2(0.0, 6.0 * z), 9.0 * z, edge.gamma_multiply(0.4));
        painter.rect_filled(Rect::from_center_size(face.center() + vec2(0.0, 15.0 * z), vec2(30.0, 18.0) * z), 6.0 * z, edge.gamma_multiply(0.4));
    }
    painter.rect_stroke(face, 0.0, Stroke::new(z, edge), StrokeKind::Inside);
    let x = 64.0;
    let name = painter.text(at + vec2(x, 17.0) * z, Align2::LEFT_BOTTOM, &said.who, FontId::new(16.0 * z, names_font()), col);
    if said.comm {
        painter.text(pos2(name.right() + 8.0 * z, name.center().y), Align2::LEFT_CENTER, "ON COMM", FontId::new(8.0 * z, FontFamily::Monospace), COMM);
    }
    for (i, line) in ruler.wrap(&said.words).iter().enumerate() {
        let color = if i < 2 { Color32::from_rgb(247, 242, 255) } else { WRONG };
        painter.text(at + vec2(x, 20.0 + 18.0 * i as f32) * z, Align2::LEFT_TOP, line, FontId::new(15.0 * z, words_font()), color);
    }
}

/// A button that opens a list you can search. True if something was picked.
pub fn pick(ui: &mut Ui, salt: impl std::hash::Hash + std::fmt::Debug, value: &mut String, hint: &str, options: &[(String, String)], free: bool) -> bool {
    let id = ui.make_persistent_id((&salt, "pick"));
    let label = if value.is_empty() { RichText::new(hint).color(FAINT) } else { RichText::new(value.as_str()) };
    let button = ui.button((label, RichText::new("⏷").color(FAINT)));
    let mut picked = false;
    let find_id = id.with("find");
    if button.clicked() {
        ui.data_mut(|d| d.insert_temp(find_id, String::new()));
    }
    egui::Popup::from_toggle_button_response(&button).id(id.with("popup")).close_behavior(egui::PopupCloseBehavior::CloseOnClickOutside).show(|ui| {
        ui.set_width(300.0);
        let mut find: String = ui.data(|d| d.get_temp(find_id)).unwrap_or_default();
        let edit = ui.add(egui::TextEdit::singleline(&mut find).hint_text("Type to search").desired_width(f32::INFINITY));
        if button.clicked() {
            edit.request_focus();
        }
        let enter = edit.lost_focus() && ui.input(|i| i.key_pressed(egui::Key::Enter));
        let wanted = find.to_lowercase();
        let found: Vec<_> = options.iter().filter(|(a, b)| wanted.is_empty() || a.to_lowercase().contains(&wanted) || b.to_lowercase().contains(&wanted)).collect();
        let mut choose = |ui: &mut Ui, v: &str| {
            *value = v.to_string();
            picked = true;
            ui.close();
        };
        if free && !find.trim().is_empty() && !options.iter().any(|(a, _)| *a == find.trim()) && (ui.button(format!("Use \"{}\"", find.trim())).clicked() || enter && found.is_empty()) {
            choose(ui, find.trim());
        }
        egui::ScrollArea::vertical().max_height(280.0).auto_shrink([false, true]).show(ui, |ui| {
            for (i, (name, about)) in found.iter().take(200).enumerate() {
                let text = if about.is_empty() { RichText::new(name) } else { RichText::new(format!("{name}   ")) };
                let hit = ui.selectable_label(false, text).on_hover_text(about.as_str());
                if !about.is_empty() {
                    ui.painter().text(hit.rect.right_center() + vec2(2.0, 0.0), Align2::LEFT_CENTER, shorten(about, 34), FontId::proportional(10.0), FAINT);
                }
                if hit.clicked() || enter && i == 0 {
                    choose(ui, name);
                }
            }
            if found.is_empty() && !free {
                ui.weak("Nothing by that name");
            }
        });
        ui.data_mut(|d| d.insert_temp(find_id, find));
    });
    picked
}

pub fn shorten(s: &str, n: usize) -> String {
    let s = s.replace('\n', " ");
    if s.chars().count() <= n { s } else { s.chars().take(n.saturating_sub(1)).collect::<String>() + "…" }
}

/// Number box for a place in pixels.
pub fn pixels(ui: &mut Ui, name: &str, v: &mut f32) -> bool {
    ui.label(name);
    ui.add(egui::DragValue::new(v).speed(1.0).max_decimals(1)).on_hover_text("Drag sideways, or click and type. 40 is one metre.").changed()
}
pub fn seconds(ui: &mut Ui, v: &mut f32) -> bool {
    ui.label("seconds");
    ui.add(egui::DragValue::new(v).speed(0.02).range(0.0..=60.0).max_decimals(2)).changed()
}
