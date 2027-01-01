//! The game's folder: which files hold words, what is in them, and saving them.

use crate::fits::Ruler;
use crate::godot_text::{self as gt, Section};
use crate::line::{Body, Entry};
use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::fs;
use std::ops::Range;
use std::path::{Path, PathBuf};

pub struct Doc {
    /// From the project folder, with forward slashes.
    pub path: String,
    /// What was on the disk when it was read or saved last.
    pub disk: String,
    pub text: String,
    pub sections: Vec<Section>,
    /// Somebody else (Godot, git) changed the file while there were unsaved edits.
    pub clash: Option<String>,
    modified: Option<std::time::SystemTime>,
    /// ext_resource id to path.
    ext: HashMap<String, String>,
    /// Goes up with every change, so that anything worked out from it can be kept.
    pub version: u64,
}

impl Doc {
    pub fn new(path: String, text: String) -> Self {
        let mut d = Doc { path, disk: text.clone(), text: String::new(), sections: vec![], clash: None, modified: None, ext: HashMap::new(), version: 0 };
        d.set_text(text);
        d
    }
    pub fn set_text(&mut self, text: String) {
        self.text = text;
        self.sections = gt::parse(&self.text);
        self.ext = self
            .sections
            .iter()
            .filter(|s| s.tag == "ext_resource")
            .filter_map(|s| Some((s.attr("id")?.to_string(), s.attr("path")?.trim_start_matches("res://").to_string())))
            .collect();
        self.version += 1;
    }
    pub fn dirty(&self) -> bool {
        self.text != self.disk
    }
    pub fn raw(&self, section: usize, prop: &str) -> Option<&str> {
        self.sections.get(section)?.prop(prop).map(|p| &self.text[p.span.clone()])
    }
    pub fn string(&self, section: usize, prop: &str) -> Option<String> {
        self.raw(section, prop).map(gt::unquote)
    }
    pub fn flag(&self, section: usize, prop: &str) -> bool {
        self.raw(section, prop) == Some("true")
    }
    pub fn strings(&self, section: usize, prop: &str) -> Vec<String> {
        self.raw(section, prop).map(gt::strings_in).unwrap_or_default()
    }
    pub fn list(&self, at: &ListAt) -> Vec<Entry> {
        self.list_span(at).map(|(_, v)| v.iter().map(|l| Entry::parse(l)).collect()).unwrap_or_default()
    }
    fn list_span(&self, at: &ListAt) -> Option<(Range<usize>, Vec<String>)> {
        let p = self.sections.get(at.section)?.prop(&at.prop)?;
        gt::lists_in(&self.text, &p.span).into_iter().nth(at.nth)
    }
    /// The text with one list changed.
    pub fn with_list(&self, at: &ListAt, entries: &[Entry]) -> String {
        let words: Vec<String> = entries.iter().map(Entry::text).collect();
        match self.list_span(at) {
            Some((_, old)) if old == words => self.text.clone(),
            Some((span, _)) => gt::splice(&self.text, vec![(span, gt::quote_list(&words))]),
            None => gt::set_prop(&self.text, &self.sections[at.section], &at.prop, Some(&gt::quote_list(&words))),
        }
    }
    fn res(&self, raw: &str) -> Option<&str> {
        let id = raw.strip_prefix("ExtResource(\"")?.strip_suffix("\")")?;
        self.ext.get(id).map(|s| s.as_str())
    }
    pub fn script(&self, section: usize) -> &str {
        self.raw(section, "script").and_then(|r| self.res(r)).unwrap_or("")
    }
    pub fn instance(&self, section: usize) -> Option<&str> {
        self.res(self.sections[section].attr("instance")?)
    }
    /// "Stage/Story/RelayTalk"; the root is ".".
    pub fn node_path(&self, section: usize) -> String {
        let s = &self.sections[section];
        match (s.attr("parent"), s.attr("name")) {
            (None, _) => ".".into(),
            (Some("."), Some(n)) => n.into(),
            (Some(p), Some(n)) => format!("{p}/{n}"),
            _ => String::new(),
        }
    }
    pub fn find_node(&self, path: &str) -> Option<usize> {
        (0..self.sections.len()).find(|&i| self.sections[i].tag == "node" && self.node_path(i) == path)
    }
    /// Where a node is in its own scene, with everything it sits in added up.
    pub fn place(&self, section: usize) -> (f32, f32) {
        let own = self.raw(section, "position").and_then(gt::vector2).unwrap_or_default();
        let parent = match self.sections[section].attr("parent") {
            None | Some(".") => None,
            Some(p) => self.find_node(p),
        };
        let from = parent.map(|p| self.place(p)).unwrap_or_default();
        (own.0 + from.0, own.1 + from.1)
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub struct ListAt {
    pub section: usize,
    pub prop: String,
    /// Which list, for a property that holds several.
    pub nth: usize,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Kind {
    Scene,
    Banter,
    Shot,
    People,
    Quest,
    Note,
    Other,
}

impl Kind {
    pub fn icon(self) -> &'static str {
        match self {
            Kind::Scene => "🎬",
            Kind::Banter => "💬",
            Kind::Shot => "🎞",
            Kind::People => "👤",
            Kind::Quest => "❗",
            Kind::Note => "📄",
            Kind::Other => "🏷",
        }
    }
    pub fn name(self) -> &'static str {
        match self {
            Kind::Scene => "Cutscene",
            Kind::Banter => "Banter while playing",
            Kind::Shot => "Shot of a film",
            Kind::People => "Somebody you talk to",
            Kind::Quest => "Quest",
            Kind::Note => "Note to find",
            Kind::Other => "Words on screen",
        }
    }
}

/// One thing in the list on the left: a node or a resource with words in it.
#[derive(Clone, Debug)]
pub struct Item {
    pub doc: usize,
    pub section: usize,
    pub kind: Kind,
    /// The ward or the drawer it's in.
    pub group: usize,
    pub title: String,
    pub lists: Vec<ListAt>,
    pub texts: Vec<String>,
}

/// Something with a fixed address, so that it's found again after an edit.
#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub struct Address {
    pub path: String,
    pub section: usize,
}

