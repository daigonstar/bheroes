//! The stage and the timeline: drag people about, scrub, play.

use crate::app::{App, Drag};
use crate::line::{self, Body, Direction, Entry, number};
use crate::play::{Said, Spot};
use crate::project::Address;
use crate::widgets::*;
use eframe::egui::{self, Align2, Color32, CursorIcon, FontId, Key, Pos2, Rect, RichText, Sense, Stroke, StrokeKind, Ui, Vec2, pos2, vec2};

const FULL: Rect = Rect { min: Pos2 { x: 0.0, y: 0.0 }, max: Pos2 { x: 1.0, y: 1.0 } };
/// One picture of a video at 30 a second.
const FRAME: f32 = 1.0 / 30.0;

/// Which words of a direction say where, if any.
fn place_args(verb: &str) -> Option<(usize, Option<usize>)> {
    match verb {
        "cast" => Some((2, Some(3))),
        "walk" => Some((1, None)),
        "drop" | "leap" | "fly" => Some((1, Some(2))),
        _ => None,
    }
}
/// Which word is how long, if any.
fn length_arg(verb: &str) -> Option<usize> {
    match verb {
        "leap" | "fly" => Some(3),
        "camera" => Some(2),
        "fade" | "shake" => Some(1),
        "wait" => Some(0),
        _ => None,
    }
}

impl App {
    fn direction(&self, n: usize) -> Option<&Direction> {
        match &self.open.as_ref()?.entries.get(n)?.body {
            Body::Direction(d) => Some(d),
            _ => None,
        }
    }

    /// Changes one entry of the open list.
    fn edit_entry(&mut self, n: usize, what: egui::Id, f: impl FnOnce(&mut Entry)) {
        let Some(o) = &self.open else { return };
        let (mut entries, at) = (o.entries.clone(), o.at.clone());
        if let Some(e) = entries.get_mut(n) {
            f(e);
            self.change_list(&at, &entries, what);
            self.refresh_open();
        }
    }
    fn edit_direction(&mut self, n: usize, what: egui::Id, f: impl FnOnce(&mut Direction)) {
        self.edit_entry(n, what, |e| {
            if let Body::Direction(d) = &mut e.body {
                f(d);
            }
        });
    }

    /// Changes where a step puts something, without losing the moment that is on
    /// show. Only a move that is still going on is shown where it ends.
    fn edit_place(&mut self, n: usize, what: egui::Id, f: impl FnOnce(&mut Direction)) {
        let Some(o) = &self.open else { return };
        let moving = o.plan.steps.get(n).is_none_or(|s| self.time < s.end);
        let on = o.plan.steps.iter().rposition(|s| !s.skipped && s.start <= self.time + 0.002);
        let since = on.map_or(0.0, |on| self.time - o.plan.steps[on].start);
        self.edit_direction(n, what, f);
        if moving {
            self.show_entry(n);
        } else if let (Some(on), Some(o)) = (on, &self.open) {
            self.time = o.plan.steps.get(on).map_or(self.time, |s| s.start + since).min(o.plan.length);
            self.sel_entry = Some(n);
        }
        self.reveal = true;
    }

    /// Selects a step. If it is still going on, goes to where it ends.
    fn go_to_end(&mut self, n: usize) {
        if self.open.as_ref().and_then(|o| o.plan.steps.get(n)).is_some_and(|s| self.time < s.end) {
            self.show_entry(n);
        }
        self.sel_entry = Some(n);
        self.reveal = true;
    }

    /// Puts a new entry after the one that is on now, and selects it.
    pub fn insert_now(&mut self, e: Entry, what: egui::Id) -> usize {
        let Some(o) = &self.open else { return 0 };
        let (mut entries, at) = (o.entries.clone(), o.at.clone());
        let n = self.now().map_or(0, |n| n + 1).min(entries.len());
        entries.insert(n, e);
        self.change_list(&at, &entries, what);
        self.refresh_open();
        self.show_entry(n);
        self.reveal = true;
        n
    }

    /// The entry the playhead is on.
    pub fn now(&self) -> Option<usize> {
        let o = self.open.as_ref()?;
        let fits = |n: &usize| o.plan.steps.get(*n).is_some_and(|s| s.start <= self.time + 0.002 && self.time <= s.end + 0.06);
        self.sel_entry.filter(fits).or_else(|| o.plan.steps.iter().rposition(|s| !s.skipped && s.start <= self.time + 0.002))
    }

    /// The direction that decided where somebody is standing now.
    fn placed_by(&self, who: &str) -> Option<usize> {
        let (o, now) = (self.open.as_ref()?, self.now()?);
        (0..=now).rev().find(|&n| !o.plan.steps[n].skipped && self.direction(n).is_some_and(|d| d.arg(0) == who && place_args(&d.verb).is_some()))
    }
    fn camera_by(&self) -> Option<usize> {
        let (o, now) = (self.open.as_ref()?, self.now()?);
        let last = (0..=now).rev().find(|&n| !o.plan.steps[n].skipped && self.direction(n).is_some_and(|d| d.verb == "camera" || d.verb == "follow"))?;
        self.direction(last).filter(|d| d.verb == "camera" && d.arg(0) != "hero").map(|_| last)
    }

    // -------------------------------------------------------------------- keys

    pub fn stage_keys(&mut self, ctx: &egui::Context) {
        if self.open.is_none() {
            return;
        }
        let hit = |k: Key| ctx.input_mut(|i| i.consume_key(egui::Modifiers::NONE, k));
        let count = self.open.as_ref().unwrap().entries.len();
        if hit(Key::Space) {
            self.play_or_stop();
        }
        let frames = i32::from(hit(Key::Period)) - i32::from(hit(Key::Comma));
        if frames != 0 {
            self.step_frames(frames);
        }
        let steps = i64::from(hit(Key::PageDown)) - i64::from(hit(Key::PageUp));
        if steps != 0 {
            self.step_entries(steps, count);
        }
        if hit(Key::Delete) {
            if let Some(n) = self.sel_entry {
                self.remove_entry(n);
            }
        }
        for (key, x, y) in [(Key::ArrowLeft, -1.0, 0.0), (Key::ArrowRight, 1.0, 0.0), (Key::ArrowUp, 0.0, -1.0), (Key::ArrowDown, 0.0, 1.0)] {
            for (m, by) in [(egui::Modifiers::NONE, 1.0), (egui::Modifiers::SHIFT, 10.0)] {
                if ctx.input_mut(|i| i.consume_key(m, key)) {
                    self.nudge(x * by, y * by);
                }
            }
        }
    }

