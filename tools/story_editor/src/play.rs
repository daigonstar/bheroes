//! Works out what a cutscene looks like at any moment, without the game.
//!
//! `plan` reads the list once and writes down who moves where and when.
//! `Plan::at` then gives the picture for a time, so the playhead can go
//! anywhere, forwards or back. Speeds and curves are those of
//! scripts/world/side/story_scene.gd.

use crate::line::{Body, Entry, Join, Version};
use crate::sheets::Sheets;
use std::collections::{BTreeMap, BTreeSet};

pub type Spot = (f32, f32);

/// What the preview pretends has happened.
#[derive(Clone, Debug, PartialEq)]
pub struct Pretend {
    pub marks: BTreeSet<String>,
    /// Sakura, Kuro and Volt: who is in the crew.
    pub joined: BTreeSet<String>,
    /// Who came along with Renji.
    pub along: String,
}

impl Default for Pretend {
    fn default() -> Self {
        Pretend { marks: BTreeSet::new(), joined: ["SAKURA", "KURO", "VOLT"].map(String::from).into(), along: "SAKURA".into() }
    }
}

impl Pretend {
    pub fn said(&self, e: &Entry) -> bool {
        e.conditions.iter().all(|c| self.marks.contains(&c[1..]) == c.starts_with('?'))
    }
    /// The version of a line this crew hears.
    pub fn heard<'a>(&self, versions: &'a [Version]) -> Option<&'a Version> {
        let mut groups: Vec<Vec<&Version>> = vec![];
        for v in versions {
            if v.join == Join::Otherwise && !groups.is_empty() {
                groups.last_mut().unwrap().push(v);
            } else {
                groups.push(vec![v]);
            }
        }
        let here = |w: &str| w == "RENJI" || w == self.along;
        let group = groups.iter().find(|g| here(&g[0].who)).or(groups.first())?;
        let first = group[0];
        let away = ["SAKURA", "KURO", "VOLT"].contains(&first.who.as_str()) && !self.joined.contains(&first.who);
        if away { group.get(1).copied() } else { Some(first) }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
enum Way {
    Straight,
    /// Speeds up (falling).
    In,
    /// Slows down.
    Out,
    /// Both.
    InOut,
    Arc,
}

#[derive(Clone, Debug)]
struct Move {
    from: f32,
    to: f32,
    start: Spot,
    end: Spot,
    way: Way,
}

impl Move {
    fn at(&self, t: f32) -> Spot {
        if self.to <= self.from || t >= self.to {
            return self.end;
        }
        let u = ((t - self.from) / (self.to - self.from)).clamp(0.0, 1.0);
        let e = match self.way {
            Way::Straight | Way::Arc => u,
            Way::In => u * u,
            Way::Out => u * (2.0 - u),
            Way::InOut => {
                if u < 0.5 { 2.0 * u * u } else { 1.0 - 2.0 * (1.0 - u) * (1.0 - u) }
            }
        };
        let mut y = self.start.1 + (self.end.1 - self.start.1) * e;
        if self.way == Way::Arc {
            let height = (self.start.1 - self.end.1 + 40.0).max(60.0);
            y -= 4.0 * height * u * (1.0 - u);
        }
        (self.start.0 + (self.end.0 - self.start.0) * e, y)
    }
}

#[derive(Clone, Debug)]
struct Track {
    who: String,
    sheet: String,
    born: f32,
    gone: f32,
    home: Spot,
    moves: Vec<Move>,
    anims: Vec<(f32, String)>,
    left: Vec<(f32, bool)>,
}

impl Track {
    fn place(&self, t: f32) -> Spot {
        self.moves.iter().rev().find(|m| m.from <= t).map_or(self.home, |m| m.at(t))
    }
}

/// When an entry starts and ends. The same number as in the list.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Step {
    pub start: f32,
    pub end: f32,
    /// When the next one starts.
    pub next: f32,
    /// Left out, because of what it waits for.
    pub skipped: bool,
}

#[derive(Clone, Debug)]
pub struct Said {
    pub from: f32,
    pub to: f32,
    pub who: String,
    pub comm: bool,
    pub words: String,
}

#[derive(Clone, Debug, Default)]
pub struct Plan {
    pub steps: Vec<Step>,
    pub length: f32,
    tracks: Vec<Track>,
    camera: Vec<(f32, Look)>,
    fades: Vec<Move>,
    hero: Vec<(f32, Hero)>,
    pub said: Vec<Said>,
    shakes: Vec<(f32, f32, f32)>,
    films: Vec<(f32, f32, String)>,
}