pub const GROUPS: &[&str] = &[
    "Cinder Ward", "Ward-7", "Flooded metro", "Dock 19", "City centre", "Ward-3", "The bunker", "Fights and films", "Quests", "Notes to find", "Items and gear",
    "Everything else",
];

fn group_of(path: &str) -> usize {
    let file = path.rsplit('/').next().unwrap_or("");
    let dir = |d: &str| path.starts_with(d);
    if dir("data/quests") {
        8
    } else if dir("data/lore") {
        9
    } else if dir("data/items") || dir("data/materials") || dir("data/consumables") || dir("data/collectables") {
        10
    } else if dir("data/hub") || dir("scenes/hub") {
        6
    } else if dir("scenes/story") || dir("scenes/bosses") {
        7
    } else {
        let wards: &[(&str, usize)] =
            &[("cinder", 0), ("ward7", 1), ("flooded_metro", 2), ("metro", 2), ("dock19", 3), ("city_centre", 4), ("centre", 4), ("ward3", 5)];
        wards.iter().find(|(p, _)| file.starts_with(p)).map_or(11, |(_, g)| *g)
    }
}

/// Single strings that players read.
const WORDS: &[&str] = &[
    "title", "subtitle", "body", "text", "summary", "ending", "label", "line", "awake_line", "giver", "place", "prompt", "description", "display_name", "location",
    "category", "sign", "hint", "briefing", "status", "locked_label", "boss_title", "boss_subtitle", "boss_label", "boss_result", "clear_title", "source", "field_note",
    "reward_note", "weak_words", "set_name",
];
/// Lists of strings that aren't words.
const NOT_WORDS: &[&str] = &["people", "more_textures", "routine", "look", "crouch_frames"];

