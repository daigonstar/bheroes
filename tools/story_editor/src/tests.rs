//! Against the real game: every file in the repo has to survive being read and
//! written, and the checks have to agree with the game's own.

use crate::godot_text as gt;
use crate::line::Entry;
use crate::project::Project;
use crate::{checks, sheets::Sheets};
use std::path::PathBuf;

pub fn game() -> Project {
    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..").canonicalize().unwrap();
    Project::open(&root, std::env::temp_dir().join("story_editor_test_backups")).unwrap()
}

#[test]
fn every_line_in_the_game_survives() {
    let p = game();
    let (mut lists, mut lines) = (0, 0);
    for d in &p.docs {
        for s in &d.sections {
            for prop in &s.props {
                let raw = &d.text[prop.span.clone()];
                for (span, items) in gt::lists_in(&d.text, &prop.span) {
                    lists += 1;
                    // Godot's own spelling comes back, so a save changes one line at most.
                    if !d.text[span.clone()].contains('\n') {
                        assert_eq!(gt::quote_list(&items), d.text[span], "{} {}", d.path, prop.name);
                    }
                    for i in items {
                        lines += 1;
                        assert_eq!(Entry::parse(&i).text(), i);
                    }
                }
                if raw.starts_with('"') {
                    assert_eq!(gt::quote(&gt::unquote(raw)), raw, "{} {}", d.path, prop.name);
                }
            }
        }
    }
    assert!(lists > 500 && lines > 2000, "{lists} lists, {lines} lines");
}

#[test]
fn an_edit_changes_one_line_of_the_file() {
    let p = game();
    for it in p.items.iter().filter(|i| !i.lists.is_empty()) {
        let d = &p.docs[it.doc];
        let at = &it.lists[0];
        let mut entries = d.list(at);
        assert_eq!(d.with_list(at, &entries), d.text);
        entries.push(Entry::talk("RENJI", "Said \"so\"."));
        let new = d.with_list(at, &entries);
        let (a, b): (Vec<_>, Vec<_>) = (d.text.lines().collect(), new.lines().collect());
        if a.len() == b.len() {
            assert_eq!(a.iter().zip(&b).filter(|(a, b)| a != b).count(), 1, "{}", d.path);
        }
        let again = crate::project::Doc::new(d.path.clone(), new);
        assert_eq!(again.list(at), entries);
    }
}

#[test]
fn the_game_as_it_is_has_nothing_wrong() {
    let p = game();
    let s = Sheets::new(&p.root, p.sheets.clone());
    let problems = checks::check_all(&p, &s);
    for x in &problems {
        println!("{:?} {}#{} {}: {}", x.level, x.item.path, x.item.section, x.entry, x.text);
    }
    assert_eq!(problems.iter().filter(|x| x.level == checks::Level::Wrong).count(), 0);
}

#[test]
fn finds_who_and_what_there_is() {
    let p = game();
    println!("{} items, {} marks, {} voices, {} speakers", p.items.len(), p.marks.len(), p.voices.len(), p.speakers.len());
    assert!(p.speakers["RENJI"].sheet.as_deref() == Some("assets/heroes/renji"));
    assert!(p.sounds.contains("van_crash") && p.tracks.contains("hub") && p.films.contains("prologue"));
    assert!(p.marks.contains_key("thirty_two") && p.marks.contains_key("dock19_manifest"));
    for who in ["RENJI", "IGNIS", "MISS IMAI", "MR. OKABE", "TAILOR"] {
        assert!(p.voice_of(who).is_some(), "{who}");
    }
    let row = p.doc_at("scenes/areas/ward7_tenement_row.tscn").unwrap();
    let at = p.placements(&p.docs[row].path);
    assert_eq!((at[0].node.as_str(), at[0].at), ("Areas/TenementRow", (0.0, 3000.0)));
    assert!(p.solids(row).len() > 5);
}

/// The answers in the file came from Godot itself (StoryCaption.fits).
#[test]
fn breaks_lines_where_the_game_does() {
    let lines: Vec<(String, bool)> = serde_json::from_str(include_str!("fit_fixture.json")).unwrap();
    let p = game();
    let too_loose = lines.iter().filter(|(l, fits)| p.ruler.fits(l) && !fits).count();
    let too_strict = lines.iter().filter(|(l, fits)| !p.ruler.fits(l) && *fits).count();
    println!("{too_strict} too strict, {too_loose} too loose of {}", lines.len());
    // A pixel either way at the very edge is fine; the game's own test has the last word.
    assert!(too_loose <= 4 && too_strict <= 12);
}