#[derive(Clone, Debug)]
enum Look {
    Hero,
    Go(Move),
    Follow(String, Spot),
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Hero {
    pub x: f32,
    pub left: bool,
    pub seen: bool,
}

pub struct Actor {
    pub who: String,
    pub sheet: String,
    pub at: Spot,
    pub anim: String,
    /// Seconds since that move began.
    pub age: f32,
    pub left: bool,
}

/// The picture at one moment. Places are pixels from the scene's node.
pub struct Moment {
    pub actors: Vec<Actor>,
    pub hero: Hero,
    /// What the camera looks at. The middle of the picture is 40 pixels above it.
    pub camera: Spot,
    /// 0 is clear, 1 is black.
    pub black: f32,
    pub said: Option<Said>,
    pub shake: f32,
    pub film: Option<String>,
}

pub fn reading_time(words: &str) -> f32 {
    2.0 + words.chars().count() as f32 * 0.05
}

/// People there before the first entry: name to (sheet, place from the node, faces left).
pub type Room = BTreeMap<String, (String, Spot, bool)>;

pub fn plan(entries: &[Entry], pretend: &Pretend, room: &Room, opening: bool, sheets: &Sheets) -> Plan {
    let mut p = Plan { hero: vec![(0.0, Hero { x: 0.0, left: false, seen: true })], camera: vec![(0.0, Look::Hero)], ..Default::default() };
    // Everybody the scene needs who's in the room already.
    let named: BTreeSet<&str> = entries
        .iter()
        .flat_map(|e| match &e.body {
            Body::Direction(d) => vec![d.arg(0)],
            Body::Talk(v) => v.iter().filter(|v| !v.comm).map(|v| v.who.as_str()).collect(),
            _ => vec![],
        })
        .collect();
    for (who, (sheet, at, left)) in room {
        if named.contains(who.as_str()) {
            p.tracks.push(Track { who: who.clone(), sheet: sheet.clone(), born: 0.0, gone: f32::MAX, home: *at, moves: vec![], anims: vec![(0.0, "idle".into())], left: vec![(0.0, *left)] });
        }
    }
    let black = |v: f32| Move { from: 0.0, to: 0.0, start: (v, 0.0), end: (v, 0.0), way: Way::Straight };
    p.fades.push(black(if opening { 1.0 } else { 0.0 }));
    let mut t = 0.0f32;
    for e in entries {
        if !pretend.said(e) {
            p.steps.push(Step { start: t, end: t, next: t, skipped: true });
            continue;
        }
        let mut lasts = 0.0;
        let mut meanwhile = false;
        match &e.body {
            Body::Talk(versions) => match pretend.heard(versions) {
                Some(v) => {
                    lasts = reading_time(&v.words);
                    p.said.push(Said { from: t, to: t + lasts, who: v.who.clone(), comm: v.comm, words: v.words.clone() });
                }
                None => {
                    p.steps.push(Step { start: t, end: t, next: t, skipped: true });
                    continue;
                }
            },
            Body::Direction(d) => {
                meanwhile = d.meanwhile;
                lasts = p.direct(d, t, sheets);
            }
            Body::Other(_) => {}
        }
        let next = if meanwhile { t } else { t + lasts };
        p.steps.push(Step { start: t, end: t + lasts, next, skipped: false });
        t = next;
    }
    p.length = p.steps.iter().map(|s| s.end).fold(t, f32::max).max(0.1);
    p
}

impl Plan {
    fn track(&mut self, who: &str) -> Option<&mut Track> {
        self.tracks.iter_mut().rev().find(|t| t.who == who && t.gone == f32::MAX)
    }