/// Where a file with a scene sits in a stage you can play.
#[derive(Clone, Debug)]
pub struct Placement {
    pub level: String,
    /// Its node in that stage, or "" if the file is the stage.
    pub node: String,
    pub at: (f32, f32),
}

#[derive(Clone, Debug)]
pub struct Solid {
    pub x: f32,
    pub y: f32,
    pub w: f32,
    pub h: f32,
    pub one_way: bool,
    pub name: String,
}

pub struct Project {
    pub root: PathBuf,
    pub docs: Vec<Doc>,
    pub items: Vec<Item>,
    pub ruler: Ruler,
    pub speakers: BTreeMap<String, Speaker>,
    pub sounds: BTreeSet<String>,
    pub tracks: BTreeSet<String>,
    /// Character sheets: folder name to its place, such as "assets/heroes/renji".
    pub sheets: BTreeMap<String, String>,
    pub films: BTreeSet<String>,
    /// Everything a line can wait for: its name, and what it is.
    pub marks: BTreeMap<String, String>,
    /// Marks that only a script leaves.
    code_marks: BTreeSet<String>,
    /// How somebody talks, from docs/story/voices.md.
    pub voices: HashMap<String, String>,
    pub backups: PathBuf,
}

#[derive(Clone, Debug, Default)]
pub struct Speaker {
    pub color: [u8; 3],
    /// "assets/heroes/renji", if there is one.
    pub sheet: Option<String>,
}

pub fn is_project(root: &Path) -> bool {
    root.join("project.godot").is_file() && root.join("scripts/ui/story_caption.gd").is_file()
}

fn walk(root: &Path, dir: &str, ends: &[&str], out: &mut Vec<String>) {
    let Ok(entries) = fs::read_dir(root.join(dir)) else { return };
    let mut entries: Vec<_> = entries.flatten().collect();
    entries.sort_by_key(|e| e.file_name());
    for e in entries {
        let name = e.file_name().to_string_lossy().to_string();
        let path = format!("{dir}/{name}");
        if e.path().is_dir() {
            walk(root, &path, ends, out);
        } else if ends.iter().any(|x| name.ends_with(x)) {
            out.push(path);
        }
    }
}

impl Project {
    pub fn open(root: &Path, backups: PathBuf) -> Result<Project, String> {
        if !is_project(root) {
            return Err(format!("{} isn't the Beacon Heroes folder (there's no project.godot with a story in it).", root.display()));
        }
        let mut files = vec![];
        walk(root, "scenes", &[".tscn"], &mut files);
        walk(root, "data", &[".tres"], &mut files);
        let mut docs = vec![];
        for path in files {
            let full = root.join(&path);
            match fs::read_to_string(&full) {
                Ok(text) => {
                    let mut d = Doc::new(path, text);
                    d.modified = fs::metadata(&full).and_then(|m| m.modified()).ok();
                    docs.push(d);
                }
                Err(e) => return Err(format!("Can't read {}: {e}", full.display())),
            }
        }
        let mut p = Project {
            root: root.to_path_buf(),
            docs,
            items: vec![],
            ruler: Ruler::new(fs::read(root.join("assets/fonts/BarlowCondensed-Medium.ttf")).ok()),
            speakers: BTreeMap::new(),
            sounds: BTreeSet::new(),
            tracks: BTreeSet::new(),
            sheets: BTreeMap::new(),
            films: BTreeSet::new(),
            marks: BTreeMap::new(),
            code_marks: BTreeSet::new(),
            voices: HashMap::new(),
            backups,
        };
        p.read_game();
        p.index();
        Ok(p)
    }

