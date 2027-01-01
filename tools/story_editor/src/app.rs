//! The window: the pages, the list on the left, saving and undoing.

use crate::bible::Bible;
use crate::checks::{self, Level, Problem};
use crate::godot::{self, Job, Picture};
use crate::line::Entry;
use crate::play::{Plan, Pretend, Room, Spot};
use crate::project::{Address, GROUPS, Kind, ListAt, Placement, Project, Solid};
use crate::sheets::Sheets;
use crate::widgets::*;
use eframe::egui::{self, Color32, Key, Modifiers, RichText, Ui};
use serde::{Deserialize, Serialize};
use std::collections::{BTreeMap, HashMap, HashSet};
use std::path::PathBuf;
use std::time::Instant;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub enum Page {
    #[default]
    Story,
    Bible,
    Fix,
    Setup,
}

#[derive(Default, Serialize, Deserialize)]
#[serde(default)]
pub struct Settings {
    pub project: String,
    pub godot: String,
    pub zoom: f32,
}

/// The open scene, worked out from its lines. Made again whenever they change.
pub struct Open {
    pub item: Address,
    pub version: u64,
    pub pretend: Pretend,
    pub list: usize,
    pub at: ListAt,
    pub entries: Vec<Entry>,
    pub plan: Plan,
    pub solids: Vec<Solid>,
    /// Where the scene's node is in its own file.
    pub node: Spot,
    pub placement: Option<Placement>,
    pub problems: Vec<Problem>,
}

/// Something being dragged on the stage or the timeline.
#[derive(Clone, Debug)]
pub enum Drag {
    Actor { entry: usize, from: Spot },
    Hero { entry: usize, from: f32 },
    Camera { entry: usize, from: Spot },
    Pan,
    Length { entry: usize, from: f32 },
    Block { entry: usize },
    Card { entry: usize },
}

pub struct App {
    pub dirs: Dirs,
    pub settings: Settings,
    pub project: Option<Project>,
    pub sheets: Sheets,
    pub bible: Option<Bible>,
    pub page: Page,
    pub trouble: Option<String>,
    pub notice: Option<(String, Color32, Instant)>,

    pub sel: Option<Address>,
    pub sel_list: usize,
    pub sel_entry: Option<usize>,
    pub open: Option<Open>,
    /// The card in the list has to come into view.
    pub reveal: bool,
    pub reveal_item: bool,
    pub find: String,
    found: Option<(String, u64, HashSet<(usize, usize)>)>,
    pub kinds: Option<Kind>,

    undo: Vec<(String, String)>,
    redo: Vec<(String, String)>,
    /// What the last change belonged to, so that typing a word is one undo.
    last_change: Option<(egui::Id, Instant)>,

    pub problems: Vec<Problem>,
    checked: u64,
    check_at: Option<Instant>,

    pub pretend: Pretend,
    pub time: f32,
    pub playing: bool,
    /// Look through the game's camera, or at the whole stage.
    pub through_camera: bool,
    pub middle: Spot,
    pub zoom: f32,
    pub fit_view: bool,
    /// Dragging somebody makes them move there, instead of fixing where they were.
    pub drag_moves: bool,
    pub drag: Option<Drag>,
    pub timeline_zoom: f32,
    pub pictures: HashMap<PathBuf, Vec<Picture>>,
    pub job: Option<(Job, String)>,

    pub bible_ui: crate::bible_ui::State,
    pub fix_ui: crate::fix_ui::State,
    disk_at: Instant,
    pub quitting: bool,
}

pub struct Dirs {
    pub config: PathBuf,
    pub cache: PathBuf,
    pub data: PathBuf,
}

impl Dirs {
    fn new() -> Self {
        let home = PathBuf::from(std::env::var("HOME").unwrap_or(".".into()));
        let dir = |var: &str, or: &str| std::env::var(var).ok().filter(|v| !v.is_empty()).map_or(home.join(or), PathBuf::from).join("beacon-story-editor");
        Dirs { config: dir("XDG_CONFIG_HOME", ".config"), cache: dir("XDG_CACHE_HOME", ".cache"), data: dir("XDG_DATA_HOME", ".local/share") }
    }
}

