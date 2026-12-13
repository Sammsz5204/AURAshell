// Linux, std only. Config links stay fixed. One symlink selects a whole generation.
// O fim do começo aqui 🥀
use std::{
    env, fs,
    io::{self, IsTerminal},
    os::unix::fs::{PermissionsExt, symlink},
    path::{Path, PathBuf},
    process::{Command, ExitCode},
};
type Result<T> = std::result::Result<T, Box<dyn std::error::Error>>;
const NAMES: [&str; 8] = [
    "btop",
    "kitty",
    "nvim",
    "nwg-look",
    "scripts",
    "swaync",
    "quickshell",
    "hypr",
];
const HELP: &str = "aura 0.1.0  ·  AURAshell for Arch Linux
  aura install [--with-deps] [--backup-existing] [--source LOCAL_GIT_DIRECTORY]
  aura update | doctor | rollback | uninstall
  --with-deps Confirm one sudo pacman transaction for required Arch packages
  --dry-run   Inspect without writing or downloading
  --version   Show CLI version";

fn say(stage: &str, msg: impl std::fmt::Display) {
    if io::stderr().is_terminal() && env::var_os("NO_COLOR").is_none() {
        eprintln!("\x1b[38;2;158;226;197m{stage}\x1b[0m  {msg}")
    } else {
        eprintln!("{stage}  {msg}")
    }
}
fn git(dir: &Path, args: &[&str]) -> Result<String> {
    let out = Command::new("git")
        .env("GIT_OPTIONAL_LOCKS", "0")
        .env("GIT_TERMINAL_PROMPT", "0")
        .current_dir(dir)
        .args(args)
        .output()?;
    if !out.status.success() {
        return Err(format!("git {}: {}", args[0], String::from_utf8_lossy(&out.stderr)).into());
    }
    Ok(String::from_utf8(out.stdout)?.trim().to_owned())
}
fn xdg(key: &str, default: PathBuf) -> Result<PathBuf> {
    let p = env::var_os(key)
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or(default);
    if !p.is_absolute() || p.components().any(|c| c == std::path::Component::ParentDir) {
        return Err(format!("{key} must be absolute without ..").into());
    }
    Ok(p)
}
fn doctor() -> Result<()> {
    requirements(false, false)
}

