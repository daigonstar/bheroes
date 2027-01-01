//! The story bible page: read it as a page, click a block to change it.

use crate::app::App;
use crate::bible::{MASTERS, Row, Shape, What, plain, shape};
use crate::widgets::*;
use eframe::egui::{self, Color32, FontId, RichText, Sense, Stroke, TextFormat, Ui, text::LayoutJob};

#[derive(Default)]
pub struct State {
    pub master: usize,
    /// The row being written in, and its words so far.
    pub writing: Option<(usize, String)>,
    /// A heading to scroll to.
    pub jump: Option<String>,
    pub find: String,
    focus: bool,
}

/// **bold**, *italic*, `code` and [links](x), as they look on the page.
pub fn pretty(text: &str, size: f32, color: Color32, width: f32) -> LayoutJob {
    let mut job = LayoutJob::default();
    job.wrap.max_width = width;
    let (mut bold, mut italic, mut code) = (false, false, false);
    let mut rest = text;
    let mut run = String::new();
    let flush = |job: &mut LayoutJob, run: &mut String, bold: bool, italic: bool, code: bool| {
        if !run.is_empty() {
            let mut f = TextFormat::simple(if code { FontId::monospace(size - 1.0) } else { FontId::proportional(size) }, color);
            f.italics = italic;
            if bold {
                f.color = Color32::WHITE;
            }
            if code {
                f.background = Color32::from_white_alpha(12);
            }
            job.append(&std::mem::take(run), 0.0, f);
        }
    };
    while let Some(c) = rest.chars().next() {
        let mut eat = c.len_utf8();
        if rest.starts_with("**") && !code {
            flush(&mut job, &mut run, bold, italic, code);
            bold = !bold;
            eat = 2;
        } else if c == '*' && !code && (italic || rest[1..].starts_with(|c: char| !c.is_whitespace())) {
            flush(&mut job, &mut run, bold, italic, code);
            italic = !italic;
        } else if c == '`' {
            flush(&mut job, &mut run, bold, italic, code);
            code = !code;
        } else if let Some((name, link)) = (c == '[').then(|| rest[1..].split_once("](")).flatten().filter(|(n, l)| !n.contains(['[', '\n']) && l.contains(')')) {
            run += name;
            eat = 1 + name.len() + 2 + link.find(')').unwrap() + 1;
        } else {
            run.push(c);
        }
        rest = &rest[eat..];
    }
    flush(&mut job, &mut run, bold, italic, code);
    job
}

fn cells(line: &str) -> Vec<String> {
    let line = line.trim().trim_start_matches('|');
    let line = line.strip_suffix('|').unwrap_or(line);
    line.replace("\\|", "\u{1}").split('|').map(|c| c.trim().replace('\u{1}', "|")).collect()
}
fn table_text(rows: &[Vec<String>]) -> String {
    rows.iter().map(|r| format!("| {} |", r.iter().map(|c| c.replace('|', "\\|").replace('\n', " ")).collect::<Vec<_>>().join(" | "))).collect::<Vec<_>>().join("\n")
}

enum Do {
    Write(usize),
    Keep(usize, String),
    Stop,
    Remove(usize),
    Add(usize, &'static str),
    Undo(usize),
}

impl App {
    fn keep_bible(&mut self) {
        if let Some(Err(e)) = self.bible.as_ref().map(|b| b.save()) {
            self.say(e, WRONG);
        }
    }

    /// Finishes whatever block is being written.
    pub fn finish_writing(&mut self) {
        let Some((n, text)) = self.bible_ui.writing.take() else { return };
        let name = MASTERS[self.bible_ui.master].0;
        if let Some(b) = &mut self.bible {
            let (rows, _) = b.rows(name);
            if let Some(row) = rows.get(n) {
                if row.text != text {
                    b.change(name, row, &text);
                    self.keep_bible();
                }
            }
        }
    }