/// Looks for the game near the app, then in the usual places.
fn find_project(told: &str) -> Option<PathBuf> {
    let home = PathBuf::from(std::env::var("HOME").unwrap_or_default());
    let mut places: Vec<PathBuf> = vec![];
    if let Some(arg) = std::env::args().nth(1) {
        places.push(arg.into());
    }
    if !told.is_empty() {
        places.push(told.into());
    }
    for start in [std::env::current_dir().ok(), std::env::current_exe().ok()].into_iter().flatten() {
        places.extend(start.ancestors().map(PathBuf::from));
    }
    places.extend([home.join("projects/bheroes"), home.join("bheroes")]);
    places.into_iter().find(|p| crate::project::is_project(p))
}

impl App {
    pub fn new(cc: &eframe::CreationContext<'_>) -> Self {
        style(&cc.egui_ctx);
        let dirs = Dirs::new();
        let mut settings: Settings = std::fs::read_to_string(dirs.config.join("settings.json")).ok().and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_default();
        if settings.zoom < 0.5 {
            settings.zoom = 1.0;
        }
        if !PathBuf::from(&settings.godot).is_file() {
            settings.godot = godot::find_godot().map(|p| p.display().to_string()).unwrap_or_default();
        }
        cc.egui_ctx.set_zoom_factor(settings.zoom);
        let mut app = App {
            dirs,
            project: None,
            sheets: Sheets::new(std::path::Path::new(""), BTreeMap::new()),
            bible: None,
            page: Page::Story,
            trouble: None,
            notice: None,
            sel: None,
            sel_list: 0,
            sel_entry: None,
            open: None,
            reveal: false,
            reveal_item: false,
            find: String::new(),
            found: None,
            kinds: None,
            undo: vec![],
            redo: vec![],
            last_change: None,
            problems: vec![],
            checked: 0,
            check_at: None,
            pretend: Pretend::default(),
            time: 0.0,
            playing: false,
            through_camera: true,
            middle: (0.0, 0.0),
            zoom: 1.0,
            fit_view: true,
            drag_moves: false,
            drag: None,
            timeline_zoom: 40.0,
            pictures: HashMap::new(),
            job: None,
            bible_ui: Default::default(),
            fix_ui: Default::default(),
            disk_at: Instant::now(),
            quitting: false,
            settings,
        };
        match find_project(&app.settings.project) {
            Some(p) => app.open_project(p, &cc.egui_ctx),
            None => {
                load_fonts(&cc.egui_ctx, None);
                app.page = Page::Setup;
            }
        }
        app
    }

    pub fn open_project(&mut self, root: PathBuf, ctx: &egui::Context) {
        load_fonts(ctx, Some(&root));
        match Project::open(&root, self.dirs.data.join("backups")) {
            Ok(p) => {
                self.sheets = Sheets::new(&root, p.sheets.clone());
                self.bible = Some(Bible::open(&root, self.dirs.data.join("backups")));
                self.settings.project = root.display().to_string();
                self.problems = checks::check_all(&p, &self.sheets);
                self.project = Some(p);
                (self.trouble, self.sel, self.open, self.sel_entry) = (None, None, None, None);
                self.undo.clear();
                self.redo.clear();
                if self.page == Page::Setup {
                    self.page = Page::Story;
                }
                self.keep_settings();
            }
            Err(e) => self.trouble = Some(e),
        }
    }

    pub fn keep_settings(&mut self) {
        let _ = std::fs::create_dir_all(&self.dirs.config);
        let text = serde_json::to_string_pretty(&self.settings).unwrap_or_default();
        if let Err(e) = std::fs::write(self.dirs.config.join("settings.json"), text) {
            self.say(format!("Can't keep the settings: {e}"), WRONG);
        }
    }

    pub fn say(&mut self, text: impl Into<String>, color: Color32) {
        self.notice = Some((text.into(), color, Instant::now()));
    }

    // ---------------------------------------------------------------- changing

    /// Every change goes through here, so that all of them can be undone.
    pub fn change(&mut self, doc: usize, text: String, what: egui::Id) {
        let Some(p) = &mut self.project else { return };
        let d = &mut p.docs[doc];
        if d.text == text {
            return;
        }
        let same = self.last_change.as_ref().is_some_and(|(id, at)| *id == what && at.elapsed().as_secs_f32() < 1.5);
        if !same || self.undo.is_empty() {
            self.undo.push((d.path.clone(), d.text.clone()));
            if self.undo.len() > 200 {
                self.undo.remove(0);
            }
        }
        self.redo.clear();
        self.last_change = Some((what, Instant::now()));
        d.set_text(text);
        self.check_at = Some(Instant::now());
    }

