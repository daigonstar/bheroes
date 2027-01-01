//! One entry of a list of lines: something said, or a stage direction.
//! `parse` and `text` are exact opposites, so an entry nobody touched is
//! written back the way it was. See docs/dev/cutscenes.md for what they mean.

#[derive(Clone, Debug, PartialEq)]
pub struct Entry {
    /// What it waits for, with the sign: "?thirty_two", "!later".
    pub conditions: Vec<String>,
    pub body: Body,
}

#[derive(Clone, Debug, PartialEq)]
pub enum Body {
    /// Who says it, depending on who is there. Nearly always just one.
    Talk(Vec<Version>),
    Direction(Direction),
    /// Not talk: kept as it is.
    Other(String),
}

/// How a version is joined to the one before it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Join {
    First,
    /// " | ": said if the first speaker hasn't joined.
    Otherwise,
    /// " || ": said by whoever is along.
    OrWhoeverIsHere,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Version {
    pub join: Join,
    pub who: String,
    pub comm: bool,
    pub words: String,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Direction {
    pub verb: String,
    /// "+": carry on without waiting.
    pub meanwhile: bool,
    pub args: Vec<String>,
}

impl Direction {
    pub fn new(verb: &str, args: &[&str]) -> Self {
        Direction { verb: verb.into(), meanwhile: false, args: args.iter().map(|s| s.to_string()).collect() }
    }
    pub fn arg(&self, i: usize) -> &str {
        self.args.get(i).map_or("", |s| s.as_str())
    }
    pub fn num(&self, i: usize, otherwise: f32) -> f32 {
        self.arg(i).parse().unwrap_or(otherwise)
    }
    pub fn left(&self) -> bool {
        self.args.iter().any(|a| a == "left")
    }
    /// Sets argument `i`, filling any gap before it with 0.
    pub fn set(&mut self, i: usize, value: String) {
        // "left" may stand where a number should go: keep it last.
        let left = self.left() && i > 0 && !matches!(self.verb.as_str(), "face");
        if left {
            self.args.retain(|a| a != "left");
        }
        while self.args.len() <= i {
            self.args.push("0".into());
        }
        self.args[i] = value;
        if left {
            self.args.push("left".into());
        }
    }
    pub fn set_left(&mut self, left: bool) {
        self.args.retain(|a| a != "left");
        if left {
            self.args.push("left".into());
        }
    }
}

/// Whole pixels and short seconds, the way they are written by hand.
pub fn number(v: f32) -> String {
    let s = format!("{v:.2}");
    let s = s.trim_end_matches('0').trim_end_matches('.');
    if s == "-0" { "0".into() } else { s.into() }
}

fn is_condition(word: &str) -> bool {
    let mut c = word.chars();
    matches!(c.next(), Some('?' | '!'))
        && c.next().is_some_and(|c| c.is_ascii_alphabetic() || c == '_')
        && c.all(|c| c.is_ascii_alphanumeric() || c == '_')
}

impl Entry {
    pub fn talk(who: &str, words: &str) -> Self {
        Entry { conditions: vec![], body: Body::Talk(vec![Version { join: Join::First, who: who.into(), comm: false, words: words.into() }]) }
    }
    pub fn direction(verb: &str, args: &[&str]) -> Self {
        Entry { conditions: vec![], body: Body::Direction(Direction::new(verb, args)) }
    }

    pub fn parse(line: &str) -> Self {
        let mut rest = line;
        let mut conditions = vec![];
        while let Some((word, after)) = rest.split_once(' ') {
            if !is_condition(word) {
                break;
            }
            conditions.push(word.to_string());
            rest = after;
        }
        let entry = Entry { conditions: conditions.clone(), body: Self::body(rest) };
        // Anything written in an unusual way stays exactly as it was.
        if entry.text() == line { entry } else { Entry { conditions, body: Body::Other(rest.to_string()) } }
    }

    fn body(rest: &str) -> Body {
        if let Some(direction) = rest.strip_prefix('@') {
            let mut words = direction.split(' ').map(String::from);
            let verb = words.next().unwrap_or_default();
            let meanwhile = verb.ends_with('+');
            return Body::Direction(Direction { verb: verb.trim_end_matches('+').into(), meanwhile, args: words.collect() });
        }
        let mut versions = vec![];
        let mut join = Join::First;
        let mut rest = rest;
        loop {
            let bars = rest.find(" || ");
            let bar = rest.find(" | ");
            let (piece, next) = match (bar, bars) {
                (Some(a), Some(b)) if b < a => (&rest[..b], Some((&rest[b + 4..], Join::OrWhoeverIsHere))),
                (Some(a), _) => (&rest[..a], Some((&rest[a + 3..], Join::Otherwise))),
                (None, Some(b)) => (&rest[..b], Some((&rest[b + 4..], Join::OrWhoeverIsHere))),
                (None, None) => (rest, None),
            };
            let Some((name, words)) = piece.split_once(": ") else {
                return Body::Other(rest.to_string());
            };
            let (who, comm) = match name.strip_suffix(" (COMM)") {
                Some(who) => (who, true),
                None => (name, false),
            };
            if who.is_empty() || who.len() > 32 || who.contains('/') {
                return Body::Other(rest.to_string());
            }
            versions.push(Version { join, who: who.into(), comm, words: words.into() });
            match next {
                Some((after, how)) => {
                    rest = after;
                    join = how;
                }
                None => return Body::Talk(versions),
            }
        }
    }

    pub fn text(&self) -> String {
        let mut out = String::new();
        for c in &self.conditions {
            out += c;
            out.push(' ');
        }
        match &self.body {
            Body::Other(s) => out += s,
            Body::Direction(d) => {
                out.push('@');
                out += &d.verb;
                if d.meanwhile {
                    out.push('+');
                }
                for a in &d.args {
                    out.push(' ');
                    out += a;
                }
            }
            Body::Talk(versions) => {
                for v in versions {
                    out += match v.join {
                        Join::First => "",
                        Join::Otherwise => " | ",
                        Join::OrWhoeverIsHere => " || ",
                    };
                    out += &v.text();
                }
            }
        }
        out
    }
}

impl Version {
    pub fn text(&self) -> String {
        format!("{}{}: {}", self.who, if self.comm { " (COMM)" } else { "" }, self.words)
    }
}

/// Everything a stage direction can be, for the menus.
pub struct Verb {
    pub name: &'static str,
    /// What the button says.
    pub label: &'static str,
    pub help: &'static str,
    /// Its first word is somebody on stage.
    pub person: bool,
    /// The least it needs, counting the verb (as in tests/story_test.gd).
    pub needs: usize,
    pub example: &'static [&'static str],
}

