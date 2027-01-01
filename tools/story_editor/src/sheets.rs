//! Character pictures: anims.json and sheet.png, the way scripts/heroes/sprite_sheet.gd reads them.

use std::cell::RefCell;
use std::collections::{BTreeMap, HashMap};
use std::path::{Path, PathBuf};
use std::rc::Rc;

pub struct Anim {
    pub frames: usize,
    pub fps: f32,
    pub looped: bool,
    row: usize,
    boxes: Vec<[f32; 6]>,
}

pub struct Sheet {
    pub anims: BTreeMap<String, Anim>,
    pub scale: f32,
    density: f32,
    cell: [f32; 2],
    anchor: [f32; 2],
    picture: PathBuf,
}

/// One picture of somebody. `offset` is from their feet, in game pixels.
#[derive(Clone)]
pub struct Frame {
    pub texture: egui::TextureHandle,
    pub offset: egui::Vec2,
    pub size: egui::Vec2,
}

type Loading = std::sync::mpsc::Receiver<Option<image::RgbaImage>>;
enum Picture {
    Loading(Loading),
    Ready(Rc<image::RgbaImage>),
    Missing,
}

pub struct Sheets {
    root: PathBuf,
    folders: BTreeMap<String, String>,
    sheets: RefCell<HashMap<String, Option<Rc<Sheet>>>>,
    pictures: RefCell<HashMap<String, Picture>>,
    frames: RefCell<HashMap<(String, String, usize), Frame>>,
    faces: RefCell<HashMap<String, Option<egui::TextureHandle>>>,
}

use eframe::egui;

impl Sheets {
    pub fn new(root: &Path, folders: BTreeMap<String, String>) -> Self {
        Sheets {
            root: root.into(),
            folders,
            sheets: Default::default(),
            pictures: Default::default(),
            frames: Default::default(),
            faces: Default::default(),
        }
    }

    pub fn sheet(&self, name: &str) -> Option<Rc<Sheet>> {
        if let Some(s) = self.sheets.borrow().get(name) {
            return s.clone();
        }
        let s = self.folders.get(name).and_then(|f| read_sheet(&self.root.join(f))).map(Rc::new);
        self.sheets.borrow_mut().insert(name.into(), s.clone());
        s
    }

    /// The sheet that has a move: the one worn at home first, like the game.
    pub fn with_anim(&self, name: &str, anim: &str) -> Option<(String, Rc<Sheet>)> {
        let home = format!("{name}_hub");
        for n in [home.as_str(), name, name.trim_end_matches("_hub")] {
            if let Some(s) = self.sheet(n).filter(|s| s.anims.contains_key(anim)) {
                return Some((n.to_string(), s));
            }
        }
        None
    }
    pub fn has_anim(&self, name: &str, anim: &str) -> bool {
        self.with_anim(name, anim).is_some()
    }
    pub fn anims_of(&self, name: &str) -> Vec<String> {
        let mut out: Vec<String> = vec![];
        for n in [name.to_string(), format!("{name}_hub"), name.trim_end_matches("_hub").to_string()] {
            if let Some(s) = self.sheet(&n) {
                out.extend(s.anims.keys().cloned());
            }
        }
        out.sort();
        out.dedup();
        out
    }

    fn picture(&self, name: &str, sheet: &Sheet, ctx: &egui::Context) -> Option<Rc<image::RgbaImage>> {
        let mut pictures = self.pictures.borrow_mut();
        let entry = pictures.entry(name.into()).or_insert_with(|| {
            let (send, receive) = std::sync::mpsc::channel();
            let path = sheet.picture.clone();
            let ctx = ctx.clone();
            std::thread::spawn(move || {
                let _ = send.send(image::open(path).ok().map(|i| i.to_rgba8()));
                ctx.request_repaint();
            });
            Picture::Loading(receive)
        });
        if let Picture::Loading(r) = entry {
            match r.try_recv() {
                Ok(Some(i)) => *entry = Picture::Ready(Rc::new(i)),
                Ok(None) | Err(std::sync::mpsc::TryRecvError::Disconnected) => *entry = Picture::Missing,
                Err(_) => {}
            }
        }
        match entry {
            Picture::Ready(i) => Some(i.clone()),
            _ => None,
        }
    }

    /// The picture for a moment of a move. None while it's still loading.
    pub fn frame(&self, name: &str, anim: &str, age: f32, ctx: &egui::Context) -> Option<Frame> {
        let (name, sheet, anim) = match self.with_anim(name, anim) {
            Some((n, s)) => (n, s, anim.to_string()),
            None => {
                // The game stands still when it doesn't know a move.
                let (n, s) = self.with_anim(name, "idle").or_else(|| self.sheet(name).map(|s| (name.to_string(), s)))?;
                let first = if s.anims.contains_key("idle") { "idle".into() } else { s.anims.keys().next()?.clone() };
                (n, s, first)
            }
        };
        let a = &sheet.anims[&anim];
        let n = (age.max(0.0) * a.fps) as usize;
        let i = if a.looped { n % a.frames.max(1) } else { n.min(a.frames.saturating_sub(1)) };
        let key = (name.clone(), anim, i);
        if let Some(f) = self.frames.borrow().get(&key) {
            return Some(f.clone());
        }
        let whole = self.picture(&name, &sheet, ctx)?;
        let [x, y, w, h, left, top] =
            a.boxes.get(i).copied().unwrap_or([i as f32 * sheet.cell[0], a.row as f32 * sheet.cell[1], sheet.cell[0], sheet.cell[1], 0.0, 0.0]);
        let cut = crop(&whole, x * sheet.density, y * sheet.density, w * sheet.density, h * sheet.density);
        let look = if sheet.density > 1.0 { egui::TextureOptions::LINEAR } else { egui::TextureOptions::NEAREST };
        let f = Frame {
            texture: ctx.load_texture(format!("{}/{}/{i}", key.0, key.1), to_egui(&cut), look),
            offset: egui::vec2(left - sheet.anchor[0], top - sheet.anchor[1]) * sheet.scale,
            size: egui::vec2(w, h) * sheet.scale,
        };
        self.frames.borrow_mut().insert(key, f.clone());
        Some(f)
    }

