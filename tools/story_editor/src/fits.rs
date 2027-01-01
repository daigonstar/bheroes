//! Does a line fit the caption box? The same sum as StoryCaption.fits() in the
//! game: Barlow Condensed at size 15, 374 pixels wide, two lines.
//! Godot shapes text a hair differently, so this keeps one pixel in hand.

pub const BOX_WIDTH: f32 = 373.0;
const SIZE: f32 = 15.0;

pub struct Ruler {
    widths: Vec<f32>,
    other: f32,
    font: Option<Vec<u8>>,
}

impl Ruler {
    pub fn new(font: Option<Vec<u8>>) -> Self {
        let mut r = Ruler { widths: vec![], other: 6.0, font };
        if let Some(face) = r.font.as_deref().and_then(|d| ttf_parser::Face::parse(d, 0).ok()) {
            let scale = SIZE / face.units_per_em() as f32;
            r.widths = (0u32..0x250)
                .map(|c| {
                    char::from_u32(c)
                        .and_then(|c| face.glyph_index(c))
                        .and_then(|g| face.glyph_hor_advance(g))
                        .map_or(6.0, |a| a as f32 * scale)
                })
                .collect();
        }
        r
    }

    fn char(&self, c: char) -> f32 {
        if let Some(w) = self.widths.get(c as usize) {
            return *w;
        }
        // Dashes, curly quotes and the like.
        let face = self.font.as_deref().and_then(|d| ttf_parser::Face::parse(d, 0).ok());
        face.and_then(|f| {
            let a = f.glyph_hor_advance(f.glyph_index(c)?)?;
            Some(a as f32 * SIZE / f.units_per_em() as f32)
        })
        .unwrap_or(self.other)
    }

    pub fn width(&self, text: &str) -> f32 {
        text.chars().map(|c| self.char(c)).sum()
    }

    /// The words as the box breaks them into lines.
    pub fn wrap(&self, text: &str) -> Vec<String> {
        let mut out = vec![];
        for part in text.split('\n') {
            let mut line = String::new();
            let mut wide = 0.0;
            for word in part.split_inclusive([' ', '-', '—', '–', '/']) {
                let bare = self.width(word.trim_end());
                if wide + bare > BOX_WIDTH && !line.is_empty() {
                    out.push(std::mem::take(&mut line).trim_end().to_string());
                    wide = 0.0;
                }
                line += word;
                wide += self.width(word);
            }
            out.push(line);
        }
        out
    }

    pub fn fits(&self, text: &str) -> bool {
        self.wrap(text.trim()).len() <= 2
    }
}
