//! What is still wrong: the bible's own list of inconsistencies, mistakes the
//! app found in the game, and old names that shouldn't be there any more.

use crate::app::{App, Page};
use crate::bible::{Question, Watch, plain};
use crate::checks::Level;
use crate::line::Entry;
use crate::project::{Address, ListAt};
use crate::widgets::*;
use eframe::egui::{self, Color32, RichText, Ui};

#[derive(Default)]
pub struct State {
    answering: Option<(String, String)>,
    old: String,
    new: String,
    settled: bool,
    hits: Vec<(String, Vec<Hit>)>,
    seen: usize,
}

/// A line of the game that has some words in it.
#[derive(Clone)]
pub struct Hit {
    pub item: Address,
    pub list: Option<ListAt>,
    pub entry: usize,
    pub title: String,
    pub text: String,
}

/// Where a "Where" goes.
enum Place {
    Item(Address, String),
    Heading(String),
}

impl App {
    pub fn search(&self, words: &str, most: usize) -> Vec<Hit> {
        let Some(p) = &self.project else { return vec![] };
        let wanted = plain(words).to_lowercase();
        let mut out = vec![];
        if wanted.len() < 3 {
            return out;
        }
        for (i, it) in p.items.iter().enumerate() {
            let d = &p.docs[it.doc];
            // Quick look at the whole file first.
            for t in &it.texts {
                if let Some(s) = d.string(it.section, t).filter(|s| plain(s).to_lowercase().contains(&wanted)) {
                    out.push(Hit { item: p.address(i), list: None, entry: 0, title: it.title.clone(), text: s });
                }
            }
            for l in &it.lists {
                for (n, e) in d.list(l).iter().enumerate() {
                    let text = Entry::text(e);
                    if plain(&text).to_lowercase().contains(&wanted) {
                        out.push(Hit { item: p.address(i), list: Some(l.clone()), entry: n, title: it.title.clone(), text });
                    }
                }
            }
            if out.len() >= most {
                break;
            }
        }
        out
    }

    fn cached(&mut self, words: &str) -> Vec<Hit> {
        if let Some((_, h)) = self.fix_ui.hits.iter().find(|(w, _)| w == words) {
            return h.clone();
        }
        let h = self.search(words, 12);
        self.fix_ui.hits.push((words.into(), h.clone()));
        h
    }

    /// "ward7.tscn RelayTalk", "data/lore/x.tres" or a heading.
    fn place(&self, s: &str) -> Option<Place> {
        let p = self.project.as_ref()?;
        let (file, node) = s.split_once(' ').unwrap_or((s, ""));
        if file.ends_with(".tscn") || file.ends_with(".tres") {
            let i = p.items.iter().position(|i| {
                let path = &p.docs[i.doc].path;
                (path == file || path.ends_with(&format!("/{file}"))) && (node.is_empty() || i.title == node)
            })?;
            return Some(Place::Item(p.address(i), format!("{} {}", p.items[i].kind.icon(), p.items[i].title)));
        }
        let (rows, _) = self.bible.as_ref()?.rows("Story bible");
        rows.iter().any(|r| r.text.starts_with('#') && plain(r.text.trim_start_matches('#')) == plain(s)).then(|| Place::Heading(s.to_string()))
    }

    fn show_hit(&mut self, h: &Hit) {
        self.reveal_item = true;
        match &h.list {
            Some(l) => self.go_to(h.item.clone(), l, h.entry),
            None => self.select(h.item.clone(), None),
        }
    }