    pub fn bible_page(&mut self, ui: &mut Ui) {
        let Some(b) = &self.bible else { return };
        let (name, path) = MASTERS[self.bible_ui.master];
        let (rows, lost) = b.rows(name);
        let missing = b.master(name).is_none_or(|m| m.blocks.is_none());
        let waiting: Vec<usize> = (0..b.edits.len()).filter(|&i| b.edits[i].master == name).collect();
        let mut todo: Vec<Do> = vec![];
        let mut switch = None;

        egui::Panel::left("outline").default_size(270.0).size_range(180.0..=460.0).show(ui, |ui| {
            ui.add_space(6.0);
            ui.horizontal(|ui| {
                for (i, (n, _)) in MASTERS.iter().enumerate() {
                    if ui.selectable_label(self.bible_ui.master == i, *n).clicked() {
                        switch = Some(i);
                    }
                }
            });
            ui.add(egui::TextEdit::singleline(&mut self.bible_ui.find).hint_text("🔍  Only blocks with these words").desired_width(f32::INFINITY));
            ui.separator();
            egui::ScrollArea::vertical().auto_shrink([false, false]).show(ui, |ui| {
                for r in &rows {
                    if let Shape::Heading(n) = shape(&r.text) {
                        if n > 3 {
                            continue;
                        }
                        let title = r.text.trim_start_matches('#').trim();
                        let edited = rows.iter().any(|x| x.edit.is_some() && (x.section == r.section));
                        let text = RichText::new(format!("{}{title}{}", "    ".repeat(n.saturating_sub(2)), if edited { " •" } else { "" })).size(if n < 3 { 13.5 } else { 12.5 });
                        if ui.selectable_label(false, if edited { text.color(ACCENT) } else { text }).clicked() {
                            self.bible_ui.jump = Some(title.to_string());
                            self.bible_ui.find.clear();
                        }
                    }
                }
            });
        });

        egui::CentralPanel::default().show(ui, |ui| {
            if missing {
                ui.add_space(40.0);
                ui.heading(format!("There's no {} on this computer", name.to_lowercase()));
                ui.label(format!("It should be in {path}, inside the game's folder. Ask Claude to put a fresh copy there."));
                return;
            }
            ui.horizontal_wrapped(|ui| {
                ui.label(RichText::new(name).heading());
                let text = if waiting.is_empty() { "Click any block to change it.".to_string() } else { format!("{} change{} kept safe in private/new-canon.md, waiting for Claude to move {} into the online document.", waiting.len(), if waiting.len() == 1 { "" } else { "s" }, if waiting.len() == 1 { "it" } else { "them" }) };
                ui.label(RichText::new(text).small().color(if waiting.is_empty() { FAINT } else { ACCENT }));
            });
            ui.separator();
            self.lost_edits(ui, &rows, &lost, name);
            let wanted = plain(&self.bible_ui.find).to_lowercase();
            let jump = self.bible_ui.jump.take();
            egui::ScrollArea::vertical().id_salt(name).auto_shrink([false, false]).show(ui, |ui| {
                ui.set_max_width(860.0);
                for (n, row) in rows.iter().enumerate() {
                    if !wanted.is_empty() && !plain(&row.text).to_lowercase().contains(&wanted) {
                        continue;
                    }
                    let here = jump.as_ref().is_some_and(|j| matches!(shape(&row.text), Shape::Heading(_)) && plain(row.text.trim_start_matches('#')) == plain(j));
                    let r = self.block(ui, n, row, &mut todo);
                    if here {
                        r.scroll_to_me(Some(egui::Align::TOP));
                    }
                }
                ui.add_space(200.0);
            });
        });

        if let Some(i) = switch {
            self.finish_writing();
            self.bible_ui.master = i;
        }
        for t in todo {
            match t {
                Do::Write(n) => {
                    self.finish_writing();
                    // Finishing can add or take a row, so find it again by its words.
                    let now = self.bible.as_ref().map(|b| b.rows(name).0).unwrap_or_default();
                    let at = (n < now.len() && now[n].text == rows[n].text).then_some(n).or_else(|| now.iter().position(|r| r.text == rows[n].text));
                    if let Some(at) = at {
                        self.bible_ui.writing = Some((at, now[at].text.clone()));
                        self.bible_ui.focus = true;
                    }
                }
                Do::Keep(n, text) => self.bible_ui.writing = Some((n, text)),
                Do::Stop => self.finish_writing(),
                Do::Remove(n) => {
                    self.bible_ui.writing = None;
                    if let Some(b) = &mut self.bible {
                        b.remove(name, &rows[n]);
                    }
                    self.keep_bible();
                }
                Do::Undo(edit) => {
                    self.bible_ui.writing = None;
                    if let Some(b) = &mut self.bible {
                        b.undo(edit);
                    }
                    self.keep_bible();
                }
                Do::Add(n, text) => {
                    self.finish_writing();
                    if let Some(b) = &mut self.bible {
                        let (now, _) = b.rows(name);
                        let at = now.iter().position(|r| r.text == rows[n].text && r.section == rows[n].section).unwrap_or(n.min(now.len().saturating_sub(1)));
                        b.add_after(name, &now, at, text);
                        self.bible_ui.writing = Some((at + 1, text.into()));
                        self.bible_ui.focus = true;
                    }
                    self.keep_bible();
                }
            }
        }
    }