    /// What the game's scripts and folders say there is.
    fn read_game(&mut self) {
        let read = |p: &str| fs::read_to_string(self.root.join(p)).unwrap_or_default();
        let caption = read("scripts/ui/story_caption.gd");
        let part = |from: &str| {
            let start = caption.find(from).unwrap_or(caption.len());
            let end = caption[start..].find("\n}").map_or(caption.len(), |e| start + e);
            caption[start..end].to_string()
        };
        for piece in part("const COLORS").split("\"").collect::<Vec<_>>()[1..].chunks(2) {
            let [name, rest] = piece else { continue };
            let Some((_, c)) = rest.split_once("Color(") else { continue };
            let n: Vec<f32> = c.split(')').next().unwrap_or("").split(',').filter_map(|v| v.trim().parse().ok()).collect();
            if n.len() >= 3 {
                let color = [n[0], n[1], n[2]].map(|v| (v.min(1.0) * 255.0) as u8);
                self.speakers.insert(name.to_string(), Speaker { color, sheet: None });
            }
        }
        for piece in part("const SHEETS").split("\"").collect::<Vec<_>>()[1..].chunks(4) {
            let [name, _, sheet, ..] = piece else { continue };
            let s = self.speakers.entry(name.to_string()).or_insert(Speaker { color: [217, 217, 242], sheet: None });
            s.sheet = Some(format!("assets/{sheet}"));
        }
        for line in read("scripts/core/sfx.gd").lines() {
            if let Some(name) = line.trim().strip_prefix("&\"").and_then(|l| l.split_once("\": {")) {
                self.sounds.insert(name.0.to_string());
            }
        }
        let mut songs = vec![];
        walk(&self.root, "assets/music", &[".ogg", ".mp3", ".wav"], &mut songs);
        self.tracks = songs.iter().filter_map(|s| Path::new(s).file_stem()?.to_str().map(String::from)).collect();
        for dir in ["assets/enemies", "assets/npcs", "assets/heroes"] {
            for e in fs::read_dir(self.root.join(dir)).into_iter().flatten().flatten() {
                if e.path().join("anims.json").is_file() {
                    let name = e.file_name().to_string_lossy().to_string();
                    self.sheets.insert(name.clone(), format!("{dir}/{name}"));
                }
            }
        }
        // Marks that scripts leave: Party.mark(&"name").
        let mut scripts = vec![];
        walk(&self.root, "scripts", &[".gd"], &mut scripts);
        for path in scripts {
            let text = read(&path);
            for call in ["mark(&\"", "mark_id = &\"", "mark := &\"", "MARK := &\""] {
                for (i, _) in text.match_indices(call) {
                    if let Some(name) = text[i + call.len()..].split('"').next() {
                        self.code_marks.insert(name.to_string());
                    }
                }
            }
        }
        self.read_voices(&read("docs/story/voices.md"));
    }

    fn read_voices(&mut self, guide: &str) {
        let mut name: Option<String> = None;
        let mut add = |who: &str, text: &str| {
            let who = who.split(['(', ',']).next().unwrap_or("").trim().to_uppercase();
            if !who.is_empty() {
                let v: &mut String = self.voices.entry(who).or_default();
                if !v.is_empty() {
                    // The guide's own line breaks mean nothing, only its points do.
                    v.push(if text.starts_with("- ") { '\n' } else { ' ' });
                }
                *v += text.trim();
            }
        };
        for line in guide.lines() {
            if let Some(h) = line.strip_prefix('#') {
                let h = h.trim_start_matches('#').trim();
                name = line.starts_with("### ").then(|| h.split(':').next().unwrap_or(h).to_string());
            } else if let Some(rest) = line.strip_prefix("- **").filter(|_| name.is_none()) {
                if let Some((who, text)) = rest.split_once("**") {
                    add(who, text.trim_start_matches(':'));
                }
            } else if let (Some(row), None) = (line.strip_prefix("| "), &name) {
                if let Some((who, text)) = row.trim_end_matches('|').split_once(" | ") {
                    add(who, text);
                }
            } else if let Some(who) = &name {
                if !line.trim().is_empty() {
                    add(who, line);
                }
            }
        }
    }