    pub fn play_or_stop(&mut self) {
        let Some(o) = &self.open else { return };
        self.playing = !self.playing;
        if self.playing && self.time >= o.plan.length - 0.01 {
            self.time = 0.0;
        }
    }
    fn step_frames(&mut self, by: i32) {
        let Some(o) = &self.open else { return };
        self.playing = false;
        self.time = ((self.time / FRAME).round() + by as f32).max(0.0) * FRAME;
        self.time = self.time.min(o.plan.length);
        self.sel_entry = None;
        self.sel_entry = self.now();
        self.reveal = true;
    }
    fn step_entries(&mut self, by: i64, count: usize) {
        if count == 0 {
            return;
        }
        let now = self.now().map_or(-1, |n| n as i64);
        self.show_entry((now + by).clamp(0, count as i64 - 1) as usize);
        self.reveal = true;
    }
    pub fn remove_entry(&mut self, n: usize) {
        let Some(o) = &self.open else { return };
        let (mut entries, at) = (o.entries.clone(), o.at.clone());
        if n < entries.len() {
            entries.remove(n);
            self.end_change();
            self.change_list(&at, &entries, egui::Id::unique("remove"));
            self.refresh_open();
            if entries.is_empty() {
                self.sel_entry = None;
            } else {
                self.show_entry(n.min(entries.len() - 1));
            }
        }
    }

    fn nudge(&mut self, x: f32, y: f32) {
        let Some(n) = self.sel_entry else { return };
        let Some(d) = self.direction(n) else { return };
        let what = egui::Id::unique(("nudge", n));
        match (d.verb.as_str(), place_args(&d.verb)) {
            (_, Some((ax, ay))) => self.edit_place(n, what, |d| {
                d.set(ax, number(d.num(ax, 0.0) + x));
                if let Some(ay) = ay.filter(|_| y != 0.0) {
                    d.set(ay, number(d.num(ay, 0.0) + y));
                }
            }),
            ("camera", _) if d.arg(0) != "hero" => self.edit_place(n, what, |d| {
                d.set(0, number(d.num(0, 0.0) + x));
                d.set(1, number(d.num(1, 0.0) + y));
            }),
            ("hero", _) => self.edit_place(n, what, |d| d.set(0, number(d.num(0, 0.0) + x))),
            _ => {}
        }
    }

    /// Onto a floor if there's one just by, so feet don't hover. Places are from the node.
    fn snap(&self, at: Spot, off: bool) -> Spot {
        let at = (at.0.round(), at.1.round());
        let Some(o) = self.open.as_ref().filter(|_| !off) else { return at };
        let floor = o
            .solids
            .iter()
            .filter(|s| (s.x - o.node.0..=s.x + s.w - o.node.0).contains(&at.0))
            .map(|s| s.y - o.node.1)
            .chain((o.solids.is_empty()).then_some(0.0))
            .min_by(|a, b| (a - at.1).abs().total_cmp(&(b - at.1).abs()));
        match floor {
            Some(y) if (y - at.1).abs() <= 12.0 => (at.0, y),
            _ => at,
        }
    }

    // ------------------------------------------------------------------- stage

    /// What the camera really shows the middle of. A stage has edges, and the
    /// pictures taken in the game know where they are.
    fn camera_middle(&self, look: Spot) -> Spot {
        let plain = (look.0, look.1 - 40.0);
        let away = |p: &crate::godot::Picture| (p.asked.0 - look.0).hypot(p.asked.1 - look.1);
        let near = self.shown_pictures().iter().min_by(|a, b| away(a).total_cmp(&away(b)));
        match near {
            Some(p) => {
                let k = (1.0 - away(p) / 200.0).max(0.0);
                (plain.0 + (p.middle.0 - p.asked.0) * k, plain.1 + (p.middle.1 - p.asked.1 + 40.0) * k)
            }
            None => plain,
        }
    }

    fn shown_pictures(&self) -> &[crate::godot::Picture] {
        let folder = self.spot().map(|s| crate::godot::picture_folder(&self.dirs.cache, &s));
        folder.and_then(|f| self.pictures.get(&f)).map_or(&[], |v| v.as_slice())
    }