    /// Edits whose block was rewritten in the online document since.
    fn lost_edits(&mut self, ui: &mut Ui, rows: &[Row], lost: &[usize], name: &str) {
        if lost.is_empty() {
            return;
        }
        let Some(b) = &self.bible else { return };
        let mut put: Option<(usize, Row)> = None;
        let mut drop = None;
        egui::Frame::new().fill(Color32::from_rgb(60, 48, 24)).inner_margin(8.0).corner_radius(6.0).show(ui, |ui| {
            ui.label(RichText::new("The online document changed under these edits. Nothing is lost: choose what to do with each.").color(LOOK));
            for &n in lost {
                let e = &b.edits[n];
                ui.separator();
                ui.columns(2, |c| {
                    c[0].small(if e.what == What::Remove { "You wanted to take this out:" } else { "Yours:" });
                    c[0].label(if e.what == What::Remove { &e.before } else { &e.after });
                    let close = rows.iter().filter(|r| r.base.is_some() && r.edit.is_none()).max_by_key(|r| alike(&r.text, &e.before));
                    if let Some(r) = close.filter(|r| alike(&r.text, &e.before) > 0) {
                        c[1].small("It says this now:");
                        c[1].label(&r.text);
                        c[1].horizontal(|ui| {
                            if ui.button(if e.what == What::Add { "Put mine under this" } else { "Use mine instead of this" }).clicked() {
                                put = Some((n, r.clone()));
                            }
                        });
                    }
                    if c[0].button("Drop mine").clicked() {
                        drop = Some(n);
                    }
                });
            }
        });
        let _ = name;
        if let Some(b) = &mut self.bible {
            if let Some((n, r)) = &put {
                b.put_on(*n, r);
            }
            if let Some(n) = drop {
                b.undo(n);
            }
        }
        if put.is_some() || drop.is_some() {
            self.keep_bible();
        }
    }

    fn block(&mut self, ui: &mut Ui, n: usize, row: &Row, todo: &mut Vec<Do>) -> egui::Response {
        let kind = shape(&row.text);
        let writing = self.bible_ui.writing.as_ref().filter(|(at, _)| *at == n).map(|(_, t)| t.clone());
        let margin = if matches!(kind, Shape::Heading(1 | 2)) { 14.0 } else if matches!(kind, Shape::Heading(_)) { 8.0 } else { 0.0 };
        ui.add_space(margin);
        let edge = match row.edit {
            Some(_) if row.removed => WRONG,
            Some(_) => ACCENT,
            None => Color32::TRANSPARENT,
        };
        let frame = egui::Frame::new().inner_margin(egui::Margin::symmetric(10, 4)).corner_radius(5.0).fill(if writing.is_some() { Color32::from_rgb(44, 40, 56) } else { Color32::TRANSPARENT });
        let r = frame.show(ui, |ui| {
            ui.set_width(ui.available_width());
            match writing {
                Some(text) => self.write_block(ui, n, row, kind, text, todo),
                None => {
                    read_block(ui, row, kind);
                    if row.removed {
                        ui.horizontal(|ui| {
                            ui.label(RichText::new("Taken out").small().color(WRONG));
                            if let (Some(e), true) = (row.edit, ui.small_button("Put it back").clicked()) {
                                todo.push(Do::Undo(e));
                            }
                        });
                    }
                }
            }
        });
        let rect = r.response.rect;
        ui.painter().vline(rect.left() + 2.0, rect.shrink(3.0).y_range(), Stroke::new(3.0, edge));
        if self.bible_ui.writing.as_ref().is_none_or(|(at, _)| *at != n) && !row.removed {
            let hit = ui.interact(rect, ui.scope_id().with(("block", n)), Sense::click()).on_hover_cursor(egui::CursorIcon::Text);
            if hit.hovered() {
                ui.painter().rect_stroke(rect, 5.0, Stroke::new(1.0, Color32::from_white_alpha(40)), egui::StrokeKind::Inside);
            }
            if hit.clicked() {
                todo.push(Do::Write(n));
            }
            hit.context_menu(|ui| {
                add_menu(ui, n, todo);
                if ui.button("🗑  Take this block out").clicked() {
                    todo.push(Do::Remove(n));
                }
                if let Some(e) = row.edit {
                    if ui.button("⟲  Undo my change here").clicked() {
                        todo.push(Do::Undo(e));
                    }
                }
            });
        }
        r.response
    }