    pub fn change_list(&mut self, at: &ListAt, entries: &[Entry], what: egui::Id) {
        let Some(doc) = self.sel.as_ref().and_then(|a| self.project.as_ref()?.doc_at(&a.path)) else { return };
        let text = self.project.as_ref().unwrap().docs[doc].with_list(at, entries);
        self.change(doc, text, what);
    }

    /// The next change is a new one, even if it's to the same thing.
    pub fn end_change(&mut self) {
        self.last_change = None;
    }

    fn step_back(&mut self, forward: bool) {
        let (from, to) = if forward { (&mut self.redo, &mut self.undo) } else { (&mut self.undo, &mut self.redo) };
        let Some((path, text)) = from.pop() else { return };
        let Some(p) = &mut self.project else { return };
        let Some(doc) = p.doc_at(&path) else { return };
        to.push((path.clone(), p.docs[doc].text.clone()));
        let same_shape = crate::godot_text::parse(&text).len() == p.docs[doc].sections.len();
        p.docs[doc].set_text(text);
        p.index();
        self.last_change = None;
        self.check_at = Some(Instant::now());
        // Show what changed, if it's somewhere else.
        if self.sel.as_ref().is_none_or(|a| a.path != path) || !same_shape {
            if let Some(i) = p.items.iter().position(|i| i.doc == doc) {
                let a = p.address(i);
                self.select(a, None);
            }
        }
    }

    pub fn dirty(&self) -> usize {
        self.project.as_ref().map_or(0, |p| p.docs.iter().filter(|d| d.dirty()).count())
    }

    pub fn save_all(&mut self) -> bool {
        let Some(p) = &mut self.project else { return true };
        let (mut saved, mut failed) = (0, None);
        for i in 0..p.docs.len() {
            if p.docs[i].dirty() {
                match p.save(i) {
                    Ok(()) => saved += 1,
                    Err(e) => failed = Some(e),
                }
            }
        }
        p.index();
        match failed {
            Some(e) => {
                self.say(e, WRONG);
                false
            }
            None => {
                if saved > 0 {
                    self.say(format!("Saved {saved} file{}", if saved == 1 { "" } else { "s" }), GOOD);
                }
                true
            }
        }
    }

    // --------------------------------------------------------------- choosing

    pub fn select(&mut self, a: Address, entry: Option<usize>) {
        let fresh = self.sel.as_ref() != Some(&a);
        if self.sel.as_ref() != Some(&a) {
            self.sel_list = 0;
            self.time = 0.0;
            self.playing = false;
            self.fit_view = true;
            self.open = None;
            self.end_change();
        }
        self.sel = Some(a);
        self.sel_entry = entry;
        self.reveal = entry.is_some();
        self.page = Page::Story;
        // Most scenes start black and empty, so open on the first words.
        if fresh && entry.is_none() {
            self.refresh_open();
            let first = self.open.as_ref().and_then(|o| o.entries.iter().position(|e| matches!(e.body, crate::line::Body::Talk(_))));
            if let Some(n) = first {
                self.show_entry(n);
            }
        }
    }

    /// Opens an entry, and puts the picture at its moment.
    pub fn go_to(&mut self, a: Address, list: &ListAt, entry: usize) {
        let which = self.project.as_ref().and_then(|p| p.items[p.find(&a)?].lists.iter().position(|l| l == list));
        self.select(a, Some(entry));
        self.sel_list = which.unwrap_or(0);
        self.reveal_item = true;
        self.refresh_open();
        self.show_entry(entry);
    }

    /// Moves the playhead to where an entry can be seen best.
    pub fn show_entry(&mut self, entry: usize) {
        self.sel_entry = Some(entry);
        self.playing = false;
        if let Some(s) = self.open.as_ref().and_then(|o| o.plan.steps.get(entry)) {
            let talk = matches!(self.open.as_ref().unwrap().entries[entry].body, crate::line::Body::Talk(_));
            self.time = if talk { (s.start + 0.05).min(s.end) } else { s.end };
        }
    }