pub const VERBS: &[Verb] = &[
    Verb { name: "cast", label: "Put on stage", help: "Somebody appears at a place.", person: true, needs: 3, example: &["RENJI", "renji", "0"] },
    Verb { name: "walk", label: "Walk to", help: "Walks to a place. Under 90 is a walk, above that a run.", person: true, needs: 3, example: &["RENJI", "100", "80"] },
    Verb { name: "act", label: "Do a move", help: "Plays an animation from their sheet.", person: true, needs: 3, example: &["RENJI", "idle"] },
    Verb { name: "face", label: "Turn round", help: "Looks left or right.", person: true, needs: 3, example: &["RENJI", "left"] },
    Verb { name: "drop", label: "Drop in", help: "Falls in from above the picture.", person: true, needs: 3, example: &["RENJI", "0", "0"] },
    Verb { name: "leap", label: "Leap to", help: "Jumps to a place, in seconds.", person: true, needs: 5, example: &["RENJI", "100", "0", "0.7"] },
    Verb { name: "fly", label: "Fly to", help: "Goes straight through the air, in seconds.", person: true, needs: 5, example: &["VOLT", "100", "-60", "1"] },
    Verb { name: "gone", label: "Leave in smoke", help: "Disappears in a puff of smoke.", person: true, needs: 2, example: &["KURO"] },
    Verb { name: "camera", label: "Move the camera", help: "Goes to a place in seconds. 0 is a cut. \"hero\" goes back to the player.", person: false, needs: 2, example: &["0", "-40", "1"] },
    Verb { name: "follow", label: "Camera follows", help: "The camera goes along with somebody until it's moved again.", person: true, needs: 2, example: &["RENJI"] },
    Verb { name: "fade", label: "Fade", help: "To black (out) or back (in).", person: false, needs: 2, example: &["out", "0.5"] },
    Verb { name: "wait", label: "Wait", help: "A pause, in seconds.", person: false, needs: 2, example: &["0.8"] },
    Verb { name: "hide", label: "Hide the player", help: "The hero you play disappears, so an actor can stand in.", person: false, needs: 2, example: &["hero"] },
    Verb { name: "hero", label: "Player comes back", help: "The hero you play is back, standing here.", person: false, needs: 2, example: &["0"] },
    Verb { name: "clear", label: "Clear enemies", help: "Hides enemies this near until the scene is over.", person: false, needs: 1, example: &["900"] },
    Verb { name: "shake", label: "Shake", help: "How hard, and for how many seconds.", person: false, needs: 2, example: &["3", "0.4"] },
    Verb { name: "sound", label: "Sound", help: "Plays a sound effect.", person: false, needs: 2, example: &["land"] },
    Verb { name: "music", label: "Music", help: "Changes the song.", person: false, needs: 2, example: &["hub"] },
    Verb { name: "mark", label: "Remember", help: "Remembers that something has happened.", person: false, needs: 2, example: &["something_happened"] },
    Verb { name: "join", label: "Join the party", help: "A hero is in the party from now on.", person: false, needs: 2, example: &["sakura"] },
    Verb { name: "cue", label: "Tell the fight", help: "The fight that plays this scene does its part now.", person: false, needs: 2, example: &["beam"] },
    Verb { name: "film", label: "Play a film", help: "Shots of other places, from scenes/story.", person: false, needs: 2, example: &["prologue"] },
    Verb { name: "name_nine", label: "Name Nine", help: "The player picks a name for Nine. Only works in the bunker.", person: false, needs: 1, example: &[] },
];