    /// A speaker's face, cut from the sheet the way the game does it.
    pub fn face(&self, who: &str, sheet_path: Option<&str>, ctx: &egui::Context) -> Option<egui::TextureHandle> {
        if let Some(f) = self.faces.borrow().get(who) {
            return f.clone();
        }
        let id = who.to_lowercase().replace(' ', "_").replace('.', "");
        for p in [format!("assets/ui/portraits_talk/{id}.png"), format!("assets/ui/portraits_hud/{id}_normal.png")] {
            if let Ok(i) = image::open(self.root.join(p)) {
                let t = ctx.load_texture(format!("face {who}"), to_egui(&i.to_rgba8()), egui::TextureOptions::LINEAR);
                self.faces.borrow_mut().insert(who.into(), Some(t.clone()));
                return Some(t);
            }
        }
        let name = sheet_path.and_then(|p| p.rsplit('/').next()).unwrap_or("").to_string();
        let Some(sheet) = self.sheet(&name) else {
            self.faces.borrow_mut().insert(who.into(), None);
            return None;
        };
        let whole = self.picture(&name, &sheet, ctx)?;
        let anim = sheet.anims.get("idle").or(sheet.anims.values().next())?;
        let [x, y, w, h, ..] =
            anim.boxes.first().copied().unwrap_or([0.0, anim.row as f32 * sheet.cell[1], sheet.cell[0], sheet.cell[1], 0.0, 0.0]);
        let d = sheet.density;
        let body = crop(&whole, x * d, y * d, w * d, h * d);
        let face = head(&body).map(|f| ctx.load_texture(format!("face {who}"), to_egui(&f), egui::TextureOptions::LINEAR));
        self.faces.borrow_mut().insert(who.into(), face.clone());
        face
    }
}

fn read_sheet(folder: &Path) -> Option<Sheet> {
    let meta: serde_json::Value = serde_json::from_str(&std::fs::read_to_string(folder.join("anims.json")).ok()?).ok()?;
    let num = |k: &str, or: f32| meta.get(k).and_then(|v| v.as_f64()).map_or(or, |v| v as f32);
    let mut anims = BTreeMap::new();
    for (name, a) in meta.get("animations")?.as_object()? {
        let n = |k: &str| a.get(k).and_then(|v| v.as_f64()).unwrap_or(0.0);
        let boxes = a
            .get("boxes")
            .and_then(|b| b.as_array())
            .map(|b| {
                b.iter()
                    .map(|v| std::array::from_fn(|i| v.get(i).and_then(|x| x.as_f64()).unwrap_or(0.0) as f32))
                    .collect()
            })
            .unwrap_or_default();
        anims.insert(
            name.clone(),
            Anim { frames: n("frames") as usize, fps: n("fps") as f32, looped: a.get("loop").and_then(|v| v.as_bool()).unwrap_or(false), row: n("row") as usize, boxes },
        );
    }
    Some(Sheet {
        anims,
        scale: num("scale", 1.0),
        density: num("density", 1.0).max(1.0),
        cell: [num("cell_w", 64.0), num("cell_h", 64.0)],
        anchor: [num("anchor_x", 32.0), num("anchor_y", 64.0)],
        picture: folder.join(meta.get("sheet")?.as_str()?),
    })
}

fn crop(i: &image::RgbaImage, x: f32, y: f32, w: f32, h: f32) -> image::RgbaImage {
    let (iw, ih) = i.dimensions();
    let (x, y) = ((x as u32).min(iw.saturating_sub(1)), (y as u32).min(ih.saturating_sub(1)));
    image::imageops::crop_imm(i, x, y, (w as u32).clamp(1, iw - x), (h as u32).clamp(1, ih - y)).to_image()
}

pub fn to_egui(i: &image::RgbaImage) -> egui::ColorImage {
    egui::ColorImage::from_rgba_unmultiplied([i.width() as usize, i.height() as usize], i.as_raw())
}

/// A square around the head: the top third, centred where the most is drawn.
fn head(body: &image::RgbaImage) -> Option<image::RgbaImage> {
    let used = body.enumerate_pixels().filter(|(_, _, p)| p[3] > 0).fold(None, |r: Option<[u32; 4]>, (x, y, _)| {
        Some(r.map_or([x, y, x, y], |[a, b, c, d]| [a.min(x), b.min(y), c.max(x), d.max(y)]))
    })?;
    let side = (((used[3] - used[1] + 1) as f32) * 0.36) as u32;
    let (mut middle, mut count) = (0.0f64, 0.0f64);
    for y in (used[1]..used[1] + side).step_by(2) {
        for x in (used[0]..=used[2]).step_by(2) {
            if body.get_pixel_checked(x, y).is_some_and(|p| p[3] > 127) {
                middle += x as f64;
                count += 1.0;
            }
        }
    }
    let left = middle / count.max(1.0) - side as f64 / 2.0;
    let mut out = image::RgbaImage::new(side.max(1), side.max(1));
    image::imageops::overlay(&mut out, body, -(left as i64), side as i64 / 14 - used[1] as i64);
    Some(out)
}
