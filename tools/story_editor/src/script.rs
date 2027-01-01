//! The list of lines: reading it, writing it, and the settings of a scene.

use crate::app::{App, Drag};
use crate::checks::Level;
use crate::godot_text as gt;
use crate::line::{self, Body, Direction, Entry, Join, Version, number};
use crate::project::Kind;
use crate::widgets::*;
use eframe::egui::{self, Color32, Id, Rect, RichText, Sense, Stroke, Ui, vec2};

/// What a list is for, in words.
fn list_name(prop: &str, nth: usize) -> String {
    let name = match prop {
        "lines" => "Lines",
        "extra_lines" => "Only if something was found",
        "offer" => "Asking for help",
        "offer_without" => "Asking, if the other quest wasn't done",
        "remind" => "While it isn't done",
        "finish" => "When it's done",
        "finish_extra" => "When it's done, extra",
        "after" => "Afterwards",
        "first" => "The first time",
        "more" => "Another chat",
        "not_yet" => "Not yet",
        "shut_lines" => "While it's shut",
        _ => "",
    };
    let mut out = if name.is_empty() {
        let s = prop.replace('_', " ");
        s[..1].to_uppercase() + &s[1..]
    } else {
        name.to_string()
    };
    if prop == "more" {
        out += &format!(" {}", nth + 1);
    }
    out
}

fn text_name(prop: &str) -> String {
    match prop {
        "body" => "What it says".into(),
        "awake_line" => "What they say once they're awake".into(),
        "giver" => "Who asks".into(),
        "display_name" => "Name".into(),
        "text" => "Step in the quest log".into(),
        _ => {
            let s = prop.replace('_', " ");
            s[..1].to_uppercase() + &s[1..]
        }
    }
}

enum Do {
    Select(usize),
    Move(usize, usize),
    Remove(usize),
    Insert(usize, Entry),
    Change(usize, Entry, Id),
}

impl App {
    pub fn editor(&mut self, ui: &mut Ui) {
        let Some((kind, title, path, lists, texts)) = self.sel.as_ref().and_then(|a| {
            let p = self.project.as_ref()?;
            let it = &p.items[p.find(a)?];
            Some((it.kind, it.title.clone(), a.path.clone(), it.lists.clone(), it.texts.clone()))
        }) else {
            egui::CentralPanel::default().show(ui, |ui| {
                ui.vertical_centered(|ui| {
                    ui.add_space(ui.available_height() * 0.32);
                    ui.heading("Pick something on the left");
                    ui.add_space(6.0);
                    ui.label("🎬 is a cutscene, 💬 is talk while you play, 👤 is somebody to talk to.");
                    ui.label("The search box finds any words said anywhere in the game.");
                });
            });
            return;
        };
        let list_tabs = |ui: &mut Ui, app: &mut App| {
            if lists.len() > 1 {
                ui.horizontal_wrapped(|ui| {
                    for (i, l) in lists.iter().enumerate() {
                        if ui.selectable_label(app.sel_list.min(lists.len() - 1) == i, list_name(&l.prop, l.nth)).clicked() {
                            app.sel_list = i;
                            app.sel_entry = None;
                            app.time = 0.0;
                        }
                    }
                });
            }
        };
        if kind == Kind::Scene {
            egui::Panel::right("script").default_size(430.0).size_range(320.0..=720.0).show(ui, |ui| {
                self.header(ui, kind, &title, &path);
                list_tabs(ui, self);
                self.refresh_open();
                ui.separator();
                self.cards(ui);
            });
            egui::CentralPanel::default().show(ui, |ui| {
                let rows = self.open.as_ref().map_or(3, |o| {
                    let mut names: Vec<&str> = o.entries.iter().filter_map(|e| match &e.body {
                        Body::Direction(d) if line::verb(&d.verb).is_some_and(|v| v.person) => Some(d.arg(0)),
                        _ => None,
                    }).collect();
                    names.sort();
                    names.dedup();
                    names.len() + 3
                });
                let below = (rows as f32 * 20.0 + 28.0).min(ui.available_height() * 0.4);
                let transport = 68.0;
                self.stage(ui, ui.available_height() - below - transport);
                self.transport(ui);
                self.timeline(ui);
            });
        } else {
            egui::CentralPanel::default().show(ui, |ui| {
                self.header(ui, kind, &title, &path);
                self.fields(ui, &texts);
                if lists.is_empty() {
                    return;
                }
                list_tabs(ui, self);
                self.refresh_open();
                let (rect, _) = ui.allocate_exact_size(vec2(ui.available_width(), 62.0 * 1.4 + 8.0), Sense::hover());
                if let (Some(o), Some(p)) = (&self.open, &self.project) {
                    if let Some(said) = self.sel_entry.and_then(|n| o.entries.get(n)).or(o.entries.first()).and_then(|e| App::said_by(e, 0)) {
                        caption(ui.painter(), p, &self.sheets, &p.ruler, &said, rect.min + vec2(4.0, 2.0), 1.4);
                    }
                }
                self.cards(ui);
            });
        }
        self.reveal = false;
    }