    pub fn fix_page(&mut self, ui: &mut Ui) {
        // Search again when the game's words have changed.
        let now = self.project.as_ref().map_or(0, |p| p.docs.iter().map(|d| d.version as usize).sum());
        if now != self.fix_ui.seen {
            self.fix_ui.seen = now;
            self.fix_ui.hits.clear();
        }
        let questions = self.bible.as_ref().map(|b| b.questions()).unwrap_or_default();
        egui::CentralPanel::default().show(ui, |ui| {
            egui::ScrollArea::vertical().auto_shrink([false, false]).show(ui, |ui| {
                ui.set_max_width(980.0);
                self.found_problems(ui);
                self.old_names(ui);
                let (done, open): (Vec<_>, Vec<_>) = questions.into_iter().partition(|q| self.bible.as_ref().is_some_and(|b| b.answer(q).is_some()));
                ui.add_space(10.0);
                ui.heading(format!("Story inconsistencies ({})", open.len()));
                ui.label(RichText::new("From the list at the end of the Story bible. Your answer is kept in private/new-canon.md, and Claude carries it into the bible and the game's scenes.").small().color(FAINT));
                if open.is_empty() {
                    ui.colored_label(GOOD, "✔ Nothing is open.");
                }
                let mut group = String::new();
                for q in &open {
                    if q.group != group {
                        group = q.group.clone();
                        ui.add_space(8.0);
                        ui.label(RichText::new(&group).strong().color(ACCENT));
                    }
                    self.question(ui, q);
                }
                if !done.is_empty() {
                    ui.add_space(10.0);
                    ui.checkbox(&mut self.fix_ui.settled, format!("Show the {} you've answered", done.len()));
                    if self.fix_ui.settled {
                        for q in &done {
                            self.question(ui, q);
                        }
                    }
                }
                ui.add_space(60.0);
            });
        });
    }

    fn found_problems(&mut self, ui: &mut Ui) {
        ui.add_space(8.0);
        ui.heading(format!("Mistakes in the game's lines ({})", self.problems.len()));
        if self.problems.is_empty() {
            ui.colored_label(GOOD, "✔ Every line fits, everybody is on stage before they move, and nothing waits for something that can't happen.");
        }
        let mut go = None;
        for x in self.problems.iter().take(200) {
            let Some(p) = &self.project else { return };
            let title = p.find(&x.item).map_or(String::new(), |i| p.items[i].title.clone());
            ui.horizontal(|ui| {
                ui.label(RichText::new("⚠").color(if x.level == Level::Wrong { WRONG } else { LOOK })).on_hover_text(if x.level == Level::Wrong { "The game's own tests would fail" } else { "Worth a look" });
                if ui.link(format!("{title}, step {}", x.entry + 1)).on_hover_text(&x.item.path).clicked() {
                    go = Some((x.item.clone(), x.list.clone(), x.entry));
                }
                ui.label(&x.text);
            });
        }
        if let Some((a, l, n)) = go {
            self.go_to(a, &l, n);
        }
    }

    fn old_names(&mut self, ui: &mut Ui) {
        ui.add_space(10.0);
        ui.heading("Words that shouldn't be there any more");
        ui.label(RichText::new("When something is renamed, put the old name here. Every place that still says it is listed until it's gone.").small().color(FAINT));
        let watch = self.bible.as_ref().map(|b| b.watch.clone()).unwrap_or_default();
        let mut gone = None;
        let mut show = None;
        for (i, w) in watch.iter().enumerate() {
            let hits = self.cached(&w.old);
            ui.horizontal(|ui| {
                let (mark, color) = if hits.is_empty() { ("✔", GOOD) } else { ("⚠", LOOK) };
                ui.colored_label(color, mark);
                ui.label(RichText::new(&w.old).strong());
                if !w.new.is_empty() {
                    ui.label(format!("is now {}", w.new));
                }
                if ui.small_button("✖").on_hover_text("Stop looking for it").clicked() {
                    gone = Some(i);
                }
            });
            for h in &hits {
                hit_link(ui, h, &mut show);
            }
        }
        let mut add = false;
        ui.horizontal(|ui| {
            ui.add(egui::TextEdit::singleline(&mut self.fix_ui.old).hint_text("Old name").desired_width(170.0));
            ui.add(egui::TextEdit::singleline(&mut self.fix_ui.new).hint_text("New name").desired_width(170.0));
            add = ui.add_enabled(self.fix_ui.old.trim().len() > 2, egui::Button::new("+ Look for it")).clicked();
        });
        if let Some(b) = self.bible.as_mut().filter(|_| add || gone.is_some()) {
            if let Some(i) = gone {
                b.watch.remove(i);
            }
            if add {
                b.watch.push(Watch { old: self.fix_ui.old.trim().into(), new: self.fix_ui.new.trim().into() });
                self.fix_ui.old.clear();
                self.fix_ui.new.clear();
            }
            if let Err(e) = b.save() {
                self.say(e, WRONG);
            }
        }
        if let Some(h) = show {
            self.show_hit(&h);
        }
    }