pub fn verb(name: &str) -> Option<&'static Verb> {
    VERBS.iter().find(|v| v.name == name)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn there_and_back() {
        for line in [
            "RENJI: Hm.",
            "KURO (COMM): No: never.",
            "?thirty_two !later KURO: ...Yes.",
            "SAKURA: Who? | RENJI: Somebody.",
            "RENJI: How many. || SAKURA: How many? || VOLT: Nine.",
            "@walk+ KURO 830 170",
            "@cast CAPTAIN relay_captain 850 0 idle left",
            "@cast  odd",
            "!thirty_two @act KURO back",
            "What? No name here",
            "",
        ] {
            assert_eq!(Entry::parse(line).text(), line);
        }
        let Body::Talk(v) = Entry::parse("RENJI: A. || SAKURA: B. | RENJI: C.").body else { panic!() };
        assert_eq!((v.len(), v[1].join, v[2].join), (3, Join::OrWhoeverIsHere, Join::Otherwise));
    }

    #[test]
    fn left_stays_last() {
        let Body::Direction(mut d) = Entry::parse("@cast A renji 850 left").body else { panic!() };
        d.set(3, "-40".into());
        assert_eq!(d.args, ["A", "renji", "850", "-40", "left"]);
    }

    #[test]
    fn numbers_look_handwritten() {
        assert_eq!((number(120.0), number(-0.001), number(0.7)), ("120".into(), "0".into(), "0.7".into()));
    }
}