    /// Works the open scene out again if anything about it changed.
    pub fn refresh_open(&mut self) {
        let (Some(a), Some(p)) = (&self.sel, &self.project) else {
            self.open = None;
            return;
        };
        let Some(item) = p.find(a) else {
            self.open = None;
            return;
        };
        let it = &p.items[item];
        let d = &p.docs[it.doc];
        let list = self.sel_list.min(it.lists.len().saturating_sub(1));
        if self.open.as_ref().is_some_and(|o| o.item == *a && o.version == d.version && o.pretend == self.pretend && o.list == list) {
            return;
        }
        let Some(at) = it.lists.get(list).cloned() else {
            self.open = None;
            return;
        };
        let entries = d.list(&at);
        let node = d.place(it.section);
        let hub = d.script(it.section).ends_with("hub_scene.gd");
        let room: Room = if it.kind == Kind::Scene {
            let starts = d.raw(it.section, "starts").unwrap_or("").to_string();
            let mut room: Room = checks::in_the_room(p, it.doc).into_iter().map(|(w, (s, x, y, left))| (w, (s, (x - node.0, y - node.1), left))).collect();
            // starts = {"KURO": 1320.0}
            for part in starts.trim_matches(['{', '}']).split(',') {
                if let Some((who, x)) = part.split_once(':') {
                    if let (Some(r), Ok(x)) = (room.get_mut(who.trim().trim_matches('"')), x.trim().parse::<f32>()) {
                        r.1.0 = x - node.0;
                    }
                }
            }
            room
        } else {
            Room::new()
        };
        let _ = hub;
        let plan = crate::play::plan(&entries, &self.pretend, &room, d.flag(it.section, "opening"), &self.sheets);
        let mut problems = vec![];
        checks::check_item(p, &self.sheets, item, &mut problems);
        // Nobody should stand inside a wall.
        let mut solids = p.solids(it.doc);
        let placement = p.placements(&d.path).into_iter().next();
        if d.path.starts_with("scenes/story/") {
            if let Some((level, x, y)) = p.fight_place(&d.path) {
                solids = p.doc_at(&level).map(|l| p.solids(l)).unwrap_or_default();
                for s in &mut solids {
                    s.x -= x;
                    s.y -= y;
                }
            } else if let Some(pl) = &placement {
                solids = p.doc_at(&pl.level).map(|l| p.solids(l)).unwrap_or_default();
                for s in &mut solids {
                    s.x -= pl.at.0;
                    s.y -= pl.at.1;
                }
            }
        }
        if it.kind == Kind::Scene {
            for (n, e) in entries.iter().enumerate() {
                if let crate::line::Body::Direction(dir) = &e.body {
                    let to = match dir.verb.as_str() {
                        "cast" => (dir.num(2, 0.0), dir.num(3, 0.0)),
                        "drop" | "leap" | "fly" => (dir.num(1, 0.0), dir.num(2, 0.0)),
                        "hero" => (dir.num(0, 0.0), 0.0),
                        _ => continue,
                    };
                    if to.1 == 0.0 {
                        if let Some(what) = checks::stands_in(&solids, node.0 + to.0, node.1 + to.1) {
                            problems.push(Problem { level: Level::Look, item: a.clone(), list: at.clone(), entry: n, text: format!("Ends up inside {what}") });
                        }
                    }
                }
            }
        }
        self.open = Some(Open { item: a.clone(), version: d.version, pretend: self.pretend.clone(), list, at, entries, plan, solids, node, placement, problems });
        let o = self.open.as_ref().unwrap();
        self.time = self.time.min(o.plan.length);
        if self.sel_entry.is_some_and(|e| e >= o.entries.len()) {
            self.sel_entry = None;
        }
    }

    /// Where the open scene is for Godot.
    pub fn spot(&self) -> Option<godot::Spot> {
        let (p, o) = (self.project.as_ref()?, self.open.as_ref()?);
        let d = &p.docs[p.doc_at(&o.item.path)?];
        if let Some((level, x, y)) = p.fight_place(&d.path) {
            return Some(godot::Spot { level, target: format!("{}@{x},{y}", d.path) });
        }
        let pl = o.placement.as_ref()?;
        let own = d.node_path(o.item.section);
        let target = [pl.node.as_str(), own.trim_start_matches('.')].iter().filter(|s| !s.is_empty()).copied().collect::<Vec<_>>().join("/");
        Some(godot::Spot { level: pl.level.clone(), target })
    }