fn requirements(with_deps: bool, dry: bool) -> Result<()> {
    let path = env::var_os("PATH").unwrap_or_default();
    let mut missing = vec![];
    for (cmd, pkg) in [
        ("git", "git"),
        ("qs", "quickshell"),
        ("hyprctl", "hyprland"),
        ("ip", "iproute2"),
        ("python3", "python"),
        ("lua", "lua"),
        ("lua5.1", "lua51"),
        ("magick", "imagemagick"),
        ("kitty", "kitty"),
        ("wayland-scanner", "wayland"),
        ("cc", "gcc"),
        ("wpctl", "wireplumber"),
        ("hyprpaper", "hyprpaper"),
        ("xdg-open", "xdg-utils"),
    ] {
        if !env::split_paths(&path).any(|p| {
            p.join(cmd)
                .metadata()
                .is_ok_and(|m| m.is_file() && m.permissions().mode() & 0o111 != 0)
        }) {
            missing.push(pkg)
        }
    }
    for (file, pkg) in [
        (
            "/usr/share/qt6/wayland/protocols/wlr-data-control/wlr-data-control-unstable-v1.xml",
            "qt6-base",
        ),
        (
            "/usr/lib/qt6/qml/Qt/labs/folderlistmodel/qmldir",
            "qt6-declarative",
        ),
    ] {
        if !Path::new(file).is_file() {
            missing.push(pkg)
        }
    }
    if !env::split_paths(&env::var_os("QML_IMPORT_PATH").unwrap_or_default())
        .chain([PathBuf::from("/usr/lib/qt6/qml")])
        .any(|p| p.is_absolute() && p.join("M3Shapes/qmldir").is_file())
    {
        missing.push("M3Shapes")
    }
    for (cmd, args, pkg) in [
        (
            "python3",
            vec![
                "-IB",
                "-c",
                "import gi;gi.require_version('Gtk','3.0');from gi.repository import Gio,GioUnix,GdkPixbuf,Gtk",
            ],
            "python-gobject gtk3 gdk-pixbuf2",
        ),
        ("lua5.1", vec!["-e", "require('lgi')"], "lua51-lgi"),
    ] {
        if !Command::new(cmd)
            .args(args)
            .output()
            .is_ok_and(|o| o.status.success())
        {
            missing.push(pkg)
        }
    }
    if !Path::new("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1").is_file() {
        say(
            "warning",
            "Configured polkit-gnome agent missing. Verify your session agent.",
        );
    }
    for tool in [
        "grim",
        "slurp",
        "hyprpicker",
        "mpd",
        "mpc",
        "cava",
        "ffmpeg",
        "ffplay",
        "pdftoppm",
        "notify-send",
        "pavucontrol",
    ] {
        if !env::split_paths(&path).any(|p| p.join(tool).is_file()) {
            say("optional", tool)
        }
    }
    if with_deps && !missing.is_empty() {
        let db = Command::new("pacman")
            .args(["-Sl", "core", "extra"])
            .output()
            .map_err(|e| format!("Cannot query Arch package databases: {e}"))?;
        if !db.status.success() {
            return Err(format!(
                "Cannot read core/extra: {}",
                String::from_utf8_lossy(&db.stderr)
            )
            .into());
        }
        let listing = String::from_utf8(db.stdout)?;
        let mut packages = vec![];
        let mut manual = vec![];
        for name in missing.iter().flat_map(|m| m.split_whitespace()) {
            let found = listing.lines().find_map(|line| {
                let mut fields = line.split_whitespace();
                let repo = fields.next()?;
                (matches!(repo, "core" | "extra") && fields.next()? == name)
                    .then(|| format!("{repo}/{name}"))
            });
            if let Some(pkg) = found {
                packages.push(pkg)
            } else {
                manual.push(name)
            }
        }
        if !manual.is_empty() {
            say(
                "manual",
                format!(
                    "Unavailable in local core/extra indexes: {}",
                    manual.join(", ")
                ),
            )
        }
        if !packages.is_empty() {
            say(
                "plan",
                format!("sudo pacman -S --needed {}", packages.join(" ")),
            );
            if !dry {
                eprint!("Install these packages? [y/N] ");
                let mut answer = String::new();
                io::stdin().read_line(&mut answer)?;
                if !matches!(answer.trim().to_ascii_lowercase().as_str(), "y" | "yes") {
                    return Err("Package installation cancelled".into());
                }
                let status = Command::new("sudo")
                    .args(["pacman", "-S", "--needed"])
                    .args(packages)
                    .status()
                    .map_err(|e| format!("Cannot start sudo: {e}"))?;
                if !status.success() {
                    return Err(format!("Pacman failed ({status})").into());
                }
                return doctor();
            }
        }
        if dry && manual.is_empty() {
            return Ok(());
        }
    }
    if !missing.is_empty() {
        return Err(format!(
            "Missing requirements: {}. Install separately and retry.",
            missing.join(", ")
        )
        .into());
    }
    say("✓", "Runtime requirements found");
    Ok(())
}