    pub fn stage(&mut self, ui: &mut Ui, height: f32) {
        // Pictures from last time.
        if let Some(f) = self.spot().map(|s| crate::godot::picture_folder(&self.dirs.cache, &s)) {
            if !self.pictures.contains_key(&f) {
                let got = crate::godot::load_pictures(&f, ui.ctx());
                self.pictures.insert(f, got);
            }
        }
        if self.playing {
            let dt = ui.input(|i| i.stable_dt).min(0.1);
            self.time += dt;
            let length = self.open.as_ref().map_or(0.0, |o| o.plan.length);
            if self.time >= length {
                self.time = length;
                self.playing = false;
            }
            self.sel_entry = None;
            let now = self.now();
            self.reveal = true;
            self.sel_entry = now;
            ui.ctx().request_repaint();
        }
        let (rect, response) = ui.allocate_exact_size(vec2(ui.available_width(), height.max(120.0)), Sense::click_and_drag());
        let Some(o) = &self.open else { return };
        let Some(p) = &self.project else { return };
        let m = o.plan.at(self.time);
        let middle = self.camera_middle(m.camera);

        // How the stage maps to the window.
        if self.fit_view && !self.through_camera {
            let mut all = Rect::from_center_size(pos2(middle.0, middle.1), vec2(640.0, 360.0));
            for i in 0..=20 {
                for a in o.plan.at(o.plan.length * i as f32 / 20.0).actors {
                    all.extend_with(pos2(a.at.0, a.at.1.max(-600.0) + 20.0));
                    all.extend_with(pos2(a.at.0, a.at.1.max(-600.0) - 90.0));
                }
            }
            all = all.expand(30.0);
            self.zoom = (rect.width() / all.width()).min(rect.height() / all.height()).clamp(0.1, 4.0);
            self.middle = (all.center().x, all.center().y);
            self.fit_view = false;
        }
        let (z, mid) = if self.through_camera { ((rect.width() / 640.0).min(rect.height() / 360.0), middle) } else { (self.zoom, self.middle) };
        let to_screen = |x: f32, y: f32| rect.center() + vec2(x - mid.0, y - mid.1) * z;
        let to_stage = |at: Pos2| ((at.x - rect.center().x) / z + mid.0, (at.y - rect.center().y) / z + mid.1);
        let screen = Rect::from_center_size(to_screen(middle.0, middle.1), vec2(640.0, 360.0) * z);
        let clip = if self.through_camera { screen.intersect(rect) } else { rect };
        let painter = ui.painter_at(clip);
        ui.painter_at(rect).rect_filled(rect, 4.0, Color32::from_rgb(10, 9, 15));

        // The place itself.
        let pictures = self.shown_pictures();
        if pictures.is_empty() {
            painter.rect_filled(clip, 0.0, Color32::from_rgb(26, 24, 38));
            let step = 40.0 * z;
            if step > 9.0 {
                let mut x = to_screen((to_stage(clip.min).0 / 40.0).floor() * 40.0, 0.0).x;
                while x < clip.right() {
                    painter.vline(x, clip.y_range(), Stroke::new(1.0, Color32::from_white_alpha(7)));
                    x += step;
                }
            }
        } else {
            let mut order: Vec<_> = pictures.iter().collect();
            let away = |p: &crate::godot::Picture| (p.middle.0 - mid.0).hypot(p.middle.1 - mid.1);
            order.sort_by(|a, b| away(b).total_cmp(&away(a)));
            for pic in order {
                let r = Rect::from_center_size(to_screen(pic.middle.0, pic.middle.1), vec2(640.0, 360.0) * z);
                if r.intersects(clip) {
                    painter.image(pic.texture.id(), r, FULL, Color32::WHITE);
                }
            }
        }
        let bare = pictures.is_empty();
        for s in &o.solids {
            let r = Rect::from_min_size(to_screen(s.x - o.node.0, s.y - o.node.1), vec2(s.w, s.h) * z);
            if !r.intersects(clip) {
                continue;
            }
            if bare {
                painter.rect_filled(r, 0.0, if s.one_way { Color32::from_rgb(92, 72, 62) } else { Color32::from_rgb(52, 47, 70) });
                painter.hline(r.x_range(), r.top(), Stroke::new(2.0, Color32::from_rgb(190, 120, 70)));
            } else if !self.through_camera {
                painter.hline(r.x_range(), r.top(), Stroke::new(1.5, Color32::from_rgba_unmultiplied(255, 150, 70, 110)));
            }
        }
        if o.solids.is_empty() && bare {
            painter.hline(clip.x_range(), to_screen(0.0, 0.0).y, Stroke::new(2.0, Color32::from_rgb(190, 120, 70)));
        }

        // Everybody.
        let about = self.sel_entry.and_then(|n| self.direction(n)).map(|d| d.arg(0).to_string()).unwrap_or_default();
        let pointer = response.hover_pos();
        let mut hits: Vec<(String, Rect)> = vec![];
        let mut loading = false;
        let mut draw = |who: &str, sheet: &str, anim: &str, age: f32, at: Spot, left: bool, faint: bool| {
            let feet = to_screen(at.0, at.1);
            let anim = if anim == "talk_stand" && !self.sheets.has_anim(sheet, anim) { "talk" } else { anim };
            let mut body = Rect::from_min_max(feet - vec2(13.0, 72.0) * z, feet + vec2(13.0, 0.0) * z);
            match self.sheets.frame(sheet, anim, age, ui.ctx()) {
                Some(f) => {
                    let x = if left { -f.offset.x - f.size.x } else { f.offset.x };
                    let r = Rect::from_min_size(feet + vec2(x, f.offset.y) * z, f.size * z);
                    let uv = if left { Rect::from_min_max(pos2(1.0, 0.0), pos2(0.0, 1.0)) } else { FULL };
                    painter.image(f.texture.id(), r, uv, if faint { Color32::from_white_alpha(90) } else { Color32::WHITE });
                    body = r.intersect(Rect::from_min_max(feet - vec2(40.0, 100.0) * z, feet + vec2(40.0, 10.0) * z));
                }
                None => {
                    loading |= p.sheets.contains_key(sheet);
                    painter.rect_filled(body, 4.0, color_of(p, who).gamma_multiply(0.4));
                }
            }
            let over = pointer.is_some_and(|at| body.expand(3.0).contains(at));
            if over || who == about || !self.through_camera {
                let color = if who == about { ACCENT } else { color_of(p, who) };
                painter.circle_filled(feet, 3.0, color);
                painter.text(feet + vec2(0.0, 4.0), Align2::CENTER_TOP, if faint { "the player" } else { who }, FontId::proportional(12.0), color);
            }
            if over || who == about {
                painter.rect_stroke(body.expand(2.0), 3.0, Stroke::new(1.5, if over { Color32::WHITE } else { ACCENT }), StrokeKind::Outside);
            }
            hits.push((who.to_string(), body.expand(4.0)));
        };
        if m.hero.seen {
            let sheet = if o.item.path.starts_with("scenes/hub") { "renji_hub" } else { "renji" };
            draw("\u{1}hero", sheet, "idle", self.time, (m.hero.x, 0.0), m.hero.left, true);
        }
        for a in &m.actors {
            draw(&a.who, &a.sheet, &a.anim, a.age, a.at, a.left, false);
        }
        if loading {
            ui.ctx().request_repaint();
        }

        // Where the step takes them.
        if let Some(d) = self.sel_entry.and_then(|n| self.direction(n)) {
            if matches!(d.verb.as_str(), "walk" | "leap" | "fly" | "drop") {
                let s = o.plan.steps[self.sel_entry.unwrap()];
                let mut last: Option<Pos2> = None;
                for i in 0..=24 {
                    let t = (s.start + (s.end - s.start) * i as f32 / 24.0 + 0.0005).min(s.end);
                    if let Some(a) = o.plan.at(t).actors.iter().find(|a| a.who == d.arg(0)) {
                        let here = to_screen(a.at.0, a.at.1);
                        if let Some(from) = last {
                            painter.line_segment([from, here], Stroke::new(2.0, ACCENT.gamma_multiply(0.7)));
                        }
                        last = Some(here);
                    }
                }
            }
        }

        // The picture's own frame.
        if m.black > 0.0 {
            let most = if self.through_camera && self.playing { 1.0 } else { 0.6 };
            painter.rect_filled(screen, 0.0, Color32::from_black_alpha((m.black * most * 255.0) as u8));
        }
        if let Some(f) = &m.film {
            painter.rect_filled(screen, 0.0, Color32::from_black_alpha(230));
            painter.text(screen.center(), Align2::CENTER_CENTER, format!("🎞  The film \"{f}\" plays here"), FontId::proportional(18.0), Color32::WHITE);
        }
        if self.through_camera {
            for y in [screen.top(), screen.bottom() - 30.0 * z] {
                painter.rect_filled(Rect::from_min_size(pos2(screen.left(), y), vec2(640.0, 30.0) * z), 0.0, Color32::BLACK);
            }
        } else {
            painter.rect_stroke(screen, 0.0, Stroke::new(2.0, ACCENT), StrokeKind::Outside);
        }
        if let Some(s) = &m.said {
            caption(&painter, p, &self.sheets, &p.ruler, s, screen.min + vec2(96.0, 264.0) * z, z);
        }
        let tag = Rect::from_min_size(screen.left_top() - vec2(0.0, 20.0), vec2(84.0, 20.0));
        if !self.through_camera {
            painter.rect_filled(tag, 3.0, ACCENT);
            painter.text(tag.center(), Align2::CENTER_CENTER, "🎥 camera", FontId::proportional(12.0), Color32::BLACK);
        }
        if m.black > 0.5 && !self.playing {
            painter.text(screen.left_top() + vec2(8.0, if self.through_camera { 30.0 * z + 8.0 } else { 8.0 }), Align2::LEFT_TOP, "Black in the game here, before the fade in", FontId::proportional(12.0), LOOK);
        }
        if m.shake > 0.0 {
            painter.text(screen.right_top() + vec2(-8.0, 8.0), Align2::RIGHT_TOP, "〰 shake", FontId::proportional(12.0), LOOK);
        }
        if bare && self.spot().is_some() {
            let text = "Flat shapes stand in for the stage. Press \"Real stage\" for the real thing.";
            ui.painter_at(rect).text(rect.left_bottom() + vec2(8.0, -6.0), Align2::LEFT_BOTTOM, text, FontId::proportional(11.0), FAINT);
        }

        // The mouse.
        let on = |at: Pos2| hits.iter().rev().find(|(who, r)| who == &about && r.contains(at)).or(hits.iter().rev().find(|(_, r)| r.contains(at))).map(|(w, _)| w.clone());
        let on_camera = |at: Pos2| !self.through_camera && tag.expand(3.0).contains(at);
        if let Some(at) = pointer {
            if on(at).is_some() || on_camera(at) {
                ui.ctx().set_cursor_icon(if response.dragged() { CursorIcon::Grabbing } else { CursorIcon::Grab });
            }
        }
        let pressed = ui.input(|i| i.pointer.press_origin());
        let grabbed = pressed.map(|at| (on(at), on_camera(at)));
        let clicked = response.clicked().then(|| pointer.and_then(on)).flatten();
        let menu_at = response.secondary_clicked().then_some(pointer).flatten().map(|at| (to_stage(at), on(at)));
        let actors: Vec<(String, Spot)> = m.actors.iter().map(|a| (a.who.clone(), a.at)).collect();
        let (camera, hero_x) = (m.camera, m.hero.x);

        if response.drag_started_by(egui::PointerButton::Primary) {
            self.playing = false;
            self.end_change();
            match grabbed {
                Some((Some(who), _)) if who == "\u{1}hero" => match self.now().and_then(|now| (0..=now).rev().find(|&n| self.direction(n).is_some_and(|d| d.verb == "hero"))) {
                    Some(entry) => self.drag = Some(Drag::Hero { entry, from: hero_x }),
                    None => self.say("That's the player, who stands wherever they walked in. Use an actor: Hide the player, then Put on stage.", LOOK),
                },
                Some((Some(who), _)) => {
                    let from = actors.iter().find(|a| a.0 == who).map_or((0.0, 0.0), |a| a.1);
                    let entry = match self.placed_by(&who).filter(|_| !self.drag_moves) {
                        Some(n) => {
                            self.go_to_end(n);
                            n
                        }
                        None => self.insert_now(Entry::direction("walk", &[&who, &number(from.0)]), egui::Id::unique("drag")),
                    };
                    let from = self.open.as_ref().and_then(|o| o.plan.at(self.time).actors.into_iter().find(|a| a.who == who)).map_or(from, |a| a.at);
                    self.reveal = true;
                    self.drag = Some(Drag::Actor { entry, from });
                }
                Some((None, true)) => {
                    let entry = match self.camera_by().filter(|_| !self.drag_moves) {
                        Some(n) => {
                            self.go_to_end(n);
                            n
                        }
                        None => self.insert_now(Entry::direction("camera", &[&number(camera.0), &number(camera.1), "1"]), egui::Id::unique("drag")),
                    };
                    self.drag = Some(Drag::Camera { entry, from: camera });
                }
                _ if !self.through_camera => self.drag = Some(Drag::Pan),
                _ => {}
            }
        } else if response.drag_started() {
            self.drag = (!self.through_camera).then_some(Drag::Pan);
        }
        if response.dragged() {
            let by = response.total_drag_delta().unwrap_or(Vec2::ZERO) / z;
            let free = ui.input(|i| i.modifiers.shift);
            match self.drag.clone() {
                Some(Drag::Actor { entry, from }) => {
                    let to = self.snap((from.0 + by.x, from.1 + by.y), free);
                    let fresh = self.drag_moves;
                    self.edit_place(entry, egui::Id::unique("drag"), |d| {
                        // A new move is a walk on the level, and a jump or a flight otherwise.
                        if fresh && matches!(d.verb.as_str(), "walk" | "leap" | "fly") {
                            let flies = matches!(d.arg(0), "VOLT" | "ASTRELLA");
                            let who = d.arg(0).to_string();
                            let far = (to.0 - from.0).hypot(to.1 - from.1);
                            *d = if (to.1 - from.1).abs() < 1.0 {
                                Direction::new("walk", &[&who, "0"])
                            } else if flies {
                                Direction::new("fly", &[&who, "0", "0", &number((far / 200.0).clamp(0.4, 2.0))])
                            } else {
                                Direction::new("leap", &[&who, "0", "0", &number((far / 300.0).clamp(0.4, 1.2))])
                            };
                        }
                        if let Some((x, y)) = place_args(&d.verb) {
                            d.set(x, number(to.0));
                            if let Some(y) = y.filter(|&y| to.1 != 0.0 || d.args.len() > y) {
                                d.set(y, number(to.1));
                            }
                        }
                    });
                }
                Some(Drag::Hero { entry, from }) => {
                    self.edit_place(entry, egui::Id::unique("drag"), |d| d.set(0, number((from + by.x).round())));
                }
                Some(Drag::Camera { entry, from }) => {
                    self.edit_place(entry, egui::Id::unique("drag"), |d| {
                        d.set(0, number((from.0 + by.x).round()));
                        d.set(1, number((from.1 + by.y).round()));
                    });
                }
                Some(Drag::Pan) => {
                    let d = response.drag_delta() / z;
                    self.middle = (self.middle.0 - d.x, self.middle.1 - d.y);
                }
                _ => {}
            }
        }
        if response.drag_stopped() {
            self.drag = None;
            self.end_change();
        }
        if let Some(n) = clicked.and_then(|who| self.placed_by(&who)) {
            self.go_to_end(n);
        }
        if response.hovered() && !self.through_camera {
            let scroll = ui.input(|i| i.smooth_scroll_delta().y + (i.zoom_delta() - 1.0) * 400.0);
            if scroll != 0.0 {
                if let Some(at) = pointer {
                    let before = to_stage(at);
                    self.zoom = (self.zoom * (scroll * 0.004).exp()).clamp(0.08, 6.0);
                    let now = ((at.x - rect.center().x) / self.zoom, (at.y - rect.center().y) / self.zoom);
                    self.middle = (before.0 - now.0, before.1 - now.1);
                }
            }
        }
        self.stage_menu(&response, menu_at);
    }