    fn watch(&mut self, ctx: &egui::Context) {
        if self.disk_at.elapsed().as_secs() >= 2 {
            self.disk_at = Instant::now();
            if let Some(p) = &mut self.project {
                let changed = p.look_at_disk();
                if !changed.is_empty() {
                    // Undo would bring back the old file and lose what the other program did.
                    self.undo.retain(|(path, _)| !changed.contains(path));
                    self.redo.retain(|(path, _)| !changed.contains(path));
                    self.check_at = Some(Instant::now());
                    if self.sel.as_ref().is_some_and(|a| changed.contains(&a.path) && self.project.as_ref().unwrap().find(a).is_none()) {
                        self.sel = None;
                    }
                    self.say(format!("Read {} again, because it changed on the disk", changed.join(", ")), GOOD);
                }
            }
            if let Some(b) = &mut self.bible {
                b.look_at_disk();
                if b.arrived > 0 {
                    let n = std::mem::take(&mut b.arrived);
                    self.say(format!("{n} of your edits {} now in the real bible", if n == 1 { "is" } else { "are" }), GOOD);
                }
            }
        }
        if self.check_at.is_some_and(|t| t.elapsed().as_secs_f32() > 0.6) {
            self.check_at = None;
            if let Some(p) = &mut self.project {
                p.index();
                self.problems = checks::check_all(p, &self.sheets);
                self.checked += 1;
            }
        }
        if let Some((job, _)) = &self.job {
            let (done, folder) = match job {
                Job::Pictures { folder, done } => (done.try_recv(), Some(folder.clone())),
                Job::Play { done } => (done.try_recv(), None),
            };
            if let Ok(result) = done {
                self.job = None;
                match (result, folder) {
                    (Err(e), _) => self.say(e, WRONG),
                    (Ok(()), Some(f)) => {
                        let got = godot::load_pictures(&f, ctx);
                        self.say(format!("{} pictures of the stage are in", got.len()), GOOD);
                        self.pictures.insert(f, got);
                    }
                    _ => {}
                }
            }
        }
        ctx.request_repaint_after(std::time::Duration::from_millis(700));
    }

    fn keys(&mut self, ctx: &egui::Context) {
        let command = |k: Key, m: Modifiers| ctx.input_mut(|i| i.consume_key(m, k));
        if command(Key::S, Modifiers::COMMAND) {
            self.save_all();
        }
        // In a text box, Ctrl+Z belongs to the box.
        if ctx.text_edit_focused() || self.page != Page::Story {
            return;
        }
        // A button keeps the keyboard after a click, and Space would press it
        // again. Here Space plays the scene.
        if let Some(id) = ctx.memory(|m| m.focused()) {
            ctx.memory_mut(|m| m.surrender_focus(id));
        }
        if command(Key::Z, Modifiers::COMMAND | Modifiers::SHIFT) || command(Key::Y, Modifiers::COMMAND) {
            self.step_back(true);
        } else if command(Key::Z, Modifiers::COMMAND) {
            self.step_back(false);
        }
        self.stage_keys(ctx);
    }

    // ------------------------------------------------------------ the window