    fn header(&mut self, ui: &mut Ui, kind: Kind, title: &str, path: &str) {
        let mut go = None;
        ui.add_space(4.0);
        ui.horizontal(|ui| {
            ui.label(RichText::new(format!("{} {title}", kind.icon())).heading());
            ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                for (by, icon, tip) in [(1, "▶", "The next one"), (-1, "◀", "The one before")] {
                    let to = self.neighbour(by);
                    if ui.add_enabled(to.is_some(), egui::Button::new(icon).small()).on_hover_text(tip).clicked() {
                        go = to;
                    }
                }
            });
        });
        ui.label(RichText::new(format!("{} · {path}", kind.name())).small().color(FAINT));
        if matches!(kind, Kind::Scene | Kind::Banter) {
            egui::CollapsingHeader::new("When and where it plays").id_salt("when").show(ui, |ui| self.when(ui, kind));
        }
        if let Some(a) = go {
            self.reveal_item = true;
            self.select(a, None);
        }
    }

    // ---------------------------------------------------------- single strings

    fn fields(&mut self, ui: &mut Ui, texts: &[String]) {
        let Some((doc, section)) = self.here() else { return };
        for prop in texts {
            let Some(mut value) = self.project.as_ref().and_then(|p| p.docs[doc].string(section, prop)) else { continue };
            let long = value.chars().count() > 70 || matches!(prop.as_str(), "body" | "summary" | "ending" | "description");
            ui.label(RichText::new(text_name(prop)).color(FAINT));
            let id = Id::unique(("field", doc, section, prop));
            let edit = if long { egui::TextEdit::multiline(&mut value).desired_rows(4) } else { egui::TextEdit::singleline(&mut value) };
            if ui.add(edit.id(id).desired_width(720.0)).changed() {
                self.set(doc, section, prop, Some(gt::quote(&value)), id);
            }
        }
        if !texts.is_empty() {
            ui.add_space(6.0);
        }
    }

    fn here(&self) -> Option<(usize, usize)> {
        let (a, p) = (self.sel.as_ref()?, self.project.as_ref()?);
        Some((p.doc_at(&a.path)?, a.section))
    }

    fn set(&mut self, doc: usize, section: usize, prop: &str, value: Option<String>, what: Id) {
        let Some(p) = &self.project else { return };
        let d = &p.docs[doc];
        let text = gt::set_prop(&d.text, &d.sections[section], prop, value.as_deref());
        self.change(doc, text, what);
    }

    /// The settings of the node, the ones in the Inspector.
    fn when(&mut self, ui: &mut Ui, kind: Kind) {
        let Some((doc, section)) = self.here() else { return };
        let Some(p) = &self.project else { return };
        let d = &p.docs[doc];
        let marks: Vec<(String, String)> = p.marks.iter().map(|(a, b)| (a.clone(), b.clone())).collect();
        let mut set: Vec<(&str, Option<String>)> = vec![];

        let flags: &[(&str, &str, &str)] = if kind == Kind::Scene {
            &[
                ("opening", "At the very start of the stage", "The picture starts black, so fade in first."),
                ("freeze", "Fighters stand still", "Everybody fighting stops until it's over."),
                ("by_hand", "Only when a fight or script plays it", "It never starts by itself."),
                ("after_clear", "Also after the mission is finished", ""),
                ("any_pair", "Any two heroes can be here", "Whoever is at home talks on the comm."),
            ]
        } else {
            &[("return_visit", "Only on a return visit", "Once the mission here is finished."), ("after_clear", "Also after the mission is finished", "")]
        };
        for (prop, label, tip) in flags {
            let mut on = d.flag(section, prop);
            if ui.checkbox(&mut on, *label).on_hover_text(*tip).changed() {
                set.push((prop, on.then(|| "true".into())));
            }
        }
        let one = |ui: &mut Ui, prop: &'static str, label: &str, set: &mut Vec<(&str, Option<String>)>| {
            ui.horizontal(|ui| {
                ui.label(label);
                let mut v = d.string(section, prop).unwrap_or_default();
                if pick(ui, prop, &mut v, "nothing", &marks, true) {
                    set.push((prop, Some(format!("&{}", gt::quote(&v)))));
                }
                if !v.is_empty() && ui.small_button("✖").clicked() {
                    set.push((prop, None));
                }
            });
        };
        if kind == Kind::Scene {
            ui.horizontal_wrapped(|ui| {
                ui.label("Only after:");
                let mut all = d.strings(section, "needs_marks");
                let before = all.clone();
                all.retain(|m| !ui.button(format!("{m} ✖")).on_hover_text("Take it out").clicked());
                let mut more = String::new();
                if pick(ui, "needs", &mut more, "+", &marks, true) {
                    all.push(more);
                }
                if all != before {
                    let list = all.iter().map(|m| format!("&{}", gt::quote(m))).collect::<Vec<_>>().join(", ");
                    set.push(("needs_marks", (!all.is_empty()).then(|| format!("Array[StringName]([{list}])"))));
                }
            });
        } else {
            one(ui, "needs_mark", "Only after:", &mut set);
            one(ui, "until_mark", "Only until:", &mut set);
        }
        if let Some((x, y)) = d.raw(section, "position").and_then(gt::vector2) {
            let (mut nx, mut ny) = (x, y);
            ui.horizontal(|ui| {
                ui.label("Starts at");
                let a = pixels(ui, "across", &mut nx);
                let b = pixels(ui, "down", &mut ny);
                if a || b {
                    set.push(("position", Some(format!("Vector2({}, {})", number(nx), number(ny)))));
                }
            })
            .response
            .on_hover_text("Where the hero sets it off, in the stage. Easier to drag in Godot.");
        }
        let copyable = d.sections[section].tag == "node" && d.sections[section].attr("parent").is_some();
        let mut copy = false;
        if copyable {
            copy = ui.button("🗐 Make a new one like this").on_hover_text("Next to this one, with the same lines and a name of its own").clicked();
        }
        for (prop, value) in set {
            self.set(doc, section, prop, value, Id::unique(("when", prop)));
        }
        if copy {
            self.duplicate(doc, section);
        }
    }

    fn duplicate(&mut self, doc: usize, section: usize) {
        let Some(p) = &mut self.project else { return };
        let d = &p.docs[doc];
        let (text, name) = copy_node(d, section, &p.marks);
        let path = d.path.clone();
        self.end_change();
        self.change(doc, text, egui::Id::unique("copy"));
        self.end_change();
        if let Some(p) = &mut self.project {
            p.index();
            self.say(format!("Made {name}. Its lines are a copy, ready to change."), GOOD);
        }
        self.reveal_item = true;
        self.select(crate::project::Address { path, section: section + 1 }, None);
    }

    // ------------------------------------------------------------------ cards

    fn cards(&mut self, ui: &mut Ui) {
        let Some(o) = &self.open else { return };
        let (entries, problems, at, steps) = (o.entries.clone(), o.problems.clone(), o.at.clone(), o.plan.steps.clone());
        let mut todo: Vec<Do> = vec![];
        ui.horizontal_wrapped(|ui| {
            let after = self.sel_entry.map_or(entries.len(), |n| n + 1);
            if ui.button("+ Line").on_hover_text("Somebody says something, after the chosen step").clicked() {
                let (who, comm) = entries[..after.min(entries.len())].iter().rev().find_map(|e| App::said_by(e, 0)).map_or(("RENJI".to_string(), false), |s| (s.who, s.comm));
                let mut e = Entry::talk(&who, "...");
                if let Body::Talk(v) = &mut e.body {
                    v[0].comm = comm;
                }
                todo.push(Do::Insert(after, e));
            }
            let kind_is_scene = self.sel.as_ref().and_then(|a| self.project.as_ref().map(|p| p.find(a).is_some_and(|i| p.items[i].kind == Kind::Scene))).unwrap_or(false);
            if kind_is_scene {
                let verbs: Vec<(String, String)> = line::VERBS.iter().map(|v| (v.label.to_string(), v.help.to_string())).collect();
                let mut choice = String::new();
                if pick(ui, "direction", &mut choice, "+ Direction", &verbs, false) {
                    if let Some(v) = line::VERBS.iter().find(|v| v.label == choice) {
                        let mut e = Entry::direction(v.name, v.example);
                        let who = self.sel_entry.and_then(|n| entries.get(n)).and_then(about);
                        if let (Body::Direction(d), Some(who), true) = (&mut e.body, who, v.person && v.name != "cast") {
                            d.args[0] = who;
                        }
                        todo.push(Do::Insert(after, e));
                    }
                }
            }
            ui.weak(format!("{} steps", entries.len()));
        });
        let pointer_y = ui.input(|i| i.pointer.interact_pos()).map(|p| p.y);
        let mut rects: Vec<Rect> = vec![];
        let mut dropped = false;
        egui::ScrollArea::vertical().id_salt(("cards", &self.sel, self.sel_list)).auto_shrink([false, false]).show(ui, |ui| {
            for (n, e) in entries.iter().enumerate() {
                let on = self.sel_entry == Some(n);
                let bad: Vec<_> = problems.iter().filter(|x| x.entry == n).collect();
                let frame = egui::Frame::new()
                    .inner_margin(egui::Margin::symmetric(6, 3))
                    .corner_radius(5.0)
                    .fill(if on { Color32::from_rgb(48, 42, 58) } else { Color32::TRANSPARENT })
                    .stroke(if on { Stroke::new(1.0, ACCENT) } else { Stroke::NONE });
                let r = frame
                    .show(ui, |ui| {
                        ui.set_width(ui.available_width());
                        ui.horizontal_top(|ui| {
                            let grip = ui.add(egui::Label::new(RichText::new(format!("{:>2}", n + 1)).monospace().small().color(FAINT)).sense(Sense::drag())).on_hover_cursor(egui::CursorIcon::Grab).on_hover_text("Drag to put it somewhere else");
                            if grip.drag_started() {
                                self.drag = Some(Drag::Card { entry: n });
                            }
                            dropped |= grip.drag_stopped();
                            ui.vertical(|ui| {
                                if on {
                                    self.form(ui, n, e, &entries, &mut todo);
                                } else {
                                    self.summary(ui, e, steps.get(n).is_some_and(|s| s.skipped));
                                }
                                for b in &bad {
                                    ui.label(RichText::new(format!("⚠ {}", b.text)).small().color(if b.level == Level::Wrong { WRONG } else { LOOK }));
                                }
                            });
                        });
                    })
                    .response;
                rects.push(r.rect);
                if !on && ui.interact(r.rect.with_min_x(r.rect.left() + 26.0), ui.scope_id().with(("card", n)), Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand).clicked() {
                    todo.push(Do::Select(n));
                }
                if on && self.reveal {
                    ui.scroll_to_rect(r.rect.expand(40.0), None);
                }
            }
            if entries.is_empty() {
                ui.weak("Nothing yet. Add a line to begin.");
            }
            if let (Some(Drag::Card { .. }), Some(y)) = (&self.drag, pointer_y) {
                let to = rects.iter().position(|r| r.center().y > y).unwrap_or(rects.len());
                if let Some(line) = rects.get(to).map(|r| r.top()).or(rects.last().map(|r| r.bottom())) {
                    ui.painter().hline(ui.max_rect().x_range(), line, Stroke::new(3.0, GOOD));
                }
                if dropped {
                    if let Some(Drag::Card { entry }) = self.drag {
                        todo.push(Do::Move(entry, to));
                    }
                }
            }
            ui.add_space(60.0);
        });
        if dropped {
            self.drag = None;
        }
        for t in todo {
            match t {
                Do::Select(n) => self.show_entry(n),
                Do::Move(a, b) => self.move_entry(a, b),
                Do::Remove(n) => self.remove_entry(n),
                Do::Insert(n, e) => {
                    let mut new = entries.clone();
                    if matches!(e.body, Body::Talk(_)) {
                        ui.ctx().data_mut(|d| d.insert_temp(egui::Id::unique("type here"), n.min(new.len())));
                    }
                    new.insert(n.min(new.len()), e);
                    self.end_change();
                    self.change_list(&at, &new, egui::Id::unique("insert"));
                    self.end_change();
                    self.refresh_open();
                    self.show_entry(n.min(new.len() - 1));
                    self.reveal = true;
                }
                Do::Change(n, e, what) => {
                    let mut new = entries.clone();
                    new[n] = e;
                    self.change_list(&at, &new, what);
                    self.refresh_open();
                    self.show_entry(n);
                }
            }
        }
    }

    /// One entry, as a line to read.
    fn summary(&self, ui: &mut Ui, e: &Entry, skipped: bool) {
        let Some(p) = &self.project else { return };
        let mut job = egui::text::LayoutJob::default();
        job.wrap.max_width = ui.available_width();
        let dim = if skipped { 0.45 } else { 1.0 };
        let mut add = |text: &str, size: f32, color: Color32| {
            job.append(text, 0.0, egui::TextFormat::simple(egui::FontId::proportional(size), color.gamma_multiply(dim)));
        };
        for c in &e.conditions {
            add(&format!("{} {}  ", if c.starts_with('?') { "after" } else { "before" }, &c[1..]), 10.5, LOOK);
        }
        match &e.body {
            Body::Talk(versions) => {
                for v in versions {
                    match v.join {
                        Join::First => {}
                        Join::Otherwise => add("\nor, if they haven't joined:  ", 10.5, FAINT),
                        Join::OrWhoeverIsHere => add("\nor:  ", 10.5, FAINT),
                    }
                    add(&v.who, 13.0, color_of(p, &v.who));
                    add(if v.comm { " 📻  " } else { "  " }, 11.0, FAINT);
                    add(&v.words, 13.0, Color32::from_rgb(230, 228, 240));
                }
            }
            Body::Direction(d) => {
                let v = line::verb(&d.verb);
                let grey = Color32::from_rgb(165, 170, 195);
                if v.is_some_and(|v| v.person) {
                    add(d.arg(0), 12.0, color_of(p, d.arg(0)));
                    add(&format!("  {}  {}", v.map_or("", |v| v.label).to_lowercase(), d.args[1.min(d.args.len())..].join(" ")), 12.0, grey);
                } else {
                    add(&format!("{}  {}", v.map_or(d.verb.as_str(), |v| v.label), d.args.join(" ")), 12.0, grey);
                }
                if d.meanwhile {
                    add("  (meanwhile)", 11.0, GOOD);
                }
            }
            Body::Other(t) => add(t, 13.0, Color32::from_rgb(230, 228, 240)),
        }
        ui.add(egui::Label::new(job).selectable(false));
    }

    /// One entry, to change.
    fn form(&self, ui: &mut Ui, n: usize, e: &Entry, all: &[Entry], todo: &mut Vec<Do>) {
        let Some(p) = &self.project else { return };
        let mut new = e.clone();
        let id = Id::unique(("entry", &self.sel, self.sel_list, n));
        let mut what = id;
        ui.horizontal(|ui| {
            ui.spacing_mut().item_spacing.x = 3.0;
            if ui.add_enabled(n > 0, egui::Button::new("⏶").small()).on_hover_text("Earlier").clicked() {
                todo.push(Do::Move(n, n - 1));
            }
            if ui.add_enabled(n + 1 < all.len(), egui::Button::new("⏷").small()).on_hover_text("Later").clicked() {
                todo.push(Do::Move(n, n + 2));
            }
            if ui.small_button("🗐 copy").on_hover_text("The same again, after this").clicked() {
                todo.push(Do::Insert(n + 1, e.clone()));
            }
            if ui.small_button("🗑").on_hover_text("Take it out (Undo brings it back)").clicked() {
                todo.push(Do::Remove(n));
            }
            ui.separator();
            // What it waits for.
            let marks: Vec<(String, String)> = p.marks.iter().map(|(a, b)| (a.clone(), b.clone())).collect();
            let mut gone = None;
            for (i, c) in new.conditions.iter_mut().enumerate() {
                let after = c.starts_with('?');
                let name = c[1..].to_string();
                if ui.small_button(if after { "after" } else { "before" }).on_hover_text("Click to switch between after and before").clicked() {
                    *c = format!("{}{name}", if after { '!' } else { '?' });
                }
                if ui.small_button(format!("{name} ✖")).on_hover_text(p.marks.get(&name).cloned().unwrap_or("Nothing in the game does this".into())).clicked() {
                    gone = Some(i);
                }
            }
            if let Some(i) = gone {
                new.conditions.remove(i);
            }
            let mut mark = String::new();
            if pick(ui, ("condition", n), &mut mark, "+ only if…", &marks, false) {
                new.conditions.push(format!("?{mark}"));
            }
        });
        match &mut new.body {
            Body::Talk(versions) => {
                let mut gone = None;
                let count = versions.len();
                for (i, v) in versions.iter_mut().enumerate() {
                    match v.join {
                        Join::First => {}
                        Join::Otherwise => _ = ui.small("If they haven't joined yet:"),
                        Join::OrWhoeverIsHere => _ = ui.small("Or, if this one is along instead:"),
                    }
                    ui.horizontal(|ui| {
                        ui.visuals_mut().override_text_color = Some(color_of(p, &v.who));
                        pick(ui, ("who", n, i), &mut v.who, "Who?", &self.speaker_options(all), true);
                        ui.visuals_mut().override_text_color = None;
                        ui.checkbox(&mut v.comm, "📻 on the comm");
                        let lines = p.ruler.wrap(v.words.trim()).len();
                        let (text, color) = if lines <= 2 { (format!("{lines} of 2 lines"), GOOD) } else { (format!("{lines} lines: too long"), WRONG) };
                        ui.label(RichText::new(text).small().color(color));
                        if count > 1 && ui.small_button("✖").on_hover_text("Take this version out").clicked() {
                            gone = Some(i);
                        }
                    });
                    let words = id.with(("words", i));
                    let before = v.words.clone();
                    let edit = ui.add(egui::TextEdit::multiline(&mut v.words).id(words).desired_rows(2).desired_width(f32::INFINITY));
                    // A line can't have a line break in it, or a bar between two spaces.
                    v.words = v.words.replace('\n', " ").replace(" | ", " / ").replace(" || ", " / ");
                    if v.words != before {
                        what = words;
                    }
                    if i == 0 && v.words == "..." && ui.ctx().data_mut(|d| d.remove_temp::<usize>(egui::Id::unique("type here"))) == Some(n) {
                        edit.request_focus();
                        let mut state = egui::text_edit::TextEditState::load(ui.ctx(), words).unwrap_or_default();
                        state.cursor.set_char_range(Some(egui::text::CCursorRange::two(egui::text::CCursor::new(0), egui::text::CCursor::new(3))));
                        state.store(ui.ctx(), words);
                    }
                }
                if let Some(i) = gone {
                    versions.remove(i);
                    versions[0].join = Join::First;
                }
                ui.horizontal(|ui| {
                    ui.menu_button("+ another version", |ui| {
                        let version = |join| Version { join, who: "RENJI".into(), comm: false, words: "...".into() };
                        if ui.button("If they haven't joined yet, somebody else says…").clicked() {
                            versions.push(version(Join::Otherwise));
                        }
                        if ui.button("If somebody else is along, they say…").clicked() {
                            versions.push(version(Join::OrWhoeverIsHere));
                        }
                    });
                });
                if let Some(voice) = versions.first().and_then(|v| p.voice_of(&v.who)) {
                    egui::CollapsingHeader::new(RichText::new(format!("How {} talks", versions[0].who)).small()).id_salt("voice").show(ui, |ui| {
                        ui.label(RichText::new(voice.replace("**", "")).small());
                    });
                }
            }
            Body::Direction(d) => {
                let people = self.people_before(all, n);
                self.direction_form(ui, n, d, &people);
            }
            Body::Other(t) => {
                ui.add(egui::TextEdit::multiline(t).id(id.with("other")).desired_rows(2).desired_width(f32::INFINITY));
            }
        }
        if new != *e {
            if what == id {
                what = id.with(new.text().len());
            }
            todo.push(Do::Change(n, new, what));
        }
    }

    fn speaker_options(&self, all: &[Entry]) -> Vec<(String, String)> {
        let mut out: Vec<(String, String)> = vec![];
        for e in all {
            if let Body::Talk(v) = &e.body {
                for v in v {
                    if !out.iter().any(|(n, _)| *n == v.who) {
                        out.push((v.who.clone(), "in this one".into()));
                    }
                }
            }
        }
        if let Some(p) = &self.project {
            for name in p.speakers.keys() {
                if !out.iter().any(|(n, _)| n.eq_ignore_ascii_case(name)) {
                    out.push((name.clone(), String::new()));
                }
            }
        }
        out
    }

    fn people_before(&self, all: &[Entry], n: usize) -> Vec<(String, String)> {
        let mut out: Vec<(String, String)> = vec![];
        for e in &all[..n] {
            if let Body::Direction(d) = &e.body {
                if d.verb == "cast" && !out.iter().any(|(w, _)| w == d.arg(0)) {
                    out.push((d.arg(0).into(), "on stage".into()));
                }
            }
        }
        if let (Some(p), Some(a)) = (&self.project, &self.sel) {
            if let Some(doc) = p.doc_at(&a.path) {
                out.extend(crate::checks::in_the_room(p, doc).into_keys().map(|w| (w, "in the room".to_string())));
            }
        }
        out
    }

    fn direction_form(&self, ui: &mut Ui, n: usize, d: &mut Direction, people: &[(String, String)]) {
        let Some(p) = &self.project else { return };
        let verb = line::verb(&d.verb);
        if let Some(v) = verb {
            ui.label(RichText::new(v.label).strong()).on_hover_text(v.help);
        }
        let names = |set: &std::collections::BTreeSet<String>| set.iter().map(|s| (s.clone(), String::new())).collect::<Vec<_>>();
        let num = |ui: &mut Ui, d: &mut Direction, i: usize, name: &str, or: f32| {
            let mut v = d.num(i, or);
            if pixels(ui, name, &mut v) {
                d.set(i, number(v));
            }
        };
        let secs = |ui: &mut Ui, d: &mut Direction, i: usize, or: f32| {
            let mut v = d.num(i, or);
            if seconds(ui, &mut v) {
                d.set(i, number(v));
            }
        };
        ui.horizontal_wrapped(|ui| {
            let mut who = d.arg(0).to_string();
            if verb.is_some_and(|v| v.person) {
                if d.verb == "cast" {
                    ui.add(egui::TextEdit::singleline(&mut who).desired_width(90.0)).on_hover_text("Their name in this scene. The lines they say use the same one.");
                    who = who.to_uppercase().replace(' ', "_");
                    if who != d.arg(0) && !who.is_empty() {
                        d.set(0, who.clone());
                    }
                } else if pick(ui, ("person", n), &mut who, "Who?", people, true) {
                    d.set(0, who.clone());
                }
            }
            match d.verb.as_str() {
                "cast" => {
                    let mut sheet = d.arg(1).to_string();
                    if pick(ui, ("sheet", n), &mut sheet, "pictures", &self.cast_options(), false) {
                        d.set(1, sheet.clone());
                    }
                    num(ui, d, 2, "across", 0.0);
                    num(ui, d, 3, "down", 0.0);
                    let mut left = d.left();
                    let mut anim = Some(d.arg(4)).filter(|a| *a != "left").unwrap_or("").to_string();
                    let moves: Vec<_> = self.sheets.anims_of(&sheet).into_iter().map(|a| (a, String::new())).collect();
                    if pick(ui, ("anim", n), &mut anim, "idle", &moves, false) {
                        d.set(4, anim);
                    }
                    if ui.checkbox(&mut left, "faces left").changed() {
                        d.set_left(left);
                    }
                }
                "walk" => {
                    num(ui, d, 1, "across to", 0.0);
                    let mut speed = d.num(2, 120.0);
                    ui.label("speed");
                    if ui.add(egui::DragValue::new(&mut speed).range(10.0..=400.0).max_decimals(0)).on_hover_text("80 is a walk, 120 a jog, 200 a run").changed() {
                        d.set(2, number(speed));
                    }
                }
                "act" => {
                    let mut anim = d.arg(1).to_string();
                    let moves: Vec<_> = self.sheets.anims_of(&self.sheet_of(&who).unwrap_or_default()).into_iter().map(|a| (a, String::new())).collect();
                    if pick(ui, ("move", n), &mut anim, "which?", &moves, true) {
                        d.set(1, anim);
                    }
                }
                "face" => {
                    let left = d.left();
                    if ui.selectable_label(left, "◀ left").clicked() && !left {
                        d.args = vec![who.clone(), "left".into()];
                    }
                    if ui.selectable_label(!left, "right ▶").clicked() && left {
                        d.args = vec![who, "right".into()];
                    }
                }
                "drop" => {
                    num(ui, d, 1, "across", 0.0);
                    num(ui, d, 2, "down", 0.0);
                }
                "leap" | "fly" => {
                    num(ui, d, 1, "across", 0.0);
                    num(ui, d, 2, "down", 0.0);
                    secs(ui, d, 3, if d.verb == "leap" { 0.7 } else { 1.0 });
                }
                "camera" => {
                    let mut back = d.arg(0) == "hero";
                    if ui.checkbox(&mut back, "back to the player").changed() {
                        d.args = if back { vec!["hero".into()] } else { ["0", "-40", "1"].map(String::from).to_vec() };
                    }
                    if !back {
                        num(ui, d, 0, "across", 0.0);
                        num(ui, d, 1, "down", 0.0);
                        secs(ui, d, 2, 0.0);
                    }
                }
                "fade" => {
                    for (v, name) in [("out", "to black"), ("in", "back in")] {
                        if ui.selectable_label(d.arg(0) == v, name).clicked() {
                            d.set(0, v.into());
                        }
                    }
                    secs(ui, d, 1, 0.5);
                }
                "wait" => secs(ui, d, 0, 1.0),
                "hero" => {
                    num(ui, d, 0, "across", 0.0);
                    let mut left = d.left();
                    if ui.checkbox(&mut left, "faces left").changed() {
                        d.set_left(left);
                    }
                }
                "hide" => _ = ui.weak("The hero you play disappears until \"Player comes back\"."),
                "name_nine" => _ = ui.weak("The list of names comes up, and the scene waits for a pick."),
                "clear" => num(ui, d, 0, "this near", 700.0),
                "shake" => {
                    let mut v = d.num(0, 2.0);
                    ui.label("strength");
                    if ui.add(egui::DragValue::new(&mut v).speed(0.1).range(0.0..=12.0)).changed() {
                        d.set(0, number(v));
                    }
                    secs(ui, d, 1, 0.3);
                }
                "follow" | "gone" => {}
                verb => {
                    let options = match verb {
                        "sound" => names(&p.sounds),
                        "music" => names(&p.tracks),
                        "film" => names(&p.films),
                        "join" => ["sakura", "kuro", "volt"].map(|s| (s.to_string(), String::new())).to_vec(),
                        "mark" => p.marks.iter().map(|(a, b)| (a.clone(), b.clone())).collect(),
                        _ => vec![],
                    };
                    let mut v = d.arg(0).to_string();
                    if pick(ui, ("value", n), &mut v, "which?", &options, matches!(verb, "mark" | "cue") || line::verb(verb).is_none()) {
                        d.set(0, v.replace(' ', "_"));
                    }
                }
            }
        });
        if matches!(d.verb.as_str(), "walk" | "drop" | "leap" | "fly" | "camera" | "fade") && d.arg(0) != "hero" {
            ui.checkbox(&mut d.meanwhile, "Carry on meanwhile").on_hover_text("The next step doesn't wait for this one to end");
        }
    }
}

