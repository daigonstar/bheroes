//! Looks for mistakes in the words, with the same rules as the game's own
//! tests/story_test.gd, so a green list here means a green test there.

use crate::line::{self, Body};
use crate::project::{Address, Kind, ListAt, Project};
use crate::sheets::Sheets;
use std::collections::{BTreeMap, HashMap};

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum Level {
    /// The game's tests fail, or the player sees something broken.
    Wrong,
    /// Probably not what was meant.
    Look,
}

#[derive(Clone, Debug)]
pub struct Problem {
    pub level: Level,
    pub item: Address,
    pub list: ListAt,
    pub entry: usize,
    pub text: String,
}

/// Names in bunker scenes that aren't the name of the node under People.
const AT_HOME: &[(&str, &str)] = &[("SakuraAtHome", "SAKURA")];
const AFTER_THE_PIER: &[&str] = &["dock19", "city_centre", "centre_"];

/// People already standing in a stage, such as the bunker: name to (sheet, x, y, faces left).
pub fn in_the_room(p: &Project, doc: usize) -> BTreeMap<String, (String, f32, f32, bool)> {
    let d = &p.docs[doc];
    let mut out = BTreeMap::new();
    for i in 0..d.sections.len() {
        if d.sections[i].tag == "node" && d.sections[i].attr("parent") == Some("People") {
            let node = d.sections[i].attr("name").unwrap_or("");
            let who = AT_HOME.iter().find(|(n, _)| *n == node).map_or(node.to_uppercase(), |(_, w)| w.to_string());
            let (x, y) = d.place(i);
            let lift: f32 = d.raw(i, "lift").and_then(|v| v.parse().ok()).unwrap_or(0.0);
            out.insert(who, (d.string(i, "sheet_id").unwrap_or_default(), x, y - lift * 40.0, d.flag(i, "flip")));
        }
    }
    out
}

pub fn check_all(p: &Project, sheets: &Sheets) -> Vec<Problem> {
    let mut out = vec![];
    for i in 0..p.items.len() {
        check_item(p, sheets, i, &mut out);
    }
    out.sort_by_key(|x| x.level);
    out
}

pub fn check_item(p: &Project, sheets: &Sheets, item: usize, out: &mut Vec<Problem>) {
    let it = &p.items[item];
    let doc = &p.docs[it.doc];
    let room = if it.kind == Kind::Scene { in_the_room(p, it.doc) } else { BTreeMap::new() };
    for at in &it.lists {
        let entries = doc.list(at);
        let mut add = |level: Level, entry: usize, text: String| {
            out.push(Problem { level, item: p.address(item), list: at.clone(), entry, text });
        };
        let mut cast: HashMap<String, String> = HashMap::new();
        for (n, e) in entries.iter().enumerate() {
            for c in &e.conditions {
                if !p.marks.contains_key(&c[1..]) {
                    add(Level::Wrong, n, format!("Waits for \"{}\", which nothing in the game ever does", &c[1..]));
                }
            }
            match &e.body {
                Body::Talk(versions) => {
                    for v in versions {
                        if v.who != v.who.to_uppercase() && it.kind != Kind::People {
                            add(Level::Look, n, format!("The name \"{}\" isn't in capitals", v.who));
                        }
                        // The bunker's own talk box is bigger, and has its own test.
                        if v.who == v.who.to_uppercase() && !p.ruler.fits(&v.words) {
                            add(Level::Wrong, n, format!("{}'s line is too long for the box", v.who));
                        }
                        if v.words.trim().is_empty() {
                            add(Level::Look, n, format!("{} says nothing", v.who));
                        }
                    }
                }
                Body::Direction(d) => direction(p, sheets, &room, &mut cast, d, &mut |l, t| add(l, n, t)),
                Body::Other(s) if it.kind == Kind::Scene || it.kind == Kind::Banter => {
                    add(Level::Look, n, format!("Nobody says this. Write it as NAME: words. ({s})"));
                }
                Body::Other(_) => {}
            }
        }
        let file = doc.path.rsplit('/').next().unwrap_or("");
        let ignis = entries.iter().position(|e| matches!(&e.body, Body::Direction(d) if d.verb == "cast" && d.arg(0) == "IGNIS"));
        if let Some(n) = ignis {
            let waits = doc.strings(it.section, "needs_marks").iter().any(|m| m == "dock19_manifest");
            if !waits && !AFTER_THE_PIER.iter().any(|w| file.starts_with(w)) {
                add(Level::Wrong, n, "Ignis can't be seen before the pier. Add dock19_manifest to Only After".into());
            }
        }
    }
}

fn direction(
    p: &Project,
    sheets: &Sheets,
    room: &BTreeMap<String, (String, f32, f32, bool)>,
    cast: &mut HashMap<String, String>,
    d: &line::Direction,
    add: &mut dyn FnMut(Level, String),
) {
    let Some(verb) = line::verb(&d.verb) else {
        return add(Level::Wrong, format!("There is no direction called @{}", d.verb));
    };
    if d.args.len() + 1 < verb.needs {
        return add(Level::Wrong, format!("@{} needs more, such as: @{} {}", d.verb, d.verb, verb.example.join(" ")));
    }
    let who = d.arg(0).to_string();
    if d.verb == "cast" {
        if p.sheets.contains_key(d.arg(1)) {
            let anim = d.arg(4);
            if !anim.is_empty() && anim != "left" && !sheets.has_anim(d.arg(1), anim) {
                add(Level::Look, format!("{} has no \"{anim}\" and will just stand there", d.arg(1)));
            }
        } else {
            add(Level::Wrong, format!("There are no pictures called \"{}\"", d.arg(1)));
        }
        cast.insert(who.clone(), d.arg(1).into());
    } else if verb.person {
        let sheet = cast.get(&who).cloned().or_else(|| room.get(&who).map(|r| r.0.clone()));
        match sheet {
            None => add(Level::Wrong, format!("{who} isn't on stage yet. Put them on stage first")),
            Some(sheet) if d.verb == "act" && p.sheets.contains_key(&sheet) && !sheets.has_anim(&sheet, d.arg(1)) => {
                add(Level::Look, format!("{who} has no \"{}\" and will just stand there", d.arg(1)));
            }
            _ => {}
        }
    }
    match d.verb.as_str() {
        "sound" if !p.sounds.contains(&who) => add(Level::Wrong, format!("There is no sound called \"{who}\"")),
        "film" if !p.films.contains(&who) => add(Level::Wrong, format!("There is no film called \"{who}\"")),
        "music" if !p.tracks.contains(&who) => add(Level::Look, format!("There is no song called \"{who}\"")),
        _ => {}
    }
}

/// Is this place inside something solid? The body is the same as in tests/staging_test.gd.
pub fn stands_in(solids: &[crate::project::Solid], x: f32, y: f32) -> Option<&str> {
    let (l, r, t, b) = (x - 8.0, x + 8.0, y - 48.0, y - 8.0);
    solids.iter().find(|s| !s.one_way && s.x < r && s.x + s.w > l && s.y < b && s.y + s.h > t).map(|s| s.name.as_str())
}