struct Install {
    config: PathBuf,
    state: PathBuf,
}
impl Install {
    fn link(&self) -> PathBuf {
        self.state.join("current")
    }
    fn owned(&self, n: &str) -> bool {
        fs::read_link(self.config.join(n)).is_ok_and(|p| p == self.link().join(n))
    }
    fn check(&self) -> Result<()> {
        if fs::read_link(self.state.join("config"))? != self.config {
            return Err("XDG config path changed".into());
        }
        for n in NAMES {
            if !self.owned(n) || !self.config.join(n).is_dir() || !self.state.join(n).is_file() {
                return Err(
                    format!("Missing or replaced link: {n}. Inspect before recovery.").into(),
                );
            }
        }
        Ok(())
    }
    fn preflight(&self, backup: bool) -> Result<()> {
        for n in NAMES {
            let dest = self.config.join(n);
            let exists = present(&dest)?;
            say(if exists { "backup" } else { "link" }, dest.display());
            if exists && !backup {
                return Err("Existing configuration. Review with install --backup-existing --dry-run first.".into());
            }
        }
        Ok(())
    }
    fn activate(&self, tree: &Path) -> Result<()> {
        let tmp = self.state.join(format!("switch-{}", std::process::id()));
        symlink(tree, &tmp)?;
        fs::rename(tmp, self.link())?;
        Ok(())
    }
    fn attach(&self, tree: &Path, backup: bool) -> Result<()> {
        fs::create_dir_all(&self.config)?;
        fs::create_dir(&self.state)?;
        fs::create_dir(self.state.join("saved"))?;
        symlink(&self.config, self.state.join("config"))?;
        self.activate(tree)?;
        for n in NAMES {
            let dest = self.config.join(n);
            let exists = present(&dest)?;
            if exists && !backup {
                return Err(format!("Destination appeared: {}", dest.display()).into());
            }
            let marker = self.state.join(n);
            fs::write(&marker, if exists { "saved" } else { "new" })?;
            if exists && let Err(e) = fs::rename(&dest, self.state.join("saved").join(n)) {
                fs::remove_file(marker)?;
                return Err(format!("Backup {}: {e}", dest.display()).into());
            }
            symlink(self.link().join(n), dest)?;
        }
        self.check()
    }
    // Preflight every entry before unlinking anything. Completed rows have no
    // marker, so a partially restored install can be resumed.
    fn restore(&self, dry: bool) -> Result<()> {
        if fs::read_link(self.state.join("config"))? != self.config {
            return Err("Restore with the original XDG_CONFIG_HOME".into());
        }
        let mut actions = vec![];
        for n in NAMES {
            let marker = self.state.join(n);
            let dest = self.config.join(n);
            if !marker.try_exists()? {
                if self.owned(n) || present(&self.state.join("saved").join(n))? {
                    return Err(format!("Missing recovery record: {n}").into());
                }
                continue;
            }
            let saved = self.state.join("saved").join(n);
            let restore = match fs::read_to_string(&marker)?.as_str() {
                "saved" => true,
                "new" => false,
                _ => return Err("Invalid backup marker".into()),
            };
            if restore != present(&saved)? {
                return Err(format!(
                    "Inconsistent backup for {n}. Inspect {}",
                    self.state.display()
                )
                .into());
            }
            if present(&dest)? && !self.owned(n) {
                return Err(
                    format!("Refusing to replace later change at {}", dest.display()).into(),
                );
            }
            say(if restore { "restore" } else { "unlink" }, dest.display());
            actions.push((n, dest, marker, saved, restore))
        }
        if dry {
            return Ok(());
        }
        for (n, dest, marker, saved, restore) in actions {
            if self.owned(n) {
                fs::remove_file(&dest)?
            }
            if restore {
                if present(&dest)? {
                    return Err("Destination changed during restore".into());
                }
                fs::rename(saved, dest)?
            }
            fs::remove_file(marker)?;
        }
        fs::rename(
            &self.state,
            self.state.with_file_name(format!("restored-{}", stamp())),
        )?;
        Ok(())
    }
}
fn stamp() -> u128 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .unwrap()
        .as_nanos()
}
fn present(p: &Path) -> io::Result<bool> {
    match fs::symlink_metadata(p) {
        Ok(_) => Ok(true),
        Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(false),
        Err(e) => Err(e),
    }
}