/// Who an entry is about, so that a new one can be about the same person.
fn about(e: &Entry) -> Option<String> {
    match &e.body {
        Body::Talk(v) => v.first().map(|v| v.who.clone()),
        Body::Direction(d) if line::verb(&d.verb).is_some_and(|v| v.person) => Some(d.arg(0).into()),
        _ => None,
    }
}

/// The file's text with a second node like this one behind it, and its name.
/// Marks have to be new too, or having seen one would mean having seen both.
pub fn copy_node(d: &crate::project::Doc, section: usize, marks: &std::collections::BTreeMap<String, String>) -> (String, String) {
    let s = &d.sections[section];
    let old = s.attr("name").unwrap_or("Talk").to_string();
    let parent = s.attr("parent").unwrap_or(".");
    let stem = old.trim_end_matches(|c: char| c.is_ascii_digit());
    let taken = |n: &str| d.sections.iter().any(|x| x.attr("name") == Some(n) && x.attr("parent") == Some(parent));
    let name = (2..).map(|i| format!("{stem}{i}")).find(|n| !taken(n)).unwrap();
    let mut part = d.text[s.span.clone()].trim_end().to_string();
    let header_end = part.find("]\n").map_or(part.len(), |i| i + 1);
    let mut header = part[..header_end].replacen(&format!("name=\"{old}\""), &format!("name=\"{name}\""), 1);
    // Newer Godots number their nodes. Two can't share a number; without one it gets its own.
    if let Some(i) = header.find(" unique_id=") {
        let end = header[i + 1..].find([' ', ']']).map_or(header.len(), |e| i + 1 + e);
        header.replace_range(i..end, "");
    }
    part.replace_range(..header_end, &header);
    if let Some(mark) = d.string(section, "mark_id").filter(|m| !m.is_empty()) {
        let new = (2..).map(|i| format!("{mark}_{i}")).find(|m| !marks.contains_key(m)).unwrap();
        part = part.replacen(&format!("mark_id = &{}", gt::quote(&mark)), &format!("mark_id = &{}", gt::quote(&new)), 1);
    }
    if let Some((x, y)) = d.raw(section, "position").and_then(gt::vector2) {
        part = part.replacen(&format!("position = {}", d.raw(section, "position").unwrap()), &format!("position = Vector2({}, {})", number(x + 40.0), number(y)), 1);
    }
    let end = s.span.start + d.text[s.span.clone()].trim_end().len();
    (gt::splice(&d.text, vec![(end..end, format!("\n\n{part}"))]), name)
}