    pub fn voice_of(&self, who: &str) -> Option<&str> {
        let who = who.trim_start_matches("LITTLE ");
        let bare = who.trim_start_matches("MR. ").trim_start_matches("MRS. ").trim_start_matches("MISS ");
        self.voices
            .get(who)
            .or_else(|| self.voices.get(bare))
            .or_else(|| self.voices.iter().find(|(k, _)| k.split(' ').any(|w| w == bare)).map(|(_, v)| v))
            .map(|s| s.as_str())
    }

    /// Finds everything with words in it. Quick enough to do after each change of shape.
    pub fn index(&mut self) {
        self.items.clear();
        self.films.clear();
        self.marks.clear();
        for m in &self.code_marks {
            self.marks.insert(m.clone(), "left by a script".into());
        }
        for (d, doc) in self.docs.iter().enumerate() {
            let group = group_of(&doc.path);
            for (i, s) in doc.sections.iter().enumerate() {
                if !matches!(s.tag.as_str(), "node" | "resource" | "sub_resource") {
                    continue;
                }
                let script = doc.script(i).rsplit('/').next().unwrap_or("").to_string();
                let from = doc.instance(i).unwrap_or("").to_string();
                let is_scene = matches!(script.as_str(), "story_scene.gd" | "hub_scene.gd") || from.starts_with("scenes/story/");
                let is_beat = script == "story_beat.gd";
                if script == "story_film.gd" {
                    if let Some(name) = doc.path.strip_prefix("scenes/story/").and_then(|p| p.strip_suffix(".tscn")) {
                        self.films.insert(name.into());
                    }
                }
                let mut lists = vec![];
                let mut texts = vec![];
                for p in &s.props {
                    if NOT_WORDS.contains(&p.name.as_str()) {
                        continue;
                    }
                    let raw = &doc.text[p.span.clone()];
                    if raw.starts_with('"') {
                        if WORDS.contains(&p.name.as_str()) && raw.len() > 2 {
                            texts.push(p.name.clone());
                        }
                    } else if raw.contains("PackedStringArray(") {
                        for (nth, (_, words)) in gt::lists_in(&doc.text, &p.span).into_iter().enumerate() {
                            if words.is_empty() || words.iter().any(|w| w.contains(' ') && !w.starts_with("res://")) {
                                lists.push(ListAt { section: i, prop: p.name.clone(), nth });
                            }
                        }
                    }
                }
                for l in &lists {
                    for e in doc.list(l) {
                        if let Body::Direction(dir) = &e.body {
                            if dir.verb == "mark" {
                                self.marks.insert(dir.arg(0).into(), format!("left by a cutscene in {}", doc.path));
                            }
                        }
                    }
                }
                for prop in ["mark_id", "talk_mark"] {
                    if let Some(m) = doc.string(i, prop).filter(|m| !m.is_empty()) {
                        self.marks.insert(m, format!("{} has been seen", s.attr("name").unwrap_or("it")));
                    }
                }
                if s.tag == "resource" {
                    if let Some(id) = doc.string(i, "id").filter(|x| !x.is_empty()) {
                        let what = match doc.path.split('/').nth(1).unwrap_or("") {
                            "quests" => "quest finished",
                            "missions" => "mission finished",
                            "collectables" => "found",
                            _ => "",
                        };
                        if !what.is_empty() {
                            self.marks.insert(id, format!("{what}: {}", doc.string(i, "title").or(doc.string(i, "display_name")).unwrap_or_default()));
                        }
                    }
                }
                if lists.is_empty() && is_beat || is_scene && lists.is_empty() && from.is_empty() {
                    lists.push(ListAt { section: i, prop: "lines".into(), nth: 0 });
                }
                if lists.is_empty() && texts.is_empty() {
                    continue;
                }
                let kind = match () {
                    _ if is_scene => Kind::Scene,
                    _ if is_beat => Kind::Banter,
                    _ if script == "film_shot.gd" => Kind::Shot,
                    _ if doc.path.starts_with("data/quests") => Kind::Quest,
                    _ if doc.path.starts_with("data/lore") => Kind::Note,
                    _ if !lists.is_empty() => Kind::People,
                    _ => Kind::Other,
                };
                let file = Path::new(&doc.path).file_stem().and_then(|f| f.to_str()).unwrap_or("").to_string();
                let title = match s.tag.as_str() {
                    "node" => s.attr("name").unwrap_or("?").to_string(),
                    "resource" => doc.string(i, "title").or(doc.string(i, "display_name")).filter(|t| !t.is_empty()).unwrap_or(file),
                    _ => format!("{file}: {}", s.attr("id").unwrap_or("?")),
                };
                self.items.push(Item { doc: d, section: i, kind, group, title, lists, texts });
            }
        }
        self.items.sort_by(|a, b| (a.group, a.doc, a.section).cmp(&(b.group, b.doc, b.section)));
    }