    /// Right click: put somebody here, or do something with whoever is there.
    fn stage_menu(&mut self, response: &egui::Response, at: Option<(Spot, Option<String>)>) {
        let id = response.id.with("menu at");
        if let Some(at) = at {
            response.ctx.data_mut(|d| d.insert_temp(id, at));
        }
        let Some((spot, who)) = response.ctx.data(|d| d.get_temp::<(Spot, Option<String>)>(id)) else { return };
        let mut add: Option<Entry> = None;
        let mut put: Option<String> = None;
        egui::Popup::context_menu(response).close_behavior(egui::PopupCloseBehavior::CloseOnClickOutside).show(|ui| {
            ui.set_min_width(210.0);
            match &who {
                Some(who) if who != "\u{1}hero" => {
                    ui.label(RichText::new(who).strong());
                    let left = self.open.as_ref().is_some_and(|o| o.plan.at(self.time).actors.iter().any(|a| &a.who == who && a.left));
                    if ui.button("↔  Turn round").clicked() {
                        add = Some(Entry::direction("face", &[who, if left { "right" } else { "left" }]));
                    }
                    let sheet = self.sheet_of(who).unwrap_or_default();
                    let moves: Vec<_> = self.sheets.anims_of(&sheet).into_iter().map(|a| (a, String::new())).collect();
                    let mut anim = String::new();
                    if pick(ui, "menu act", &mut anim, "🏃  Do a move", &moves, false) {
                        add = Some(Entry::direction("act", &[who, &anim]));
                    }
                    if ui.button("💬  Say something").clicked() {
                        add = Some(Entry::talk(who, "..."));
                    }
                    if ui.button("🎥  Camera follows").clicked() {
                        add = Some(Entry::direction("follow", &[who]));
                    }
                    if ui.button("💨  Leave in smoke").clicked() {
                        add = Some(Entry::direction("gone", &[who]));
                    }
                }
                _ => {
                    ui.label(RichText::new("Put here").strong());
                    let mut sheet = String::new();
                    if pick(ui, "menu cast", &mut sheet, "👤  Somebody", &self.cast_options(), false) {
                        put = Some(sheet);
                    }
                    if ui.button("🎥  Point the camera here").clicked() {
                        add = Some(Entry::direction("camera", &[&number(spot.0.round()), &number((spot.1 + 40.0).round()), "1"]));
                    }
                }
            }
            if add.is_some() || put.is_some() {
                ui.close();
            }
        });
        if let Some(sheet) = put {
            self.put_on_stage(&sheet, spot);
        }
        if let Some(e) = add {
            self.end_change();
            self.insert_now(e, egui::Id::unique("menu"));
        }
    }