fn prepare(base: &Path, source: &str, old: Option<&Path>) -> Result<PathBuf> {
    let version = base.join(format!("version-{}", stamp()));
    let tree = version.join("tree");
    fs::create_dir(&version)?;
    git(
        &version,
        &[
            "clone",
            "--quiet",
            "--depth=1",
            "--no-local",
            "--no-checkout",
            "--filter=blob:none",
            "--",
            source,
            "tree",
        ],
    )?;
    git(
        &tree,
        &[
            "sparse-checkout",
            "set",
            "--no-cone",
            "/*",
            "!/hypr/Fonts/",
            "!/hypr/estrela.jpg",
            "!/hypr/wall.jpg",
            "!/hypr/wall.png",
        ],
    )?;
    git(&tree, &["checkout", "--quiet"])?;
    for n in NAMES {
        let p = tree.join(n);
        if !p.is_dir() || p.is_symlink() {
            return Err(format!("Invalid source directory {n}").into());
        }
    }
    for n in ["VERSION", "quickshell/shell.qml", "hypr/hyprland.lua"] {
        if !tree.join(n).is_file() {
            return Err(format!("Missing {n}").into());
        }
    }
    for (name, seed) in [
        ("hypr/colors.generated.lua", "hypr/colors.lua"),
        ("hypr/colors.generated.conf", "hypr/colors.conf"),
        ("kitty/colors.generated.conf", "kitty/colors.conf"),
        (
            "quickshell/gtk-palette.generated.css",
            "quickshell/gtk-palette.css",
        ),
        ("quickshell/palette.generated.json", ""),
    ] {
        let dest = tree.join(name);
        if present(&dest)? {
            return Err(format!("Unexpected generated file: {name}").into());
        }
        if let Some(path) = old
            .map(|p| p.join(name))
            .filter(|p| p.is_file() && !p.is_symlink())
        {
            fs::copy(path, dest)?;
        } else if seed.is_empty() {
            fs::write(dest, "{}")?
        } else {
            fs::copy(tree.join(seed), dest)?;
        }
    }
    if let Some(prev) = old {
        symlink(prev, version.join("previous"))?
    }
    Ok(tree)
}
fn run() -> Result<()> {
    let mut args = env::args().skip(1);
    let mut deps = false;
    let (mut dry, mut backup, mut local, mut action) = (false, false, None, None);
    while let Some(a) = args.next() {
        match a.as_str() {
            "--version" => {
                println!("aura {}", env!("CARGO_PKG_VERSION"));
                return Ok(());
            }
            "--help" | "-h" => {
                println!("{HELP}");
                return Ok(());
            }
            "--with-deps" => deps = true,
            "--dry-run" => dry = true,
            "--backup-existing" => backup = true,
            "--source" => {
                local = Some(fs::canonicalize(
                    args.next().ok_or("Expected source directory")?,
                )?)
            }
            "install" | "update" | "doctor" | "rollback" | "uninstall" if action.is_none() => {
                action = Some(a)
            }
            _ => return Err(format!("Unexpected argument {a}\n{HELP}").into()),
        }
    }
    let action = action.ok_or(HELP)?;
    if deps && action != "install" {
        return Err("--with-deps requires install".into());
    }
    if action != "install" && (backup || local.is_some()) {
        return Err("--source and --backup-existing require install".into());
    }
    unsafe extern "C" {
        fn geteuid() -> u32;
        fn umask(mask: u32) -> u32;
    }
    // Process-local mask for private backups, before any filesystem writes.
    unsafe {
        if geteuid() == 0 {
            return Err("Run as your desktop user".into());
        }
        umask(0o077);
    }
    let home = xdg("HOME", PathBuf::new())?;
    let config = xdg("XDG_CONFIG_HOME", home.join(".config"))?;
    let state = xdg("XDG_STATE_HOME", home.join(".local/state"))?.join("aurashell");
    let base = state.join("cli");
    let app = Install {
        config,
        state: base.join("active"),
    };
    if NAMES.iter().any(|n| base.starts_with(app.config.join(n))) || app.config.starts_with(&base) {
        return Err("Overlapping configuration and backup directories".into());
    }
    say(
        "◆",
        format!("Aura · {action}{}", if dry { " · dry run" } else { "" }),
    );
    if action == "doctor" {
        doctor()?;
        if present(&app.state)? {
            app.check()?;
            say("✓", "Managed links intact")
        } else {
            say("·", "No CLI installation")
        }
        return Ok(());
    }
    let _guard = if dry {
        None
    } else {
        fs::create_dir_all(&base)?;
        let file = fs::File::options()
            .create(true)
            .append(true)
            .open(state.join("install.lock"))?;
        file.try_lock()?;
        Some(file)
    };
    let installed = present(&app.state)?;
    if action == "uninstall" || action == "rollback" && !installed {
        if !installed {
            say("·", "No CLI installation");
            return Ok(());
        }
        return app.restore(dry);
    }
    if installed {
        app.check()?;
        if action == "install" {
            if deps {
                requirements(true, dry)?
            }
            say("✓", "Already installed");
            return Ok(());
        }
        let current = fs::read_link(app.link())?;
        if !current.starts_with(&base) {
            return Err("Unexpected generation path".into());
        }
        if action == "rollback" {
            let prev = current.parent().unwrap().join("previous");
            if !present(&prev)? {
                return app.restore(dry);
            }
            let target = fs::read_link(prev)?;
            if !target.starts_with(&base) || !NAMES.iter().all(|n| target.join(n).is_dir()) {
                return Err("Invalid previous generation".into());
            }
            say("↶", target.display());
            if !dry {
                app.activate(&target)?
            }
            return Ok(());
        }
        doctor()?;
        if !git(
            &current,
            &["status", "--porcelain", "--untracked-files=normal"],
        )?
        .is_empty()
        {
            return Err(format!(
                "Local changes in {}. Preserve them before updating.",
                current.display()
            )
            .into());
        }
        if git(&current, &["rev-parse", "HEAD"])? != git(&current, &["rev-parse", "origin/HEAD"])? {
            return Err("Managed checkout revision changed locally".into());
        }
        let source = git(&current, &["remote", "get-url", "origin"])?;
        if source != include_str!("../origin").trim() && !Path::new(&source).is_absolute() {
            return Err("Unexpected update origin".into());
        }
        say(
            "[1/3]",
            format!("Check {} against upstream HEAD", current.display()),
        );
        if dry {
            return Ok(());
        }
        let head = git(&current, &["rev-parse", "HEAD"])?;
        if git(&current, &["ls-remote", "--exit-code", "origin", "HEAD"])?
            .split_whitespace()
            .next()
            == Some(&head)
        {
            say("✓", "Up to date");
            return Ok(());
        }
        say("[2/3]", "Prepare new generation");
        let tree = prepare(&base, &source, Some(&current))?;
        app.check()?;
        app.activate(&tree)?;
    } else {
        if action != "install" {
            return Err("Run aura install first".into());
        }
        let source = match &local {
            Some(p) => p.to_str().ok_or("Expected UTF-8 source path")?,
            None => include_str!("../origin").trim(),
        };
        say(
            "[1/3]",
            format!("Source {source} · recovery {}", app.state.display()),
        );
        app.preflight(backup)?;
        requirements(deps, dry)?;
        if let Some(path) = &local
            && !(deps && dry)
        {
            git(path, &["rev-parse", "--verify", "HEAD"])?;
        }
        if dry {
            return Ok(());
        }
        say("[2/3]", "Fetch and validate configuration");
        let tree = prepare(&base, source, None)?;
        app.preflight(backup)?;
        if let Err(e) = app.attach(&tree, backup) {
            if app.state.join("config").is_symlink() {
                app.restore(false)
                    .map_err(|r| format!("{e}. Recovery: {r}"))?
            }
            return Err(e);
        }
    }
    say(
        "[3/3]",
        format!("Active · {}", fs::read_link(app.link())?.display()),
    );
    Ok(())
}
fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            say("×", e);
            ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn restore_checks_every_target_before_unlinking() -> Result<()> {
        let base = env::temp_dir().join(format!("aura-test-{}", stamp()));
        fs::create_dir(&base)?;
        let app = Install {
            config: base.join("config"),
            state: base.join("active"),
        };
        let tree = base.join("tree");
        for name in NAMES {
            fs::create_dir_all(tree.join(name))?
        }
        fs::create_dir_all(app.config.join("kitty"))?;
        fs::write(app.config.join("kitty/prefs"), "mine")?;
        symlink("../missing", app.config.join("nvim"))?;
        assert!(app.preflight(false).is_err());
        app.attach(&tree, true)?;
        app.restore(true)?;
        app.check()?;
        let changed = app.config.join("hypr");
        fs::remove_file(&changed)?;
        fs::write(&changed, "later")?;
        assert!(app.restore(false).is_err());
        assert!(app.owned("btop"));
        fs::remove_file(changed)?;
        app.restore(false)?;
        assert_eq!(fs::read_to_string(app.config.join("kitty/prefs"))?, "mine");
        assert_eq!(
            fs::read_link(app.config.join("nvim"))?,
            Path::new("../missing")
        );
        assert!(!present(&app.config.join("btop"))?);
        fs::remove_dir_all(base)?;
        Ok(())
    }
}