    pub fn address(&self, item: usize) -> Address {
        let it = &self.items[item];
        Address { path: self.docs[it.doc].path.clone(), section: it.section }
    }
    pub fn find(&self, a: &Address) -> Option<usize> {
        self.items.iter().position(|i| i.section == a.section && self.docs[i.doc].path == a.path)
    }
    pub fn doc_at(&self, path: &str) -> Option<usize> {
        self.docs.iter().position(|d| d.path == path)
    }

    /// The stages a scene file is part of.
    pub fn placements(&self, path: &str) -> Vec<Placement> {
        if path.starts_with("scenes/levels/") || path.starts_with("scenes/hub/") {
            return vec![Placement { level: path.into(), node: String::new(), at: (0.0, 0.0) }];
        }
        let mut out = vec![];
        for d in self.docs.iter().filter(|d| d.path.starts_with("scenes/levels/")) {
            for i in 0..d.sections.len() {
                if d.instance(i) == Some(path) {
                    out.push(Placement { level: d.path.clone(), node: d.node_path(i), at: d.place(i) });
                }
            }
        }
        out
    }

    /// Scenes that a boss fight plays itself, and where: the stage, and the left
    /// end of its arena (StageBoss.arena_left and floor_y).
    pub fn fight_place(&self, path: &str) -> Option<(String, f32, f32)> {
        let level = match path {
            "scenes/story/sakura_joins.tscn" => "cinder_ward",
            "scenes/story/volt_joins.tscn" => "ward7",
            _ => return None,
        };
        let text = fs::read_to_string(self.root.join(format!("levels/{level}/layout.json"))).ok()?;
        let arena = serde_json::from_str::<serde_json::Value>(&text).ok()?.get("boss_arena")?.clone();
        Some((format!("scenes/levels/{level}.tscn"), arena.get("left")?.as_f64()? as f32, arena.get("floor")?.as_f64()? as f32))
    }

    /// Everything an item says, for searching.
    pub fn words_of(&self, it: &Item) -> Vec<String> {
        let d = &self.docs[it.doc];
        let mut out: Vec<String> = it.texts.iter().filter_map(|t| d.string(it.section, t)).collect();
        for l in &it.lists {
            out.extend(d.list(l).iter().map(Entry::text));
        }
        out
    }

    pub fn solids(&self, doc: usize) -> Vec<Solid> {
        let d = &self.docs[doc];
        (0..d.sections.len())
            .filter(|&i| d.script(i).ends_with("solid_block.gd"))
            .map(|i| {
                let (x, y) = d.place(i);
                let (w, h) = d.raw(i, "size").and_then(gt::vector2).unwrap_or((64.0, 16.0));
                Solid { x, y, w, h, one_way: d.flag(i, "one_way"), name: d.sections[i].attr("name").unwrap_or("").into() }
            })
            .collect()
    }