    /// Every character with pictures, with their name beside them.
    pub fn cast_options(&self) -> Vec<(String, String)> {
        let Some(p) = &self.project else { return vec![] };
        let mut out: Vec<(String, String)> = p.sheets.keys().filter(|s| !s.ends_with("_hub")).map(|s| (s.clone(), self.name_for(s))).collect();
        out.sort_by_key(|(s, _)| !p.sheets[s].contains("/heroes/"));
        out
    }
    /// The name somebody with these pictures talks under.
    fn name_for(&self, sheet: &str) -> String {
        let Some(p) = &self.project else { return String::new() };
        let folder = p.sheets.get(sheet);
        let mut names: Vec<&String> = p.speakers.iter().filter(|(_, s)| s.sheet.as_ref() == folder && folder.is_some()).map(|(n, _)| n).collect();
        names.sort_by_key(|n| n.to_lowercase().replace(' ', "_") != sheet);
        names.first().map_or(sheet.rsplit('_').next().unwrap_or(sheet).to_uppercase(), |n| n.to_string())
    }
    pub fn put_on_stage(&mut self, sheet: &str, at: Spot) {
        let at = self.snap(at, false);
        let mut name = self.name_for(sheet).replace(' ', "_");
        // Two of the same need two names.
        let taken: Vec<String> = self.open.as_ref().map(|o| o.plan.at(self.time).actors.iter().map(|a| a.who.clone()).collect()).unwrap_or_default();
        if taken.contains(&name) {
            name = (2..).map(|i| format!("{name}{i}")).find(|n| !taken.contains(n)).unwrap();
        }
        let mut e = Entry::direction("cast", &[&name, sheet, &number(at.0)]);
        if let (Body::Direction(d), true) = (&mut e.body, at.1 != 0.0) {
            d.set(3, number(at.1));
        }
        self.end_change();
        self.insert_now(e, egui::Id::unique("cast"));
    }
    pub fn sheet_of(&self, who: &str) -> Option<String> {
        let o = self.open.as_ref()?;
        let now = self.now().unwrap_or(0);
        let cast = o.entries.iter().take(now + 1).rev().find_map(|e| match &e.body {
            Body::Direction(d) if d.verb == "cast" && d.arg(0) == who => Some(d.arg(1).to_string()),
            _ => None,
        });
        cast.or_else(|| {
            let p = self.project.as_ref()?;
            crate::checks::in_the_room(p, p.doc_at(&o.item.path)?).get(who).map(|r| r.0.clone())
        })
    }