    /// Writes down one direction. Gives how long it takes.
    fn direct(&mut self, d: &crate::line::Direction, t: f32, sheets: &Sheets) -> f32 {
        let who = d.arg(0);
        match d.verb.as_str() {
            "cast" => {
                if let Some(old) = self.track(who) {
                    old.gone = t;
                }
                let anim = Some(d.arg(4)).filter(|a| !a.is_empty() && *a != "left").unwrap_or("idle");
                self.tracks.push(Track {
                    who: who.into(),
                    sheet: d.arg(1).into(),
                    born: t,
                    gone: f32::MAX,
                    home: (d.num(2, 0.0), d.num(3, 0.0)),
                    moves: vec![],
                    anims: vec![(t, anim.into())],
                    left: vec![(t, d.left())],
                });
            }
            "walk" => {
                let speed = d.num(2, 120.0).max(1.0);
                let x = d.num(1, 0.0);
                if let Some(tr) = self.track(who) {
                    let from = tr.place(t);
                    let walks = speed <= 90.0 && sheets.has_anim(&tr.sheet, "walk");
                    let lasts = (x - from.0).abs() / speed;
                    tr.left.push((t, x < from.0));
                    tr.anims.push((t, if walks { "walk" } else { "run" }.into()));
                    tr.moves.push(Move { from: t, to: t + lasts, start: from, end: (x, from.1), way: Way::Straight });
                    tr.anims.push((t + lasts, "idle".into()));
                    return lasts;
                }
            }
            "drop" => {
                let to = (d.num(1, 0.0), d.num(2, 0.0));
                if let Some(tr) = self.track(who) {
                    tr.moves.push(Move { from: t, to: t + 0.42, start: (to.0, to.1 - 300.0), end: to, way: Way::In });
                    tr.anims.extend([(t, "fall".into()), (t + 0.42, "land".into()), (t + 0.6, "idle".into())]);
                    self.shakes.push((t + 0.42, t + 0.57, 1.5));
                    return 0.6;
                }
            }
            "leap" | "fly" => {
                let leap = d.verb == "leap";
                let to = (d.num(1, 0.0), d.num(2, 0.0));
                let lasts = d.num(3, if leap { 0.7 } else { 1.0 }).max(0.0);
                if let Some(tr) = self.track(who) {
                    let from = tr.place(t);
                    if leap {
                        tr.left.push((t, to.0 < from.0));
                        tr.anims.extend([(t, "rise".into()), (t + lasts * 0.4, "apex".into()), (t + lasts * 0.6, "fall".into())]);
                    } else {
                        tr.anims.push((t, "apex".into()));
                    }
                    tr.moves.push(Move { from: t, to: t + lasts, start: from, end: to, way: if leap { Way::Arc } else { Way::Out } });
                    return lasts;
                }
            }
            "act" => {
                let anim = Some(d.arg(1)).filter(|a| !a.is_empty()).unwrap_or("idle").to_string();
                if let Some(tr) = self.track(who) {
                    if tr.anims.iter().rev().find(|a| a.0 <= t).is_none_or(|a| a.1 != anim) {
                        tr.anims.push((t, anim));
                    }
                }
            }
            "face" => {
                if let Some(tr) = self.track(who) {
                    tr.left.push((t, d.left()));
                }
            }
            "gone" => {
                if let Some(tr) = self.track(who) {
                    tr.gone = t;
                }
            }
            "hide" | "hero" => {
                let mut h = self.hero.last().unwrap().1;
                h.seen = d.verb == "hero";
                if h.seen {
                    h.x = d.num(0, 0.0);
                    h.left = d.left();
                }
                self.hero.push((t, h));
            }
            "camera" if who == "hero" => self.camera.push((t, Look::Hero)),
            "camera" => {
                let lasts = d.num(2, 0.0).max(0.0);
                let from = self.looks_at(t);
                self.camera.push((t, Look::Go(Move { from: t, to: t + lasts, start: from, end: (d.num(0, 0.0), d.num(1, 0.0)), way: Way::InOut })));
                return lasts;
            }
            "follow" => {
                if let Some(at) = self.track(who).map(|tr| tr.place(t)) {
                    let on_hero = matches!(self.camera.last(), Some((_, Look::Hero)));
                    let from = if on_hero { at } else { self.looks_at(t) };
                    self.camera.push((t, Look::Follow(who.into(), (from.0 - at.0, from.1 - at.1))));
                }
            }
            "fade" => {
                let lasts = d.num(1, 0.5).max(0.0);
                let from = self.fades.last().map_or((0.0, 0.0), |m| m.at(t));
                self.fades.push(Move { from: t, to: t + lasts, start: from, end: (if who == "out" { 1.0 } else { 0.0 }, 0.0), way: Way::Straight });
                return lasts;
            }
            "wait" => return d.num(0, 1.0).max(0.0),
            "shake" => self.shakes.push((t, t + d.num(1, 0.3), d.num(0, 2.0))),
            "film" => {
                self.films.push((t, t + 3.0, who.into()));
                self.fades.push(Move { from: t + 3.0, to: t + 3.0, start: (1.0, 0.0), end: (1.0, 0.0), way: Way::Straight });
                return 3.0;
            }
            _ => {}
        }
        0.0
    }

    fn hero_at(&self, t: f32) -> Hero {
        self.hero.iter().rev().find(|h| h.0 <= t).unwrap().1
    }

    fn looks_at(&self, t: f32) -> Spot {
        match self.camera.iter().rev().find(|c| c.0 <= t) {
            Some((_, Look::Go(m))) => m.at(t),
            Some((_, Look::Follow(who, from))) => {
                let at = self.tracks.iter().rev().find(|tr| &tr.who == who && tr.born <= t).map_or((0.0, 0.0), |tr| tr.place(t.min(tr.gone)));
                (at.0 + from.0, at.1 + from.1)
            }
            _ => {
                let h = self.hero_at(t);
                (h.x + if h.left { -28.0 } else { 28.0 }, 0.0)
            }
        }
    }

