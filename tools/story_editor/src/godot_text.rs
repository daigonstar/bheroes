//! Reads Godot's text files (.tscn and .tres) and changes only the words.
//!
//! The file is kept as it is, byte for byte. Everything the app can edit is
//! found by its place in the text, and a save cuts out just that piece and puts
//! the new one in. Nothing else is ever rewritten, so Godot sees the smallest
//! possible change and so does git.

use std::ops::Range;

/// One `[node ...]`, `[resource]` or `[sub_resource ...]` part of a file.
#[derive(Clone, Debug)]
pub struct Section {
    /// "node", "sub_resource", "resource", "ext_resource", ...
    pub tag: String,
    /// name, type, parent, id, ... as written in the header, without quotes.
    pub attrs: Vec<(String, String)>,
    pub props: Vec<Prop>,
    /// From the "[" to just before the next section.
    pub span: Range<usize>,
    /// Where a new property line can go: right after the last one.
    pub props_end: usize,
}

#[derive(Clone, Debug)]
pub struct Prop {
    pub name: String,
    /// Where the value is in the file.
    pub span: Range<usize>,
    /// The whole line, with its name and its newline.
    pub line: Range<usize>,
}

impl Section {
    pub fn attr(&self, name: &str) -> Option<&str> {
        self.attrs.iter().find(|(k, _)| k == name).map(|(_, v)| v.as_str())
    }
    pub fn prop(&self, name: &str) -> Option<&Prop> {
        self.props.iter().find(|p| p.name == name)
    }
}

/// Skips a quoted string that starts at `i`; gives the place after its end.
fn skip_string(b: &[u8], mut i: usize) -> usize {
    i += 1;
    while i < b.len() {
        match b[i] {
            b'\\' => i += 2,
            b'"' => return i + 1,
            _ => i += 1,
        }
    }
    b.len()
}

pub fn parse(text: &str) -> Vec<Section> {
    let b = text.as_bytes();
    let mut out: Vec<Section> = Vec::new();
    let mut i = 0;
    while i < b.len() {
        match b[i] {
            b'\n' | b'\r' | b' ' | b'\t' => i += 1,
            b';' => i = line_end(b, i),
            b'[' => {
                let start = i;
                let (end, tag, attrs) = header(text, i);
                if let Some(last) = out.last_mut() {
                    last.span.end = start;
                }
                i = line_end(b, end);
                out.push(Section { tag, attrs, props: vec![], span: start..b.len(), props_end: i });
            }
            _ => {
                let line_start = i;
                let end = value_end(b, i);
                let line = &text[line_start..end];
                if let (Some(eq), Some(section)) = (line.find('='), out.last_mut()) {
                    let value = line_start + eq + 1;
                    let value = value + text[value..end].len() - text[value..end].trim_start().len();
                    let value_stop = value + text[value..end].trim_end().len();
                    let line_stop = (end + 1).min(b.len());
                    section.props.push(Prop {
                        name: line[..eq].trim().to_string(),
                        span: value..value_stop,
                        line: line_start..line_stop,
                    });
                    section.props_end = line_stop;
                }
                i = end + 1;
            }
        }
    }
    out
}

/// The place after this line's newline.
fn line_end(b: &[u8], mut i: usize) -> usize {
    while i < b.len() && b[i] != b'\n' {
        i += 1;
    }
    (i + 1).min(b.len())
}

/// The end of "name = value", which can run over many lines inside brackets.
fn value_end(b: &[u8], mut i: usize) -> usize {
    let mut depth = 0i32;
    while i < b.len() {
        match b[i] {
            b'"' => {
                i = skip_string(b, i);
                continue;
            }
            b'(' | b'[' | b'{' => depth += 1,
            b')' | b']' | b'}' => depth -= 1,
            b'\n' if depth <= 0 => return i,
            _ => {}
        }
        i += 1;
    }
    b.len()
}