    // --------------------------------------------------------------- transport

    pub fn transport(&mut self, ui: &mut Ui) {
        let Some(o) = &self.open else { return };
        let (length, count) = (o.plan.length, o.entries.len());
        ui.horizontal_wrapped(|ui| {
            ui.spacing_mut().item_spacing.x = 4.0;
            if ui.button("⏮").on_hover_text("To the beginning").clicked() {
                (self.time, self.playing, self.sel_entry) = (0.0, false, Some(0));
                self.reveal = true;
            }
            if ui.button("◀ step").on_hover_text("The step before (Page Up)").clicked() {
                self.step_entries(-1, count);
            }
            if ui.button("‹ frame").on_hover_text("One frame back (,)").clicked() {
                self.step_frames(-1);
            }
            let play = if self.playing { "⏸ Stop" } else { "▶ Play" };
            if ui.add(egui::Button::new(play).fill(Color32::from_rgb(130, 70, 25))).on_hover_text("Space").clicked() {
                self.play_or_stop();
            }
            if ui.button("frame ›").on_hover_text("One frame on (.)").clicked() {
                self.step_frames(1);
            }
            if ui.button("step ▶").on_hover_text("The next step (Page Down)").clicked() {
                self.step_entries(1, count);
            }
            ui.monospace(format!("{:5.2} / {:.1} s", self.time, length));
            ui.separator();
            if ui.selectable_label(self.through_camera, "🎥 Game view").on_hover_text("What the player sees").clicked() {
                self.through_camera = true;
            }
            if ui.selectable_label(!self.through_camera, "🗺 Whole stage").on_hover_text("Move about with the mouse, and the wheel to zoom. The orange frame is what the player sees: drag its label.").clicked() {
                self.through_camera = false;
                self.fit_view = true;
            }
            ui.separator();
            ui.spacing_mut().slider_width = 80.0;
            ui.add(egui::Slider::new(&mut self.timeline_zoom, 8.0..=220.0).show_value(false).logarithmic(true)).on_hover_text("How close the timeline is. Drag its blocks to put them somewhere else, or their right end to make them longer.");
        });
        ui.horizontal_wrapped(|ui| {
            ui.spacing_mut().item_spacing.x = 4.0;
            ui.label("Dragging people");
            if ui.selectable_label(!self.drag_moves, "sets their place").on_hover_text("Changes the step that put them there").clicked() {
                self.drag_moves = false;
            }
            if ui.selectable_label(self.drag_moves, "makes them move").on_hover_text("Adds a new walk, jump or flight after this step").clicked() {
                self.drag_moves = true;
            }
            ui.separator();
            let mut sheet = String::new();
            if pick(ui, "put", &mut sheet, "+ Put on stage", &self.cast_options(), false) {
                let at = self.open.as_ref().map_or((0.0, 0.0), |o| o.plan.at(self.time).camera);
                self.put_on_stage(&sheet, (at.0, 0.0));
            }
            let ready = std::path::Path::new(&self.settings.godot).is_file() && self.spot().is_some() && self.job.is_none();
            let why = "Needs Godot (see Settings), and a scene that is part of a stage.";
            if ui.add_enabled(ready, egui::Button::new("📷 Real stage")).on_hover_text("Opens the game for a moment and photographs the real place, once for each spot the camera goes to").on_disabled_hover_text(why).clicked() {
                self.take_pictures(ui.ctx());
            }
            if ui.add_enabled(ready, egui::Button::new("🎮 Play in game")).on_hover_text("Saves, then plays the scene in the real game. Enter goes to the next line.").on_disabled_hover_text(why).clicked() {
                self.play_in_game(ui.ctx());
            }
            self.pretend_menu(ui);
        });
    }

    fn pretend_menu(&mut self, ui: &mut Ui) {
        let mut waits: Vec<String> = self.open.as_ref().map_or(vec![], |o| o.entries.iter().flat_map(|e| e.conditions.iter().map(|c| c[1..].to_string())).collect());
        waits.sort();
        waits.dedup();
        ui.menu_button(if waits.is_empty() { "👥 Who's there".to_string() } else { format!("👥 Who's there, and {} thing{}", waits.len(), if waits.len() == 1 { "" } else { "s" }) }, |ui| {
            ui.label("For this preview, pretend that");
            for who in ["SAKURA", "KURO", "VOLT"] {
                let mut on = self.pretend.joined.contains(who);
                if ui.checkbox(&mut on, format!("{who} has joined")).changed() {
                    if on {
                        self.pretend.joined.insert(who.into());
                    } else {
                        self.pretend.joined.remove(who);
                    }
                }
            }
            ui.separator();
            ui.label("Along with Renji:");
            for who in ["SAKURA", "KURO", "VOLT"] {
                ui.radio_value(&mut self.pretend.along, who.to_string(), who);
            }
            if !waits.is_empty() {
                ui.separator();
                ui.label("This has happened already:");
            }
            for w in waits {
                let mut on = self.pretend.marks.contains(&w);
                let about = self.project.as_ref().and_then(|p| p.marks.get(&w)).cloned().unwrap_or_default();
                if ui.checkbox(&mut on, &w).on_hover_text(about).changed() {
                    if on {
                        self.pretend.marks.insert(w);
                    } else {
                        self.pretend.marks.remove(&w);
                    }
                }
            }
        });
    }

    fn take_pictures(&mut self, ctx: &egui::Context) {
        let (Some(spot), Some(o), Some(p)) = (self.spot(), &self.open, &self.project) else { return };
        match crate::godot::take_pictures(self.settings.godot.as_ref(), &p.root, &self.dirs.cache, &spot, &o.plan.stops(), ctx) {
            Ok(job) => self.job = Some((job, "Taking pictures of the stage".into())),
            Err(e) => self.say(e, WRONG),
        }
    }
    fn play_in_game(&mut self, ctx: &egui::Context) {
        if !self.save_all() {
            return;
        }
        let (Some(spot), Some(p)) = (self.spot(), &self.project) else { return };
        let mut marks: Vec<String> = self.pretend.joined.iter().map(|w| format!("{}_joined", w.to_lowercase())).collect();
        marks.extend(self.pretend.marks.iter().cloned());
        let along = if self.pretend.joined.contains(&self.pretend.along) { self.pretend.along.as_str() } else { "" };
        let job = crate::godot::play(self.settings.godot.as_ref(), &p.root, &self.dirs.cache, &spot, &marks, along, ctx);
        self.job = Some((job, "Playing in the game".into()));
    }

