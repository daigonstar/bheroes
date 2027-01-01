//! The story bible, in blocks.
//!
//! The real bible is an online document. The laptop has a copy in private/,
//! which is replaced every time the real one changes. So this never writes to
//! the copy. It keeps a list of edits instead, lays them over the copy on
//! screen, and writes them into private/new-canon.md, where they wait to be
//! moved into the real bible. Once a fresh copy has the new words in it, the
//! edit has arrived and is dropped from the list.

use crate::project::{keep_backup, write_whole};
use serde::{Deserialize, Serialize};
use std::path::{Path, PathBuf};

pub const MASTERS: &[(&str, &str)] = &[("Story bible", "private/story-bible.md"), ("Game design doc", "private/game-design-doc.md")];
const CANON: &str = "private/new-canon.md";
const STORE: &str = "private/story-editor.json";
const START: &str = "<!-- story-editor:start -->";
const END: &str = "<!-- story-editor:end -->";
const NOTHING: &str = "(Nothing is waiting.)";
const NOTHING_ELSE: &str = "(Nothing else is waiting.)";

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Shape {
    Heading(usize),
    Words,
    Bullet,
    Number,
    Tick,
    Table,
    Quote,
}

pub fn shape(text: &str) -> Shape {
    let t = text.trim_start();
    let hashes = t.chars().take_while(|c| *c == '#').count();
    if (1..=6).contains(&hashes) && t[hashes..].starts_with(' ') {
        Shape::Heading(hashes)
    } else if t.starts_with("- [") {
        Shape::Tick
    } else if t.starts_with("- ") || t.starts_with("* ") {
        Shape::Bullet
    } else if t.starts_with('|') {
        Shape::Table
    } else if t.starts_with('>') {
        Shape::Quote
    } else if t.split_once(". ").is_some_and(|(n, _)| !n.is_empty() && n.len() < 4 && n.chars().all(|c| c.is_ascii_digit())) {
        Shape::Number
    } else {
        Shape::Words
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct Block {
    pub text: String,
    /// The headings it's under, joined with " / ".
    pub section: String,
}

pub fn blocks(text: &str) -> Vec<Block> {
    let mut out: Vec<String> = vec![];
    let mut open = false;
    for line in text.lines() {
        let line = line.trim_end();
        if line.is_empty() {
            open = false;
            continue;
        }
        let s = shape(line);
        let joins = open
            && match (out.last().map(|l| shape(l)), s) {
                (Some(Shape::Table), Shape::Table) | (Some(Shape::Quote), Shape::Quote) => true,
                (Some(Shape::Heading(_)), _) => false,
                (_, Shape::Words) => true,
                // A list inside a list stays with its parent.
                (Some(Shape::Bullet | Shape::Number | Shape::Tick), _) => line.starts_with("  ") || line.starts_with('\t'),
                _ => false,
            };
        if joins {
            let last = out.last_mut().unwrap();
            last.push('\n');
            *last += line;
        } else {
            out.push(line.to_string());
        }
        open = true;
    }
    let mut path: Vec<(usize, String)> = vec![];
    out.into_iter()
        .map(|text| {
            if let Shape::Heading(n) = shape(&text) {
                path.retain(|(m, _)| *m < n);
                path.push((n, text.trim_start_matches('#').trim().to_string()));
            }
            let from = usize::from(path.len() > 1);
            Block { text, section: path[from..].iter().map(|(_, t)| t.as_str()).collect::<Vec<_>>().join(" / ") }
        })
        .collect()
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum What {
    Change,
    /// `before` is the block it comes after.
    Add,
    Remove,
    /// An answer to an inconsistency; `before` is its title.
    Decide,
}

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
pub struct Edit {
    pub master: String,
    pub what: What,
    pub section: String,
    pub before: String,
    pub after: String,
    pub date: String,
}

/// An old name or word that shouldn't turn up in the game any more.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
pub struct Watch {
    pub old: String,
    pub new: String,
}

#[derive(Default, Serialize, Deserialize)]
struct Store {
    #[serde(default)]
    edits: Vec<Edit>,
    #[serde(default)]
    watch: Vec<Watch>,
}

#[derive(Clone, Debug)]
pub struct Row {
    pub text: String,
    pub section: String,
    /// The one of `edits` that made it look like this.
    pub edit: Option<usize>,
    /// Taken out: shown crossed out, with a way back.
    pub removed: bool,
    /// The block in the copy, if it's from there.
    pub base: Option<usize>,
}

pub struct Master {
    pub name: &'static str,
    pub path: &'static str,
    /// None if there is no copy on this computer.
    pub blocks: Option<Vec<Block>>,
    read_at: Option<std::time::SystemTime>,
}

pub struct Bible {
    root: PathBuf,
    backups: PathBuf,
    pub masters: Vec<Master>,
    pub edits: Vec<Edit>,
    pub watch: Vec<Watch>,
    /// How many edits turned up in the real bible since last time.
    pub arrived: usize,
}

/// The same words, whatever kind of quote marks the online document made of them.
pub fn plain(s: &str) -> String {
    let s: String = s
        .chars()
        .map(|c| match c {
            '’' | '‘' => '\'',
            '“' | '”' => '"',
            '\u{a0}' => ' ',
            c => c,
        })
        .filter(|c| *c != '\\')
        .collect();
    s.split_whitespace().collect::<Vec<_>>().join(" ")
}

impl Bible {
    pub fn open(root: &Path, backups: PathBuf) -> Self {
        let store: Store = std::fs::read_to_string(root.join(STORE)).ok().and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_default();
        let mut b = Bible {
            root: root.into(),
            backups,
            masters: MASTERS.iter().map(|(name, path)| Master { name, path, blocks: None, read_at: None }).collect(),
            edits: store.edits,
            watch: store.watch,
            arrived: 0,
        };
        b.look_at_disk();
        b
    }

    /// Reads a copy again if it was replaced. True if something is new.
    pub fn look_at_disk(&mut self) -> bool {
        let mut new = false;
        for i in 0..self.masters.len() {
            let full = self.root.join(self.masters[i].path);
            let at = std::fs::metadata(&full).and_then(|m| m.modified()).ok();
            if at == self.masters[i].read_at {
                continue;
            }
            self.masters[i].read_at = at;
            self.masters[i].blocks = std::fs::read_to_string(&full).ok().map(|t| blocks(&t));
            new = true;
        }
        if new {
            self.drop_arrived();
        }
        new
    }

    fn drop_arrived(&mut self) {
        let before = self.edits.len();
        let masters = &self.masters;
        // What was added under a block goes along when that block's new words arrive.
        let changed: Vec<Edit> = self.edits.iter().filter(|e| e.what == What::Change).cloned().collect();
        for c in changed {
            let there = |t: &str| masters.iter().filter(|m| m.name == c.master).flat_map(|m| m.blocks.iter().flatten()).any(|b| plain(&b.text) == plain(t));
            if there(&c.after) && !there(&c.before) {
                for e in self.edits.iter_mut().filter(|e| e.what == What::Add && e.master == c.master && e.before == c.before) {
                    e.before = c.after.clone();
                }
            }
        }
        self.edits.retain(|e| {
            let Some(blocks) = masters.iter().find(|m| m.name == e.master).and_then(|m| m.blocks.as_ref()) else { return true };
            let has = |t: &str| blocks.iter().any(|b| plain(&b.text) == plain(t));
            match e.what {
                What::Change => has(&e.before) || !has(&e.after),
                What::Add => !has(&e.after),
                What::Remove => has(&e.before),
                What::Decide => open_questions(blocks.iter().map(|b| (b.text.as_str(), b.section.as_str()))).iter().any(|q| plain(&q.title) == plain(&e.before)),
            }
        });
        let gone = before - self.edits.len();
        if gone > 0 {
            self.arrived += gone;
            let _ = self.save();
        }
    }

    pub fn master(&self, name: &str) -> Option<&Master> {
        self.masters.iter().find(|m| m.name == name)
    }

    /// The bible as it will be, with every waiting edit in its place. The second
    /// list is edits whose block isn't there any more.
    pub fn rows(&self, name: &str) -> (Vec<Row>, Vec<usize>) {
        let Some(blocks) = self.master(name).and_then(|m| m.blocks.as_ref()) else { return (vec![], vec![]) };
        let mut used = vec![false; self.edits.len()];
        let mut out: Vec<Row> = vec![];
        let mine = |what: What| self.edits.iter().enumerate().filter(move |(_, e)| e.master == name && e.what == what);
        let mut added = vec![false; self.edits.len()];
        for (i, b) in blocks.iter().enumerate() {
            let words = plain(&b.text);
            let fits = |e: &Edit| plain(&e.before) == words && (e.section == b.section || !blocks.iter().any(|o| o.section == e.section && plain(&o.text) == words));
            let mut row = Row { text: b.text.clone(), section: b.section.clone(), edit: None, removed: false, base: Some(i) };
            if let Some((n, e)) = mine(What::Change).chain(mine(What::Remove)).find(|(n, e)| !used[*n] && fits(e)) {
                used[n] = true;
                row.edit = Some(n);
                match e.what {
                    What::Remove => row.removed = true,
                    _ => row.text = e.after.clone(),
                }
            }
            out.push(row);
            for (n, e) in mine(What::Add) {
                if !added[n] && fits(e) {
                    added[n] = true;
                    used[n] = true;
                    out.push(Row { text: e.after.clone(), section: b.section.clone(), edit: Some(n), removed: false, base: None });
                }
            }
        }
        let lost = self.edits.iter().enumerate().filter(|(n, e)| e.master == name && e.what != What::Decide && !used[*n]).map(|(n, _)| n).collect();
        (out, lost)
    }

    // ---------------------------------------------------------------- editing

    pub fn change(&mut self, master: &str, row: &Row, text: &str) {
        let text = text.trim_end().to_string();
        if let Some(n) = row.edit {
            if text.trim().is_empty() && self.edits[n].what == What::Add {
                self.edits.remove(n);
            } else if self.edits[n].what == What::Change && plain(&text) == plain(&self.edits[n].before) {
                self.edits.remove(n);
            } else {
                self.edits[n].after = text;
                self.edits[n].date = today();
            }
        } else if text != row.text {
            self.push(master, What::Change, &row.section, &row.text, &text);
        }
    }

    pub fn remove(&mut self, master: &str, row: &Row) {
        match row.edit {
            Some(n) if self.edits[n].what == What::Add => {
                self.edits.remove(n);
            }
            Some(n) => self.edits[n].what = What::Remove,
            None => self.push(master, What::Remove, &row.section, &row.text, ""),
        }
    }

    /// A new block under this one.
    pub fn add_after(&mut self, master: &str, rows: &[Row], at: usize, text: &str) {
        let row = &rows[at];
        let Some(base) = rows[..=at].iter().rev().find(|r| r.base.is_some()) else { return };
        let before = match base.edit {
            Some(n) => self.edits[n].before.clone(),
            None => base.text.clone(),
        };
        let edit = Edit { master: master.into(), what: What::Add, section: base.section.clone(), before, after: text.into(), date: today() };
        // Several under the same block keep their order.
        let to = match row.edit {
            Some(n) if row.base.is_none() => n + 1,
            _ => rows[at + 1..].iter().take_while(|r| r.base.is_none()).filter_map(|r| r.edit).min().unwrap_or(self.edits.len()),
        };
        self.edits.insert(to, edit);
    }

    pub fn undo(&mut self, edit: usize) {
        self.edits.remove(edit);
    }

    /// Puts an edit whose block has changed on top of the block as it is now.
    pub fn put_on(&mut self, edit: usize, row: &Row) {
        self.edits[edit].before = row.text.clone();
        self.edits[edit].section = row.section.clone();
    }

    pub fn decide(&mut self, question: &Question, answer: &str) {
        self.edits.retain(|e| e.what != What::Decide || e.before != question.title);
        if !answer.trim().is_empty() {
            self.push(MASTERS[0].0, What::Decide, &question.group, &question.title, answer.trim());
        }
    }
    pub fn answer(&self, question: &Question) -> Option<&str> {
        self.edits.iter().find(|e| e.what == What::Decide && e.before == question.title).map(|e| e.after.as_str())
    }

    fn push(&mut self, master: &str, what: What, section: &str, before: &str, after: &str) {
        self.edits.push(Edit { master: master.into(), what, section: section.into(), before: before.into(), after: after.into(), date: today() });
    }

    pub fn questions(&self) -> Vec<Question> {
        let (rows, _) = self.rows(MASTERS[0].0);
        open_questions(rows.iter().filter(|r| !r.removed).map(|r| (r.text.as_str(), r.section.as_str())))
    }

    // ----------------------------------------------------------------- saving

    pub fn save(&self) -> Result<(), String> {
        if !self.root.join("private").is_dir() {
            return Err("There is no private folder here, so there's nowhere safe to keep story notes.".into());
        }
        let store = Store { edits: self.edits.clone(), watch: self.watch.clone() };
        write_whole(&self.root.join(STORE), &serde_json::to_string_pretty(&store).map_err(|e| e.to_string())?)?;
        let full = self.root.join(CANON);
        let old = std::fs::read_to_string(&full).unwrap_or_default();
        let new = with_edits(&old, &self.edits);
        if new != old {
            if !old.is_empty() {
                keep_backup(&self.backups, CANON, &old)?;
            }
            write_whole(&full, &new)?;
        }
        Ok(())
    }
}

/// new-canon.md with our part of it brought up to date. The rest is left alone.
fn with_edits(old: &str, edits: &[Edit]) -> String {
    let mut text = match (old.find(START), old.find(END)) {
        (Some(a), Some(b)) if a < b => format!("{}{}", old[..a].trim_end(), &old[b + END.len()..]),
        _ => old.trim_end().to_string(),
    };
    if text.trim().is_empty() {
        text = "# New canon, waiting to go into the masters".into();
    }
    text = text.trim_end().to_string();
    if edits.is_empty() {
        return text.replace(NOTHING_ELSE, NOTHING) + "\n";
    }
    text = text.replace(NOTHING, NOTHING_ELSE);
    let quote = |t: &str| t.lines().map(|l| format!("> {l}")).collect::<Vec<_>>().join("\n");
    text += &format!("\n\n{START}\n\n## From the story editor\n\nRobb made these in the story editor. Move each one into its master, then refresh the copy. Leave this part alone: the app empties it when it sees them in the copy.\n");
    for e in edits {
        text += &match e.what {
            What::Change => format!("\n### {} · {} · {} · changed\n\n**It said:**\n\n{}\n\n**It should say:**\n\n{}\n", e.date, e.master, e.section, quote(&e.before), quote(&e.after)),
            What::Add => format!("\n### {} · {} · {} · added\n\n**Under this:**\n\n{}\n\n**Add:**\n\n{}\n", e.date, e.master, e.section, quote(&e.before), quote(&e.after)),
            What::Remove => format!("\n### {} · {} · {} · taken out\n\n**Take this out:**\n\n{}\n", e.date, e.master, e.section, quote(&e.before)),
            What::Decide => format!("\n### {} · {} · inconsistency settled\n\n**Question:** {}\n\n**Robb's answer:**\n\n{}\n", e.date, e.master, e.before, quote(&e.after)),
        };
    }
    text + &format!("\n{END}\n")
}

pub fn today() -> String {
    // Civil date from days since 1970 (Howard Hinnant's sum), so no clock library is needed.
    let secs = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(0, |d| d.as_secs());
    let z = (secs / 86400) as i64 + 719468;
    let era = z / 146097;
    let doe = z - era * 146097;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let (d, m) = (doy - (153 * mp + 2) / 5 + 1, if mp < 10 { mp + 3 } else { mp - 9 });
    format!("{}-{m:02}-{d:02}", yoe + era * 400 + i64::from(m <= 2))
}

// ------------------------------------------------------------ inconsistencies

/// One "- [ ]" from the bible's list of inconsistencies.
#[derive(Clone, Debug, PartialEq)]
pub struct Question {
    pub title: String,
    pub body: String,
    pub suggestion: Option<String>,
    /// Places in the game or headings in the bible.
    pub places: Vec<String>,
    /// Words it quotes, to look for in the game.
    pub quotes: Vec<String>,
    pub group: String,
}

pub fn open_questions<'a>(rows: impl Iterator<Item = (&'a str, &'a str)>) -> Vec<Question> {
    rows.filter(|(_, section)| section.split(" / ").any(|s| s.to_lowercase().starts_with("inconsistenc")))
        .filter_map(|(text, section)| Some(question(text.trim_start().strip_prefix("- [ ]")?.trim(), section.rsplit(" / ").next().unwrap_or(section))))
        .collect()
}

fn question(text: &str, group: &str) -> Question {
    let (text, places) = match text.split_once("*Where:*") {
        Some((t, w)) => (t, w.split('`').skip(1).step_by(2).map(String::from).collect()),
        None => (text, vec![]),
    };
    let (text, suggestion) = match text.split_once("*Suggestion:*") {
        Some((t, s)) => (t, Some(s.trim().to_string())),
        None => (text, None),
    };
    let (title, body) = match text.strip_prefix("**").and_then(|t| t.split_once("**")) {
        Some((t, b)) => (t.trim().to_string(), b.trim().to_string()),
        None => match text.split_once(". ") {
            Some((t, b)) => (format!("{t}."), b.trim().to_string()),
            None => (text.trim().to_string(), String::new()),
        },
    };
    let quotes = text.split('“').skip(1).filter_map(|p| p.split_once('”')).map(|(q, _)| q.trim_end_matches(['.', ',']).to_string()).collect();
    Question { title, body: body.replace("**", ""), suggestion, places, quotes, group: group.into() }
}

#[cfg(test)]
mod tests {
    use super::*;

    const COPY: &str = "> A copy.\n\n# The Bible\n\nIntro\nsecond line.\n\n## People\n\n- One: a.\n- Two: b.\n  - inside two\n\n| A | B |\n| --- | --- |\n| 1 | 2 |\n\n## Inconsistencies to settle\n\n### Story\n\n- [ ] **Which year?** One line says “four years”. *Suggestion:* three. *Where:* `ward.tscn Talk`, `People`\n- [x] **Done.**\n";

    fn folder(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("story_editor_{name}_{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(dir.join("private")).unwrap();
        std::fs::write(dir.join("private/story-bible.md"), COPY).unwrap();
        std::fs::write(dir.join("private/new-canon.md"), "# New canon\n\nRobb: keep me.\n\n(Nothing is waiting.)\n").unwrap();
        dir
    }
    fn open(dir: &Path) -> Bible {
        Bible::open(dir, dir.join("backups"))
    }

    #[test]
    fn splits_into_blocks() {
        let b = blocks(COPY);
        let shapes: Vec<_> = b.iter().map(|b| shape(&b.text)).collect();
        use Shape::*;
        assert_eq!(shapes, [Quote, Heading(1), Words, Heading(2), Bullet, Bullet, Table, Heading(2), Heading(3), Tick, Tick]);
        assert_eq!((b[2].text.as_str(), b[5].text.as_str()), ("Intro\nsecond line.", "- Two: b.\n  - inside two"));
        assert_eq!(b[9].section, "Inconsistencies to settle / Story");
    }

    #[test]
    fn edits_survive_a_new_copy_and_leave_once_they_arrive() {
        let dir = folder("edits");
        let mut b = open(&dir);
        let (rows, _) = b.rows("Story bible");
        b.change("Story bible", &rows[4], "- One: changed.");
        let (rows, _) = b.rows("Story bible");
        b.add_after("Story bible", &rows, 4, "- One and a half.");
        let (rows, _) = b.rows("Story bible");
        b.add_after("Story bible", &rows, 5, "- One and three quarters.");
        let (rows, _) = b.rows("Story bible");
        b.remove("Story bible", &rows[7]);
        b.save().unwrap();
        let canon = std::fs::read_to_string(dir.join("private/new-canon.md")).unwrap();
        assert!(canon.contains("Robb: keep me.") && canon.contains("(Nothing else is waiting.)") && canon.contains("> - One: changed."));
        assert_eq!(std::fs::read_to_string(dir.join("private/story-bible.md")).unwrap(), COPY, "the copy is never touched");

        // Somebody replaces the copy with one that only has the first edit in it.
        std::thread::sleep(std::time::Duration::from_millis(20));
        std::fs::write(dir.join("private/story-bible.md"), COPY.replace("- One: a.", "- One: changed.").replace("Intro", "New intro")).unwrap();
        let mut b = open(&dir);
        assert_eq!((b.arrived, b.edits.len()), (1, 3));
        let (rows, lost) = b.rows("Story bible");
        let texts: Vec<_> = rows.iter().map(|r| r.text.as_str()).collect();
        assert!(texts.contains(&"New intro\nsecond line.") && rows.iter().any(|r| r.removed));
        assert!(lost.is_empty() && texts[4..7] == ["- One: changed.", "- One and a half.", "- One and three quarters."]);

        // The block itself is rewritten somewhere else: the edits are offered again, not lost.
        std::thread::sleep(std::time::Duration::from_millis(20));
        std::fs::write(dir.join("private/story-bible.md"), COPY.replace("- One: a.", "- One: something else.")).unwrap();
        assert!(b.look_at_disk());
        let (rows, lost) = b.rows("Story bible");
        assert_eq!(lost.len(), 2);
        b.put_on(lost[0], &rows[4]);
        assert!(b.rows("Story bible").0.iter().any(|r| r.text == "- One and a half."));
        b.edits.clear();
        b.save().unwrap();
        assert_eq!(std::fs::read_to_string(dir.join("private/new-canon.md")).unwrap(), "# New canon\n\nRobb: keep me.\n\n(Nothing is waiting.)\n");
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn lists_what_is_open() {
        let dir = folder("open");
        let mut b = open(&dir);
        let q = b.questions();
        assert_eq!(q.len(), 1);
        assert_eq!((q[0].title.as_str(), q[0].suggestion.as_deref()), ("Which year?", Some("three.")));
        assert_eq!((q[0].places.clone(), q[0].quotes.clone()), (vec!["ward.tscn Talk".to_string(), "People".into()], vec!["four years".to_string()]));
        b.decide(&q[0], "Three.");
        assert_eq!(b.answer(&q[0]), Some("Three."));
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn knows_the_date() {
        let t = today();
        assert!(t.len() == 10 && t.starts_with("20"), "{t}");
    }
}