    fn top(&mut self, ui: &mut Ui) {
        egui::Panel::top("top").show(ui, |ui| {
            ui.add_space(4.0);
            ui.horizontal(|ui| {
                ui.label(RichText::new("Beacon story editor").strong().color(ACCENT));
                ui.separator();
                let open = self.bible.as_ref().map_or(0, |b| b.questions().iter().filter(|q| b.answer(q).is_none()).count());
                let wrong = self.problems.iter().filter(|p| p.level == Level::Wrong).count();
                let fix = open + wrong;
                let waiting = self.bible.as_ref().map_or(0, |b| b.edits.len());
                for (page, name) in [
                    (Page::Story, "🎬  Scenes and dialogue".to_string()),
                    (Page::Bible, if waiting > 0 { format!("📖  Story bible ({waiting} edited)") } else { "📖  Story bible".into() }),
                    (Page::Fix, if fix > 0 { format!("⚠  To fix ({fix})") } else { "✔  To fix".into() }),
                    (Page::Setup, "⚙  Settings".into()),
                ] {
                    if ui.selectable_label(self.page == page, name).clicked() {
                        self.page = page;
                    }
                }
                ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                    let n = self.dirty();
                    let save = egui::Button::new(if n > 0 { format!("💾  Save ({n})") } else { "💾  Saved".into() });
                    if ui.add_enabled(n > 0, if n > 0 { save.fill(Color32::from_rgb(130, 70, 25)) } else { save }).on_hover_text("Ctrl+S. The old version is kept as a backup.").clicked() {
                        self.save_all();
                    }
                    if ui.add_enabled(!self.redo.is_empty(), egui::Button::new("⟳")).on_hover_text("Do it again (Ctrl+Shift+Z)").clicked() {
                        self.step_back(true);
                    }
                    if ui.add_enabled(!self.undo.is_empty(), egui::Button::new("⟲ Undo")).on_hover_text("Ctrl+Z").clicked() {
                        self.step_back(false);
                    }
                    if let Some((_, what)) = &self.job {
                        ui.spinner();
                        ui.label(what);
                    } else if let Some((text, color, at)) = &self.notice {
                        if at.elapsed().as_secs() < 12 {
                            ui.add(egui::Label::new(RichText::new(shorten(text, 110)).color(*color)).truncate()).on_hover_text(text);
                        }
                    }
                });
            });
            ui.add_space(4.0);
        });
    }

    fn clashes(&mut self, ui: &mut Ui) {
        let Some(p) = &mut self.project else { return };
        for i in 0..p.docs.len() {
            if p.docs[i].clash.is_none() {
                continue;
            }
            let mut choice = None;
            egui::Panel::top(("clash", i)).show(ui, |ui| {
                ui.horizontal_wrapped(|ui| {
                    ui.colored_label(LOOK, format!("⚠ {} was changed by another program (Godot, perhaps) while you were editing it.", p.docs[i].path));
                    if ui.button("Keep mine").on_hover_text("The other change is lost, but there's a backup of it.").clicked() {
                        choice = Some(true);
                    }
                    if ui.button("Take theirs").on_hover_text("Your unsaved edits to this file are lost.").clicked() {
                        choice = Some(false);
                    }
                });
            });
            if let Some(mine) = choice {
                if !mine {
                    let path = p.docs[i].path.clone();
                    self.undo.retain(|(x, _)| *x != path);
                    self.redo.retain(|(x, _)| *x != path);
                }
                p.settle(i, mine);
                self.check_at = Some(Instant::now());
                break;
            }
        }
    }

    fn matches(&mut self) -> Option<&HashSet<(usize, usize)>> {
        let wanted = self.find.trim().to_lowercase();
        if wanted.is_empty() {
            return None;
        }
        let p = self.project.as_ref()?;
        if self.found.as_ref().is_none_or(|(w, v, _)| *w != wanted || *v != self.checked) {
            let mut hits = HashSet::new();
            for it in &p.items {
                let d = &p.docs[it.doc];
                if it.title.to_lowercase().contains(&wanted) || d.path.contains(&wanted) || p.words_of(it).iter().any(|w| w.to_lowercase().contains(&wanted)) {
                    hits.insert((it.doc, it.section));
                }
            }
            self.found = Some((wanted, self.checked, hits));
        }
        self.found.as_ref().map(|f| &f.2)
    }

    fn tree(&mut self, ui: &mut Ui) {
        egui::Panel::left("tree").default_size(270.0).size_range(180.0..=460.0).show(ui, |ui| {
            ui.add_space(6.0);
            ui.add(egui::TextEdit::singleline(&mut self.find).hint_text("🔍  Find a name or any words").desired_width(f32::INFINITY));
            ui.horizontal_wrapped(|ui| {
                ui.spacing_mut().item_spacing.x = 3.0;
                for k in [Kind::Scene, Kind::Banter, Kind::People, Kind::Quest, Kind::Note, Kind::Other] {
                    let on = self.kinds == Some(k);
                    if ui.selectable_label(on, k.icon()).on_hover_text(format!("Only: {}", k.name())).clicked() {
                        self.kinds = if on { None } else { Some(k) };
                    }
                }
            });
            ui.separator();
            let hits = self.matches().cloned();
            let Some(p) = &self.project else { return };
            let bad: HashMap<&Address, Level> = self.problems.iter().rev().map(|x| (&x.item, x.level)).collect();
            let mut choose = None;
            let reveal = std::mem::take(&mut self.reveal_item);
            egui::ScrollArea::vertical().auto_shrink([false, false]).show(ui, |ui| {
                for (g, name) in GROUPS.iter().enumerate() {
                    let items: Vec<_> = p
                        .items
                        .iter()
                        .filter(|i| i.group == g && self.kinds.map_or(i.kind != Kind::Other || g > 7 || hits.is_some(), |k| k == i.kind) && hits.as_ref().is_none_or(|h| h.contains(&(i.doc, i.section))))
                        .collect();
                    if items.is_empty() {
                        continue;
                    }
                    let here = self.sel.as_ref().is_some_and(|a| items.iter().any(|i| i.section == a.section && p.docs[i.doc].path == a.path));
                    let force = if hits.is_some() && items.len() < 60 || reveal && here { Some(true) } else { None };
                    egui::CollapsingHeader::new(RichText::new(format!("{name}  ({})", items.len())).strong()).id_salt(g).open(force).show(ui, |ui| {
                        let mut file = usize::MAX;
                        let flat = matches!(g, 8..=10);
                        for i in items {
                            let d = &p.docs[i.doc];
                            if i.doc != file && !flat {
                                file = i.doc;
                                let short = d.path.rsplit('/').next().unwrap_or("").trim_end_matches(".tscn").trim_end_matches(".tres").replace('_', " ");
                                ui.add_space(3.0);
                                ui.label(RichText::new(short).small().color(FAINT)).on_hover_text(&d.path);
                            }
                            let a = Address { path: d.path.clone(), section: i.section };
                            let on = self.sel.as_ref() == Some(&a);
                            let mut text = RichText::new(format!("{} {}{}", i.kind.icon(), i.title, if d.dirty() { " •" } else { "" }));
                            match bad.get(&a) {
                                Some(Level::Wrong) => text = text.color(WRONG),
                                Some(Level::Look) => text = text.color(LOOK),
                                None => {}
                            }
                            let r = ui.selectable_label(on, text);
                            if on && reveal {
                                r.scroll_to_me(Some(egui::Align::Center));
                            }
                            if r.on_hover_text(i.kind.name()).clicked() {
                                choose = Some(a);
                            }
                        }
                    });
                }
            });
            if let Some(a) = choose {
                self.select(a, None);
            }
        });
    }

    fn setup(&mut self, ui: &mut Ui) {
        egui::CentralPanel::default().show(ui, |ui| {
            ui.add_space(20.0);
            ui.heading("Settings");
            ui.add_space(10.0);
            if let Some(t) = &self.trouble {
                ui.colored_label(WRONG, t);
            }
            ui.label("Where the game is (the folder with project.godot in it):");
            ui.horizontal(|ui| {
                ui.add(egui::TextEdit::singleline(&mut self.settings.project).desired_width(520.0).hint_text("/home/you/projects/bheroes"));
                if ui.button("Open").clicked() {
                    if self.dirty() > 0 {
                        self.say("Save your work first", LOOK);
                    } else {
                        self.open_project(PathBuf::from(self.settings.project.trim()), ui.ctx());
                    }
                }
            });
            ui.add_space(10.0);
            ui.label("Where Godot is (to play a scene and take pictures of the stage):");
            ui.horizontal(|ui| {
                let r = ui.add(egui::TextEdit::singleline(&mut self.settings.godot).desired_width(520.0).hint_text("~/Applications/Godot/Godot.x86_64"));
                if r.lost_focus() {
                    self.keep_settings();
                }
                if PathBuf::from(&self.settings.godot).is_file() {
                    ui.colored_label(GOOD, "✔ found");
                } else {
                    ui.colored_label(LOOK, "not there");
                }
            });
            ui.add_space(10.0);
            ui.horizontal(|ui| {
                ui.label("Size of everything:");
                for (name, z) in [("Small", 0.85), ("Normal", 1.0), ("Large", 1.2), ("Very large", 1.45)] {
                    if ui.selectable_label((self.settings.zoom - z).abs() < 0.01, name).clicked() {
                        self.settings.zoom = z;
                        ui.ctx().set_zoom_factor(z);
                        self.keep_settings();
                    }
                }
            });
            ui.add_space(10.0);
            if ui.button("Add this app to the applications menu").clicked() {
                match add_to_menu() {
                    Ok(()) => self.say("It's in the menu now, as Beacon story editor", GOOD),
                    Err(e) => self.say(e, WRONG),
                }
            }
            ui.add_space(16.0);
            ui.label(RichText::new("Backups").strong());
            ui.label("Each save keeps the version before it, the newest 40 for each file, in:");
            ui.monospace(self.dirs.data.join("backups").display().to_string());
            ui.add_space(16.0);
            ui.label(RichText::new("Keys").strong());
            egui::Grid::new("keys").show(ui, |ui| {
                for (k, what) in [
                    ("Ctrl+S", "save"),
                    ("Ctrl+Z / Ctrl+Shift+Z", "undo / do it again"),
                    ("Space", "play or stop"),
                    (", and .", "one frame back or on"),
                    ("Page Up / Page Down", "the step before or after"),
                    ("Arrow keys", "nudge whoever the step is about (Shift: ten pixels)"),
                    ("Delete", "take the step out"),
                ] {
                    ui.monospace(k);
                    ui.label(what);
                    ui.end_row();
                }
            });
        });
    }

    fn leaving(&mut self, ctx: &egui::Context) {
        if ctx.input(|i| i.viewport().close_requested()) && self.dirty() > 0 && !self.quitting {
            ctx.send_viewport_cmd(egui::ViewportCommand::CancelClose);
            self.quitting = true;
        }
        if !self.quitting {
            return;
        }
        egui::Modal::new(egui::Id::unique("leave")).show(ctx, |ui| {
            ui.heading("Save before you go?");
            let n = self.dirty();
            ui.label(if n == 1 { "One file has changes that aren't saved.".to_string() } else { format!("{n} files have changes that aren't saved.") });
            ui.add_space(8.0);
            ui.horizontal(|ui| {
                if ui.button("💾 Save and close").clicked() {
                    if self.save_all() {
                        ctx.send_viewport_cmd(egui::ViewportCommand::Close);
                    } else {
                        self.quitting = false;
                    }
                }
                if ui.button("Close without saving").clicked() {
                    if let Some(p) = &mut self.project {
                        for d in &mut p.docs {
                            d.text = d.disk.clone();
                        }
                    }
                    ctx.send_viewport_cmd(egui::ViewportCommand::Close);
                }
                if ui.button("Stay").clicked() {
                    self.quitting = false;
                }
            });
        });
    }
}