fn header(text: &str, start: usize) -> (usize, String, Vec<(String, String)>) {
    let b = text.as_bytes();
    let mut i = start + 1;
    let word = |mut i: usize| {
        while i < b.len() && !b" =]\n".contains(&b[i]) {
            i += 1;
        }
        i
    };
    let end = word(i);
    let tag = text[i..end].to_string();
    i = end;
    let mut attrs = vec![];
    while i < b.len() && b[i] != b']' {
        if b[i] == b' ' || b[i] == b'\n' {
            i += 1;
            continue;
        }
        let name_end = word(i);
        let name = text[i..name_end].to_string();
        i = name_end;
        if i >= b.len() || b[i] != b'=' {
            i += 1;
            continue;
        }
        i += 1;
        let from = i;
        let mut depth = 0;
        while i < b.len() {
            match b[i] {
                b'"' => {
                    i = skip_string(b, i);
                    continue;
                }
                b'(' | b'[' | b'{' => depth += 1,
                b']' if depth == 0 => break,
                b')' | b']' | b'}' => depth -= 1,
                b' ' if depth == 0 => break,
                _ => {}
            }
            i += 1;
        }
        let raw = &text[from..i.min(b.len())];
        attrs.push((name, if raw.starts_with('"') { unquote(raw) } else { raw.to_string() }));
    }
    ((i + 1).min(b.len()), tag, attrs)
}

// ------------------------------------------------------------------ words

/// `"He said \"no\""` to `He said "no"`.
pub fn unquote(raw: &str) -> String {
    let inner = raw.trim_start_matches('&').trim_start_matches('^');
    let inner = inner.strip_prefix('"').unwrap_or(inner);
    let inner = inner.strip_suffix('"').unwrap_or(inner);
    let mut out = String::with_capacity(inner.len());
    let mut chars = inner.chars();
    while let Some(c) = chars.next() {
        if c != '\\' {
            out.push(c);
            continue;
        }
        match chars.next() {
            Some('n') => out.push('\n'),
            Some('t') => out.push('\t'),
            Some('r') => out.push('\r'),
            Some('u') => {
                let code: String = chars.by_ref().take(4).collect();
                if let Some(c) = u32::from_str_radix(&code, 16).ok().and_then(char::from_u32) {
                    out.push(c);
                }
            }
            Some(c) => out.push(c),
            None => {}
        }
    }
    out
}

/// The way Godot writes a string itself: only \ and " need a backslash.
pub fn quote(s: &str) -> String {
    format!("\"{}\"", s.replace('\\', "\\\\").replace('"', "\\\""))
}

pub fn quote_list(items: &[String]) -> String {
    format!("PackedStringArray({})", items.iter().map(|s| quote(s)).collect::<Vec<_>>().join(", "))
}

/// Every string directly inside a piece of text.
pub fn strings_in(text: &str) -> Vec<String> {
    let b = text.as_bytes();
    let mut out = vec![];
    let mut i = 0;
    while i < b.len() {
        if b[i] == b'"' {
            let end = skip_string(b, i);
            out.push(unquote(&text[i..end]));
            i = end;
        } else {
            i += 1;
        }
    }
    out
}

/// Every PackedStringArray in a value: its place, and what's in it. `more` in
/// the bunker's talks holds several.
pub fn lists_in(text: &str, span: &Range<usize>) -> Vec<(Range<usize>, Vec<String>)> {
    const START: &str = "PackedStringArray(";
    let b = text.as_bytes();
    let mut out = vec![];
    let mut i = span.start;
    while i < span.end {
        if b[i] == b'"' {
            i = skip_string(b, i);
        } else if text[i..].starts_with(START) {
            let from = i;
            i += START.len();
            while i < span.end && b[i] != b')' {
                i = if b[i] == b'"' { skip_string(b, i) } else { i + 1 };
            }
            i = (i + 1).min(span.end);
            out.push((from..i, strings_in(&text[from..i])));
        } else {
            i += 1;
            while !text.is_char_boundary(i) {
                i += 1;
            }
        }
    }
    out
}