    // -------------------------------------------------------------- the disk

    /// Looks whether files have changed under us. Gives the ones that were read again.
    pub fn look_at_disk(&mut self) -> Vec<String> {
        let mut changed = vec![];
        for d in &mut self.docs {
            let full = self.root.join(&d.path);
            let modified = fs::metadata(&full).and_then(|m| m.modified()).ok();
            if modified == d.modified {
                continue;
            }
            d.modified = modified;
            let Ok(now) = fs::read_to_string(&full) else { continue };
            if now == d.disk {
                continue;
            }
            if now == d.text {
                d.disk = now;
            } else if d.dirty() {
                d.clash = Some(now);
            } else {
                d.disk = now.clone();
                d.set_text(now);
                changed.push(d.path.clone());
            }
        }
        if !changed.is_empty() {
            self.index();
        }
        changed
    }

    /// Saves one file: checks that nobody else changed it, keeps the old one, and
    /// swaps the new one in whole, so a crash can't leave half a file.
    pub fn save(&mut self, doc: usize) -> Result<(), String> {
        let d = &mut self.docs[doc];
        if !d.dirty() {
            return Ok(());
        }
        let full = self.root.join(&d.path);
        let now = fs::read_to_string(&full).map_err(|e| format!("Can't read {}: {e}", d.path))?;
        if now != d.disk {
            d.clash = Some(now);
            return Err(format!("{} was changed by another program. Choose which version to keep.", d.path));
        }
        keep_backup(&self.backups, &d.path, &now)?;
        write_whole(&full, &d.text)?;
        d.modified = fs::metadata(&full).and_then(|m| m.modified()).ok();
        d.disk = d.text.clone();
        d.clash = None;
        Ok(())
    }

    /// After a clash: throw away the edits here, or the change on the disk.
    pub fn settle(&mut self, doc: usize, keep_mine: bool) {
        let d = &mut self.docs[doc];
        if let Some(theirs) = d.clash.take() {
            d.disk = theirs.clone();
            if !keep_mine {
                d.set_text(theirs);
            }
        }
        self.index();
    }
}

/// Copies the old version away, and keeps the newest 40 of each file.
pub fn keep_backup(dir: &Path, path: &str, text: &str) -> Result<(), String> {
    let folder = dir.join(path.replace('/', "__"));
    fs::create_dir_all(&folder).map_err(|e| format!("Can't make a backup in {}: {e}", folder.display()))?;
    let stamp = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(0, |d| d.as_millis());
    let ends = Path::new(path).extension().and_then(|e| e.to_str()).unwrap_or("txt");
    fs::write(folder.join(format!("{stamp}.{ends}")), text).map_err(|e| format!("Can't make a backup of {path}: {e}"))?;
    let mut old: Vec<_> = fs::read_dir(&folder).into_iter().flatten().flatten().map(|e| e.path()).collect();
    old.sort();
    for extra in old.iter().take(old.len().saturating_sub(40)) {
        let _ = fs::remove_file(extra);
    }
    Ok(())
}

pub fn write_whole(full: &Path, text: &str) -> Result<(), String> {
    let name = full.file_name().and_then(|n| n.to_str()).unwrap_or("file");
    // If it's a link, change what it points at, not the link.
    let full = fs::canonicalize(full).unwrap_or(full.to_path_buf());
    let temp = full.with_file_name(format!(".{name}.saving"));
    let fail = |e: std::io::Error| format!("Can't save {}: {e}", full.display());
    fs::write(&temp, text).map_err(fail)?;
    if let Ok(meta) = fs::metadata(&full) {
        let _ = fs::set_permissions(&temp, meta.permissions());
    }
    fs::rename(&temp, &full).map_err(fail)
}
