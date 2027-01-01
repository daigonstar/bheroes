//! Talks to the real game: plays a scene in it, and takes pictures of the stage
//! for the background. Both hand Godot in_game.gd, which
//! is built into the app, so the game needs nothing extra in it.

use eframe::egui;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::mpsc::{Receiver, channel};

pub struct Picture {
    /// What the camera was told to look at, from the scene's node.
    pub asked: (f32, f32),
    /// The real middle of the picture, from the scene's node: a stage has edges.
    pub middle: (f32, f32),
    pub texture: egui::TextureHandle,
}

/// Where a scene is in a stage: what the script needs to find it.
#[derive(Clone, Debug)]
pub struct Spot {
    pub level: String,
    /// "Areas/Row/Stage/Story/Talk", or "scenes/story/x.tscn@9400,-620".
    pub target: String,
}

pub enum Job {
    Pictures { folder: PathBuf, done: Receiver<Result<(), String>> },
    Play { done: Receiver<Result<(), String>> },
}

pub fn find_godot() -> Option<PathBuf> {
    let home = std::env::var("HOME").unwrap_or_default();
    let mut places: Vec<PathBuf> = vec![format!("{home}/Applications/Godot/Godot.x86_64").into()];
    for dir in std::env::split_paths(&std::env::var_os("PATH").unwrap_or_default()) {
        places.push(dir.join("godot"));
        places.push(dir.join("godot4"));
    }
    for dir in [format!("{home}/Applications/Godot"), format!("{home}/Applications"), format!("{home}/Downloads"), "/opt/godot".into()] {
        for e in std::fs::read_dir(dir).into_iter().flatten().flatten() {
            let name = e.file_name().to_string_lossy().to_string();
            if name.starts_with("Godot") && name.ends_with("64") {
                places.push(e.path());
            }
        }
    }
    places.into_iter().find(|p| p.is_file())
}

pub fn picture_folder(cache: &Path, spot: &Spot) -> PathBuf {
    let name: String = format!("{}__{}", spot.level, spot.target).chars().map(|c| if c.is_ascii_alphanumeric() || c == '-' { c } else { '_' }).collect();
    cache.join("stages").join(name)
}

fn run(godot: &Path, root: &Path, cache: &Path, args: Vec<String>, ctx: egui::Context) -> Receiver<Result<(), String>> {
    let (send, receive) = channel();
    let script = cache.join("in_game.gd");
    if let Err(e) = std::fs::create_dir_all(cache).and_then(|_| std::fs::write(&script, include_str!("in_game.gd"))) {
        let _ = send.send(Err(format!("Can't write {}: {e}", script.display())));
        return receive;
    }
    let mut c = Command::new(godot);
    c.arg("--path").arg(root).arg("--script").arg(&script).arg("--").args(args);
    c.stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::piped());
    std::thread::spawn(move || {
        let result = match c.output() {
            Err(e) => Err(format!("Godot didn't start: {e}")),
            Ok(out) if out.status.success() => Ok(()),
            // Closed from outside, which is nothing to worry about.
            Ok(out) if out.status.code().is_none() => Ok(()),
            Ok(out) => {
                let said = String::from_utf8_lossy(&out.stderr).to_string() + &String::from_utf8_lossy(&out.stdout);
                let find = |what: &str| said.lines().find(|l| l.contains(what)).map(str::to_string);
                let why = find("story_editor:").or_else(|| find("SCRIPT ERROR")).or_else(|| find("ERROR")).unwrap_or_default();
                Err(format!("Godot stopped early. {why}"))
            }
        };
        let _ = send.send(result);
        ctx.request_repaint();
    });
    receive
}

pub fn play(godot: &Path, root: &Path, cache: &Path, spot: &Spot, marks: &[String], along: &str, ctx: &egui::Context) -> Job {
    let args = vec!["play".into(), format!("res://{}", spot.level), spot.target.clone(), marks.join(","), along.to_lowercase()];
    Job::Play { done: run(godot, root, cache, args, ctx.clone()) }
}

pub fn take_pictures(godot: &Path, root: &Path, cache: &Path, spot: &Spot, stops: &[(f32, f32)], ctx: &egui::Context) -> Result<Job, String> {
    let folder = picture_folder(cache, spot);
    std::fs::create_dir_all(&folder).map_err(|e| format!("Can't make {}: {e}", folder.display()))?;
    let at = stops.iter().map(|(x, y)| format!("{x:.1},{y:.1}")).collect::<Vec<_>>().join(";");
    let args = vec!["pictures".into(), format!("res://{}", spot.level), spot.target.clone(), folder.display().to_string(), at];
    Ok(Job::Pictures { folder, done: run(godot, root, cache, args, ctx.clone()) })
}

pub fn load_pictures(folder: &Path, ctx: &egui::Context) -> Vec<Picture> {
    let Some(list) = std::fs::read_to_string(folder.join("pictures.json")).ok().and_then(|t| serde_json::from_str::<Vec<[f32; 4]>>(&t).ok()) else { return vec![] };
    list.iter()
        .enumerate()
        .filter_map(|(i, [x, y, mx, my])| {
            let picture = image::open(folder.join(format!("{i:02}.png"))).ok()?.to_rgba8();
            let texture = ctx.load_texture(format!("stage {i}"), crate::sheets::to_egui(&picture), egui::TextureOptions::LINEAR);
            Some(Picture { asked: (*x, *y), middle: (*mx, *my), texture })
        })
        .collect()
}