    fn write_block(&mut self, ui: &mut Ui, n: usize, row: &Row, kind: Shape, text: String, todo: &mut Vec<Do>) {
        let before = text.clone();
        let mut text = text;
        let id = egui::Id::unique(("writing", self.bible_ui.master, n));
        if kind == Shape::Table {
            let mut rows: Vec<Vec<String>> = text.lines().map(cells).collect();
            let wide = rows.iter().map(|r| r.len()).max().unwrap_or(1);
            let each = ((ui.available_width() - 40.0) / wide as f32 - 8.0).max(60.0);
            let mut gone = None;
            egui::Grid::new(id).num_columns(wide + 1).show(ui, |ui| {
                for (y, r) in rows.iter_mut().enumerate() {
                    if y == 1 && r.iter().all(|c| c.chars().all(|c| c == '-' || c == ':')) {
                        continue;
                    }
                    r.resize(wide, String::new());
                    for c in r.iter_mut() {
                        ui.add(egui::TextEdit::multiline(c).desired_rows(1).desired_width(each));
                    }
                    if y > 1 && ui.small_button("✖").on_hover_text("Take this row out").clicked() {
                        gone = Some(y);
                    }
                    ui.end_row();
                }
            });
            if let Some(y) = gone {
                rows.remove(y);
            }
            if ui.small_button("+ row").clicked() {
                rows.push(vec![String::new(); wide]);
            }
            text = table_text(&rows);
            if text == table_text(&before.lines().map(cells).collect::<Vec<_>>()) {
                text = before.clone(); // only the spacing is different
            }
        } else {
            // The marks at the front ("## ", "- ") stay out of the way.
            let body = text.trim_start();
            let lead = match kind {
                Shape::Heading(h) => h + 1,
                Shape::Bullet => 2,
                Shape::Tick => body.char_indices().nth(6).map_or(body.len(), |(i, _)| i),
                Shape::Number => body.find(". ").map_or(0, |i| i + 2),
                _ => 0,
            };
            let lead = (text.len() - body.len() + lead).min(text.len());
            let (front, words) = (text[..lead].to_string(), text[lead..].to_string());
            let mut words = words;
            let edit = ui.add(egui::TextEdit::multiline(&mut words).id(id).font(FontId::proportional(14.5)).desired_rows(1).desired_width(f32::INFINITY).hint_text("Write here"));
            if std::mem::take(&mut self.bible_ui.focus) {
                edit.request_focus();
            }
            // An empty line would make two blocks of it.
            while words.contains("\n\n") {
                words = words.replace("\n\n", "\n");
            }
            text = front + &words;
        }
        if text != before {
            todo.push(Do::Keep(n, text));
        }
        ui.horizontal(|ui| {
            if ui.add(egui::Button::new("✔ Done").fill(Color32::from_rgb(130, 70, 25))).on_hover_text("Esc does the same").clicked() || ui.input(|i| i.key_pressed(egui::Key::Escape)) {
                todo.push(Do::Stop);
            }
            ui.menu_button("+ Block below", |ui| add_menu(ui, n, todo));
            if ui.button("🗑 Take out").clicked() {
                todo.push(Do::Remove(n));
            }
            if let Some(e) = row.edit {
                if ui.button("⟲ Undo my change").clicked() {
                    todo.push(Do::Undo(e));
                }
            }
            ui.weak("**bold**  *italic*");
        });
    }
}

fn add_menu(ui: &mut Ui, n: usize, todo: &mut Vec<Do>) {
    for (label, start) in [("+  Paragraph below", "New paragraph"), ("+  List item below", "- New item"), ("+  Heading below", "### New heading"), ("+  Question to settle below", "- [ ] **New question?** ")] {
        if ui.button(label).clicked() {
            todo.push(Do::Add(n, start));
        }
    }
}

fn read_block(ui: &mut Ui, row: &Row, kind: Shape) {
    let ink = if row.removed { Color32::from_rgb(120, 110, 120) } else { Color32::from_rgb(216, 214, 228) };
    let t = row.text.trim_start();
    let wide = ui.available_width();
    let show = |ui: &mut Ui, text: &str, size: f32, color: Color32, width: f32| {
        let mut job = pretty(text, size, color, width);
        if row.removed {
            for s in &mut job.sections {
                s.format.strikethrough = Stroke::new(1.0, ink);
            }
        }
        ui.add(egui::Label::new(job).selectable(false));
    };
    match kind {
        Shape::Heading(h) => show(ui, t.trim_start_matches('#').trim(), [26.0, 20.0, 16.5][h.min(3) - 1], if h < 3 { ACCENT } else { Color32::WHITE }, wide),
        Shape::Bullet | Shape::Number | Shape::Tick => {
            ui.horizontal_top(|ui| {
                let (mark, rest) = match kind {
                    Shape::Number => t.split_once(' ').unwrap_or(("", t)),
                    Shape::Tick => (if t.starts_with("- [ ]") { "☐" } else { "☑" }, t.get(6..).unwrap_or("")),
                    _ => ("•", &t[2..]),
                };
                ui.label(RichText::new(mark).color(ACCENT));
                show(ui, rest, 14.0, ink, wide - 26.0);
            });
        }
        Shape::Table => {
            let rows: Vec<Vec<String>> = t.lines().map(cells).collect();
            let columns = rows.iter().map(|r| r.len()).max().unwrap_or(1);
            // Wider columns for the ones that say more.
            let most: Vec<f32> = (0..columns).map(|c| rows.iter().filter_map(|r| r.get(c)).map(|s| s.chars().count()).max().unwrap_or(1).clamp(6, 70) as f32).collect();
            let sum: f32 = most.iter().sum();
            let room = wide - 14.0 * columns as f32;
            egui::Grid::new(ui.next_auto_id()).striped(true).spacing([14.0, 6.0]).show(ui, |ui| {
                for (y, r) in rows.iter().enumerate() {
                    if y == 1 {
                        continue;
                    }
                    for (c, cell) in r.iter().enumerate() {
                        ui.vertical(|ui| {
                            ui.set_width(room * most[c] / sum);
                            show(ui, cell, 13.0, if y == 0 { FAINT } else { ink }, room * most[c] / sum);
                        });
                    }
                    ui.end_row();
                }
            });
        }
        Shape::Quote => show(ui, t.trim_start_matches('>').trim(), 13.0, FAINT, wide),
        Shape::Words => show(ui, t, 14.0, ink, wide),
    }
}

/// How many words two blocks share.
fn alike(a: &str, b: &str) -> usize {
    let (a, b) = (plain(a), plain(b));
    let words: std::collections::HashSet<&str> = a.split(' ').filter(|w| w.len() > 3).collect();
    b.split(' ').filter(|w| words.contains(w)).count()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn tables_come_back_the_same() {
        let t = "| A | B |\n| --- | --- |\n| one \\| two | 3 |";
        assert_eq!(table_text(&t.lines().map(cells).collect::<Vec<_>>()), t);
    }

    #[test]
    fn markdown_looks_like_words() {
        let j = pretty("a **b** *c* `d` [e](http://f) 2 * 3", 14.0, Color32::WHITE, 100.0);
        assert_eq!(j.text, "a b c d e 2 * 3");
    }
}
