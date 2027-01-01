//! The Beacon Heroes story editor. How to use it: docs/dev/story-editor.md.
//!
//! godot_text  reads and changes Godot's files        project  the game's folder
//! line        one line or stage direction            checks   looks for mistakes
//! play        what a scene looks like at any moment  sheets   character pictures
//! bible       the story bible and its waiting edits  godot    asks the real game
//! app, stage, script, bible_ui, fix_ui, widgets      the window

mod app;
mod bible;
mod bible_ui;
mod checks;
mod fits;
mod fix_ui;
mod godot;
mod godot_text;
mod line;
mod play;
mod project;
mod script;
mod sheets;
mod stage;
#[cfg(test)]
mod tests;
mod widgets;

fn main() -> eframe::Result {
    let options = eframe::NativeOptions {
        viewport: eframe::egui::ViewportBuilder::default().with_title("Beacon story editor").with_app_id("beacon-story-editor").with_inner_size([1500.0, 900.0]).with_min_inner_size([980.0, 620.0]),
        ..Default::default()
    };
    eframe::run_native("beacon-story-editor", options, Box::new(|cc| Ok(Box::new(app::App::new(cc)))))
}