    pub fn at(&self, t: f32) -> Moment {
        let said = self.said.iter().find(|s| s.from <= t && t < s.to).cloned();
        let speaking = said.as_ref().map_or("", |s| s.who.as_str());
        let actors = self
            .tracks
            .iter()
            .filter(|tr| tr.born <= t && t < tr.gone)
            .map(|tr| {
                let (since, anim) = tr.anims.iter().rev().find(|a| a.0 <= t).unwrap_or(&tr.anims[0]);
                let talks = anim == "idle" && tr.who == speaking;
                Actor {
                    who: tr.who.clone(),
                    sheet: tr.sheet.clone(),
                    at: tr.place(t),
                    anim: if talks { "talk_stand".into() } else { anim.clone() },
                    age: t - since,
                    left: tr.left.iter().rev().find(|l| l.0 <= t).is_some_and(|l| l.1),
                }
            })
            .collect();
        Moment {
            actors,
            hero: self.hero_at(t),
            camera: self.looks_at(t),
            black: self.fades.iter().rev().find(|f| f.from <= t).map_or(0.0, |f| f.at(t).0),
            said,
            shake: self.shakes.iter().find(|s| s.0 <= t && t < s.1).map_or(0.0, |s| s.2),
            film: self.films.iter().find(|f| f.0 <= t && t < f.1).map(|f| f.2.clone()),
        }
    }

    /// Every place the camera is told to go to, for taking background pictures.
    pub fn stops(&self) -> Vec<Spot> {
        let mut out: Vec<Spot> = vec![];
        let steps = (self.length / 0.25) as usize + 1;
        for i in 0..=steps {
            let at = self.looks_at(i as f32 * 0.25);
            if !out.iter().any(|o| (o.0 - at.0).abs() < 160.0 && (o.1 - at.1).abs() < 90.0) {
                out.push(at);
            }
        }
        for (_, c) in &self.camera {
            if let Look::Go(m) = c {
                if !out.iter().any(|o| (o.0 - m.end.0).abs() < 1.0 && (o.1 - m.end.1).abs() < 1.0) {
                    out.push(m.end);
                }
            }
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read(lines: &[&str]) -> Vec<Entry> {
        lines.iter().map(|l| Entry::parse(l)).collect()
    }
    fn planned(lines: &[&str]) -> Plan {
        let s = Sheets::new(std::path::Path::new("/nowhere"), Default::default());
        plan(&read(lines), &Pretend::default(), &Room::new(), false, &s)
    }

    #[test]
    fn things_happen_in_turn_or_together() {
        let p = planned(&["@hide hero", "@cast RENJI renji 0", "@walk+ RENJI 120", "@camera 200 -40 2", "RENJI: Hello.", "@gone RENJI"]);
        assert_eq!((p.steps[2].start, p.steps[2].end, p.steps[3].start, p.steps[4].start), (0.0, 1.0, 0.0, 2.0));
        let m = p.at(0.5);
        assert_eq!((m.actors[0].at, m.actors[0].anim.as_str(), m.hero.seen), ((60.0, 0.0), "run", false));
        assert_eq!(p.at(2.0).camera, (200.0, -40.0));
        assert_eq!(p.at(2.5).said.unwrap().words, "Hello.");
        assert!(p.at(p.length).actors.is_empty());
    }

    #[test]
    fn a_new_move_starts_where_the_last_one_got_to() {
        let p = planned(&["@cast A x 0", "@walk+ A 100 100", "@wait 0.5", "@leap A 0 0 1"]);
        assert_eq!(p.at(0.5).actors[0].at.0, 50.0);
        assert_eq!(p.at(1.5).actors[0].at, (0.0, 0.0));
        assert!(p.at(1.0).actors[0].at.1 < -50.0 && p.at(1.0).actors[0].left);
    }

    #[test]
    fn lines_depend_on_the_crew() {
        let e = read(&["RENJI: A. || KURO: B.", "SAKURA: C. | RENJI: D.", "?thirty_two KURO: E."]);
        let s = Sheets::new(std::path::Path::new("/nowhere"), Default::default());
        let mut who = Pretend { along: "KURO".into(), ..Default::default() };
        who.joined.remove("SAKURA");
        let said = |p: &Pretend| plan(&e, p, &Room::new(), false, &s).said.iter().map(|s| s.words.clone()).collect::<Vec<_>>();
        assert_eq!(said(&who), ["A.", "D."]);
        who.marks.insert("thirty_two".into());
        assert_eq!(said(&who).last().unwrap(), "E.");
    }
}