    // ---------------------------------------------------------------- timeline

    pub fn timeline(&mut self, ui: &mut Ui) {
        let Some(o) = &self.open else { return };
        let Some(p) = &self.project else { return };
        // One row for the words, one for the camera, one for each person, one for the rest.
        let mut rows: Vec<String> = vec!["words".into(), "camera".into()];
        for e in &o.entries {
            if let Body::Direction(d) = &e.body {
                if line::verb(&d.verb).is_some_and(|v| v.person) && d.verb != "follow" && !rows.iter().any(|r| r == d.arg(0)) {
                    rows.push(d.arg(0).into());
                }
            }
        }
        rows.push("the rest".into());
        let row_of = |e: &Entry| match &e.body {
            Body::Talk(_) | Body::Other(_) => 0,
            Body::Direction(d) if matches!(d.verb.as_str(), "camera" | "follow") => 1,
            Body::Direction(d) if line::verb(&d.verb).is_some_and(|v| v.person) => rows.iter().position(|r| r == d.arg(0)).unwrap_or(rows.len() - 1),
            _ => rows.len() - 1,
        };
        const ROW: f32 = 20.0;
        const NAMES: f32 = 78.0;
        const RULER: f32 = 18.0;
        let scale = self.timeline_zoom;
        let (length, entries, steps, problems) = (o.plan.length, o.entries.clone(), o.plan.steps.clone(), o.problems.clone());
        let mut seek: Option<f32> = None;
        let mut choose = None;
        let mut start_drag = None;
        let mut drag_to: Option<f32> = None;
        let mut dropped = false;
        let speakers: Vec<Color32> = rows.iter().map(|r| color_of(p, r)).collect();
        let row_ys: Vec<f32> = (0..rows.len()).map(|i| RULER + i as f32 * ROW).collect();
        let origin = ui.cursor().min;
        let height = RULER + rows.len() as f32 * ROW + 4.0;
        egui::ScrollArea::vertical().id_salt("timeline rows").auto_shrink([false, false]).show(ui, |ui| {
            ui.horizontal_top(|ui| {
                let (names, _) = ui.allocate_exact_size(vec2(NAMES, height), Sense::hover());
                for (i, r) in rows.iter().enumerate() {
                    ui.painter().text(pos2(names.left() + 4.0, names.top() + row_ys[i] + ROW * 0.5), Align2::LEFT_CENTER, shorten(r, 11), FontId::proportional(11.5), if i > 1 { speakers[i] } else { FAINT });
                }
                let mut area = egui::ScrollArea::horizontal().id_salt("timeline").auto_shrink([false, true]);
                if self.playing {
                    let wide = ui.available_width();
                    area = area.horizontal_scroll_offset((self.time * scale - wide * 0.5).max(0.0));
                }
                area.show(ui, |ui| {
                    let wide = (length * scale + 60.0).max(ui.available_width());
                    let (rect, back) = ui.allocate_exact_size(vec2(wide, height), Sense::click_and_drag());
                    let painter = ui.painter_at(rect);
                    let x_of = |t: f32| rect.left() + t * scale;
                    for i in 0..rows.len() {
                        let r = Rect::from_min_size(pos2(rect.left(), rect.top() + row_ys[i]), vec2(wide, ROW));
                        painter.rect_filled(r, 0.0, if i % 2 == 0 { Color32::from_white_alpha(5) } else { Color32::from_white_alpha(11) });
                    }
                    let every = if scale > 60.0 { 0.5 } else if scale > 22.0 { 1.0 } else { 5.0 };
                    let mut t = 0.0;
                    while t <= length + 1.0 {
                        painter.vline(x_of(t), rect.top() + RULER - 5.0..=rect.bottom(), Stroke::new(1.0, Color32::from_white_alpha(14)));
                        painter.text(pos2(x_of(t) + 2.0, rect.top()), Align2::LEFT_TOP, number(t), FontId::proportional(10.0), FAINT);
                        t += every;
                    }
                    if let Some(at) = back.interact_pointer_pos() {
                        if back.clicked() || back.dragged() {
                            seek = Some((at.x - rect.left()) / scale);
                        }
                    }
                    for (n, e) in entries.iter().enumerate() {
                        let (s, row) = (steps[n], row_of(e));
                        let r = Rect::from_min_max(pos2(x_of(s.start), rect.top() + row_ys[row] + 2.0), pos2(x_of(s.end).max(x_of(s.start) + 7.0), rect.top() + row_ys[row] + ROW - 2.0));
                        let color = match &e.body {
                            Body::Talk(v) => color_of(p, &v[0].who),
                            Body::Direction(d) if row > 1 && row < rows.len() - 1 => color_of(p, d.arg(0)),
                            Body::Direction(_) if row == 1 => ACCENT,
                            _ => Color32::from_rgb(140, 150, 175),
                        };
                        let id = ui.scope_id().with(("block", n));
                        let hit = ui.interact(r, id, Sense::click_and_drag());
                        let on = self.sel_entry == Some(n);
                        let fill = color.gamma_multiply(if s.skipped { 0.12 } else if on || hit.hovered() { 0.85 } else { 0.5 });
                        painter.rect_filled(r, 3.0, fill);
                        if on {
                            painter.rect_stroke(r, 3.0, Stroke::new(1.5, Color32::WHITE), StrokeKind::Inside);
                        }
                        if problems.iter().any(|x| x.entry == n) {
                            painter.circle_filled(r.right_top(), 3.0, WRONG);
                        }
                        let label = match &e.body {
                            Body::Talk(v) => v[0].words.clone(),
                            Body::Direction(d) => match d.verb.as_str() {
                                "act" => d.arg(1).into(),
                                "camera" | "walk" | "leap" | "fly" | "drop" | "cast" | "follow" => line::verb(&d.verb).unwrap().label.into(),
                                v => format!("{v} {}", d.arg(0)),
                            },
                            Body::Other(t) => t.clone(),
                        };
                        if r.width() > 24.0 {
                            ui.painter_at(r.shrink(2.0).intersect(ui.clip_rect())).text(r.left_center() + vec2(4.0, 0.0), Align2::LEFT_CENTER, label, FontId::proportional(11.0), if on { Color32::BLACK } else { Color32::from_white_alpha(230) });
                        }
                        let tail = matches!(&e.body, Body::Direction(d) if length_arg(&d.verb).is_some() && d.arg(0) != "hero") && !s.skipped;
                        let at_tail = |at: Pos2| tail && at.x > r.right() - 7.0;
                        if hit.hover_pos().is_some_and(at_tail) {
                            ui.ctx().set_cursor_icon(CursorIcon::ResizeHorizontal);
                        }
                        if hit.clicked() {
                            choose = Some(n);
                        }
                        if hit.drag_started() {
                            let long = ui.input(|i| i.pointer.press_origin()).is_some_and(at_tail);
                            start_drag = Some(if long { Drag::Length { entry: n, from: s.end - s.start } } else { Drag::Block { entry: n } });
                        }
                        if hit.dragged() || hit.drag_stopped() {
                            drag_to = match self.drag {
                                Some(Drag::Length { from, .. }) if hit.dragged() => hit.total_drag_delta().map(|d| from + d.x / scale),
                                _ => ui.input(|i| i.pointer.latest_pos()).map(|at| (at.x - rect.left()) / scale),
                            };
                        }
                        dropped |= hit.drag_stopped();
                        let text = e.text();
                        hit.on_hover_text(if s.skipped { format!("{text}\n(left out: see Who's there)") } else { text });
                    }
                    // Where a block would land.
                    if let (Some(Drag::Block { entry }), Some(t)) = (&self.drag, drag_to) {
                        let to = landing(&steps, *entry, t);
                        let x = steps.get(to).map_or(length, |s| s.start);
                        painter.vline(x_of(x), rect.y_range(), Stroke::new(3.0, GOOD));
                    }
                    let x = x_of(self.time);
                    painter.vline(x, rect.y_range(), Stroke::new(1.5, Color32::WHITE));
                    painter.add(egui::Shape::convex_polygon(vec![pos2(x - 5.0, rect.top()), pos2(x + 5.0, rect.top()), pos2(x, rect.top() + 8.0)], Color32::WHITE, Stroke::NONE));
                    let seen = ui.scope_id().with("seen time");
                    let before: Option<f32> = ui.data(|d| d.get_temp(seen));
                    ui.data_mut(|d| d.insert_temp(seen, self.time));
                    if before != Some(self.time) && !self.playing && !ui.clip_rect().shrink2(vec2(30.0, 0.0)).x_range().contains(x) {
                        ui.scroll_to_rect(Rect::from_center_size(pos2(x, rect.center().y), vec2(120.0, 1.0)), Some(egui::Align::Center));
                    }
                });
            });
        });
        let _ = origin;
        if let Some(t) = seek {
            self.playing = false;
            self.time = t.clamp(0.0, length);
            self.sel_entry = None;
            self.sel_entry = self.now();
            self.reveal = true;
        }
        if let Some(n) = choose {
            self.show_entry(n);
            self.reveal = true;
        }
        if let Some(d) = start_drag {
            self.end_change();
            self.drag = Some(d);
        }
        match (self.drag.clone(), drag_to) {
            (Some(Drag::Length { entry, .. }), Some(t)) => {
                let t = ((t * 20.0).round() / 20.0).max(0.0);
                self.edit_direction(entry, egui::Id::unique("length"), |d| {
                    if let Some(i) = length_arg(&d.verb) {
                        d.set(i, number(t));
                    }
                });
                self.sel_entry = Some(entry);
            }
            (Some(Drag::Block { entry }), Some(t)) if dropped => {
                self.move_entry(entry, landing(&steps, entry, t));
            }
            _ => {}
        }
        if dropped {
            self.drag = None;
            self.end_change();
        }
    }