impl eframe::App for App {
    fn ui(&mut self, ui: &mut Ui, _frame: &mut eframe::Frame) {
        let ctx = ui.ctx().clone();
        self.watch(&ctx);
        self.refresh_open();
        self.keys(&ctx);
        self.refresh_open();
        self.top(ui);
        self.clashes(ui);
        match self.page {
            _ if self.project.is_none() => self.setup(ui),
            Page::Setup => self.setup(ui),
            Page::Story => {
                self.tree(ui);
                self.refresh_open();
                self.editor(ui);
            }
            Page::Bible => self.bible_page(ui),
            Page::Fix => self.fix_page(ui),
        }
        self.leaving(&ctx);
    }
}

fn style(ctx: &egui::Context) {
    ctx.set_theme(egui::Theme::Dark);
    ctx.all_styles_mut(|s| {
        s.spacing.item_spacing = egui::vec2(7.0, 5.0);
        s.interaction.selectable_labels = false;
        s.text_styles.insert(egui::TextStyle::Small, egui::FontId::proportional(11.0));
        s.spacing.button_padding = egui::vec2(8.0, 4.0);
        s.visuals.selection.bg_fill = Color32::from_rgb(120, 66, 26);
        s.visuals.selection.stroke.color = Color32::from_rgb(255, 225, 200);
        s.visuals.panel_fill = Color32::from_rgb(24, 23, 32);
        s.visuals.window_fill = Color32::from_rgb(32, 31, 43);
        s.visuals.extreme_bg_color = Color32::from_rgb(14, 13, 20);
        s.visuals.widgets.noninteractive.fg_stroke.color = Color32::from_rgb(208, 206, 222);
        s.visuals.widgets.inactive.fg_stroke.color = Color32::from_rgb(222, 220, 235);
    });
}

fn add_to_menu() -> Result<(), String> {
    let exe = std::env::current_exe().map_err(|e| e.to_string())?;
    let home = std::env::var("HOME").map_err(|e| e.to_string())?;
    let dir = PathBuf::from(home).join(".local/share/applications");
    std::fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
    let entry = format!("[Desktop Entry]\nType=Application\nName=Beacon story editor\nComment=Dialogue, cutscenes and the story bible\nExec=\"{}\"\nIcon=accessories-text-editor\nCategories=Development;\nTerminal=false\n", exe.display());
    std::fs::write(dir.join("beacon-story-editor.desktop"), entry).map_err(|e| e.to_string())
}