    fn question(&mut self, ui: &mut Ui, q: &Question) {
        let answer = self.bible.as_ref().and_then(|b| b.answer(q)).map(String::from);
        let places: Vec<Place> = q.places.iter().filter_map(|s| self.place(s)).collect();
        let lines: Vec<Hit> = if places.is_empty() { q.quotes.iter().filter(|s| s.len() > 4).flat_map(|s| self.cached(s)).take(6).collect() } else { vec![] };
        let mut decide: Option<String> = None;
        let mut show = None;
        egui::Frame::new().fill(Color32::from_rgb(33, 31, 43)).inner_margin(10.0).corner_radius(6.0).show(ui, |ui| {
            ui.set_width(ui.available_width());
            ui.label(RichText::new(&q.title).strong().size(14.5).color(Color32::WHITE));
            if !q.body.is_empty() {
                ui.add(egui::Label::new(crate::bible_ui::pretty(&q.body, 13.5, Color32::from_rgb(210, 208, 222), ui.available_width())));
            }
            if let Some(s) = &q.suggestion {
                ui.add(egui::Label::new(crate::bible_ui::pretty(&format!("*Suggestion:* {s}"), 13.5, GOOD, ui.available_width())));
            }
            if !places.is_empty() {
                ui.horizontal_wrapped(|ui| {
                    ui.small("Go to:");
                    for pl in &places {
                        match pl {
                            Place::Item(a, name) => {
                                if ui.button(name).on_hover_text(&a.path).clicked() {
                                    self.reveal_item = true;
                                    self.select(a.clone(), None);
                                }
                            }
                            Place::Heading(h) => {
                                if ui.button(format!("📖 {h}")).clicked() {
                                    self.bible_ui.master = 0;
                                    self.bible_ui.jump = Some(h.clone());
                                    self.page = Page::Bible;
                                }
                            }
                        }
                    }
                });
            }
            for h in &lines {
                hit_link(ui, h, &mut show);
            }
            if let Some(a) = &answer {
                ui.label(RichText::new(format!("✔ You said: {a}")).color(ACCENT));
            }
            let writing = self.fix_ui.answering.as_ref().is_some_and(|(t, _)| *t == q.title);
            if writing {
                let text = &mut self.fix_ui.answering.as_mut().unwrap().1;
                ui.add(egui::TextEdit::multiline(text).desired_rows(2).desired_width(f32::INFINITY).hint_text("How is it, then?"));
            }
            ui.horizontal(|ui| {
                if writing {
                    let text = self.fix_ui.answering.as_ref().unwrap().1.clone();
                    if ui.add_enabled(!text.trim().is_empty(), egui::Button::new("✔ Settle it")).clicked() {
                        decide = Some(text);
                    }
                    if ui.button("Not now").clicked() {
                        self.fix_ui.answering = None;
                    }
                } else if answer.is_some() {
                    if ui.small_button("Take it back").clicked() {
                        decide = Some(String::new());
                    }
                } else {
                    if q.suggestion.is_some() && ui.button("✔ Go with the suggestion").clicked() {
                        decide = q.suggestion.as_ref().map(|s| format!("Go with the suggestion: {s}"));
                    }
                    if ui.button("✏ Write my own answer").clicked() {
                        self.fix_ui.answering = Some((q.title.clone(), String::new()));
                    }
                }
            });
        });
        ui.add_space(4.0);
        if let Some(text) = decide {
            self.fix_ui.answering = None;
            if let Some(b) = &mut self.bible {
                b.decide(q, &text);
                if let Err(e) = b.save() {
                    self.say(e, WRONG);
                }
            }
        }
        if let Some(h) = show {
            self.show_hit(&h);
        }
    }
}

fn hit_link(ui: &mut Ui, h: &Hit, show: &mut Option<Hit>) {
    ui.horizontal(|ui| {
        ui.add_space(14.0);
        if ui.link(&h.title).on_hover_text(&h.item.path).clicked() {
            *show = Some(h.clone());
        }
        ui.add(egui::Label::new(RichText::new(&h.text).small().color(FAINT)).truncate());
    });
}