    /// Moves an entry so that it comes before the one that is at `to` now.
    pub fn move_entry(&mut self, from: usize, to: usize) {
        let Some(o) = &self.open else { return };
        let (mut entries, at) = (o.entries.clone(), o.at.clone());
        if from >= entries.len() || to == from || to == from + 1 {
            return;
        }
        let e = entries.remove(from);
        let to = if to > from { to - 1 } else { to }.min(entries.len());
        entries.insert(to, e);
        self.end_change();
        self.change_list(&at, &entries, egui::Id::unique("order"));
        self.end_change();
        self.refresh_open();
        self.show_entry(to);
        self.reveal = true;
    }

    /// The scene before or after this one in the same drawer.
    pub fn neighbour(&self, by: i64) -> Option<Address> {
        let p = self.project.as_ref()?;
        let here = p.find(self.sel.as_ref()?)?;
        let (group, kind) = (p.items[here].group, p.items[here].kind);
        let same: Vec<usize> = (0..p.items.len()).filter(|&i| p.items[i].group == group && p.items[i].kind == kind).collect();
        let at = same.iter().position(|&i| i == here)? as i64 + by;
        same.get(usize::try_from(at).ok()?).map(|&i| p.address(i))
    }

    /// The caption box for an entry, outside a stage.
    pub fn said_by(e: &Entry, which: usize) -> Option<Said> {
        match &e.body {
            Body::Talk(v) => v.get(which).or(v.first()).map(|v| Said { from: 0.0, to: 1.0, who: v.who.clone(), comm: v.comm, words: v.words.clone() }),
            _ => None,
        }
    }
}

/// Where a dragged block goes in the list: before the first step that starts later.
fn landing(steps: &[crate::play::Step], entry: usize, t: f32) -> usize {
    let half = |s: &crate::play::Step| (s.start + s.end) * 0.5;
    let mut to = steps.iter().enumerate().position(|(n, s)| n != entry && half(s) > t).unwrap_or(steps.len());
    if to == entry + 1 {
        to = entry;
    }
    to
}

#[cfg(test)]
mod tests {
    use super::landing;
    use crate::play::Step;

    #[test]
    fn blocks_land_between_others() {
        let s = |start: f32, end: f32| Step { start, end, next: end, skipped: false };
        let steps = [s(0.0, 1.0), s(1.0, 3.0), s(3.0, 4.0)];
        assert_eq!((landing(&steps, 2, 0.2), landing(&steps, 2, 0.8), landing(&steps, 0, 9.0), landing(&steps, 0, 0.1)), (0, 1, 3, 0));
    }
}