/// "Vector2(80, -40)" to (80, -40).
pub fn vector2(raw: &str) -> Option<(f32, f32)> {
    let inner = raw.trim().strip_prefix("Vector2(")?.strip_suffix(')')?;
    let (x, y) = inner.split_once(',')?;
    Some((x.trim().parse().ok()?, y.trim().parse().ok()?))
}

/// Puts several pieces in at once. The places are from before the change and
/// must not overlap.
pub fn splice(text: &str, mut edits: Vec<(Range<usize>, String)>) -> String {
    edits.sort_by_key(|(r, _)| (r.start, r.end));
    let mut out = String::with_capacity(text.len());
    let mut at = 0;
    for (range, new) in edits {
        debug_assert!(range.start >= at);
        out.push_str(&text[at..range.start]);
        out.push_str(&new);
        at = range.end;
    }
    out.push_str(&text[at..]);
    out
}

/// Sets, adds or (with None) takes out one property of a section.
pub fn set_prop(text: &str, section: &Section, name: &str, value: Option<&str>) -> String {
    match (section.prop(name), value) {
        (Some(p), Some(v)) => splice(text, vec![(p.span.clone(), v.to_string())]),
        (Some(p), None) => splice(text, vec![(p.line.clone(), String::new())]),
        (None, Some(v)) => {
            // Never between a list's lines, and never without a newline before it.
            let lead = if text[..section.props_end].ends_with('\n') { "" } else { "\n" };
            splice(text, vec![(section.props_end..section.props_end, format!("{lead}{name} = {v}\n"))])
        }
        (None, None) => text.to_string(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const SCENE: &str = r#"[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://a.gd" id="scene"]

[node name="Talk" type="Node2D" parent="Stage/Story" groups=["a", "b"]]
position = Vector2(80, -40)
script = ExtResource("scene")
lines = PackedStringArray("RENJI: She said \"no [really]\".", "@wait 1")
more = Array[PackedStringArray]([PackedStringArray("A: 1)"), PackedStringArray("B: é", "C: 3")])

[node name="Other" type="Node2D" parent="."]
body = "Two
lines"
"#;

    #[test]
    fn reads_nodes_and_values() {
        let s = parse(SCENE);
        assert_eq!(s.len(), 4);
        assert_eq!(s[2].attr("name"), Some("Talk"));
        assert_eq!(s[2].attr("parent"), Some("Stage/Story"));
        let lines = lists_in(SCENE, &s[2].prop("lines").unwrap().span);
        assert_eq!(lines[0].1, ["RENJI: She said \"no [really]\".", "@wait 1"]);
        let more = lists_in(SCENE, &s[2].prop("more").unwrap().span);
        assert_eq!(more.len(), 2);
        assert_eq!(more[1].1, ["B: é", "C: 3"]);
        assert_eq!(unquote(&SCENE[s[3].prop("body").unwrap().span.clone()]), "Two\nlines");
        assert_eq!(vector2(&SCENE[s[2].prop("position").unwrap().span.clone()]), Some((80.0, -40.0)));
    }

    #[test]
    fn writes_back_what_it_read() {
        let s = parse(SCENE);
        let p = s[2].prop("lines").unwrap();
        let (span, items) = lists_in(SCENE, &p.span).remove(0);
        assert_eq!(splice(SCENE, vec![(span, quote_list(&items))]), SCENE);
    }

    #[test]
    fn adds_and_removes_a_property() {
        let s = parse(SCENE);
        let with = set_prop(SCENE, &s[2], "freeze", Some("true"));
        assert!(with.contains("\"C: 3\")])\nfreeze = true\n\n[node name=\"Other\""));
        let again = parse(&with);
        assert_eq!(set_prop(&with, &again[2], "freeze", None), SCENE);
    }
}
