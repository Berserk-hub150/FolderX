use std::{env, process::Command};
type R<T = String> = Result<T, Box<dyn std::error::Error>>;
fn main() {
    let args: Vec<_> = env::args().skip(1).collect();
    if args.is_empty() || args[0] == "--help" {
        println!("{}", include_str!("../usage.txt"));
        return;
    }
    match run(&args) {
        Ok(s) => println!("{}", s),
        Err(e) => {
            eprintln!("Error: {e}");
            std::process::exit(1)
        }
    }
}
fn arg(a: &[String], i: usize) -> R<&str> {
    Ok(a.get(i)
        .filter(|v| !v.trim().is_empty())
        .ok_or("Missing input. See --help")?)
}
#[allow(dead_code)]
fn call(tool: &str, args: &[&str]) -> R {
    let out = Command::new(tool)
        .args(args)
        .output()
        .map_err(|e| format!("{tool}: {e}"))?;
    let msg = format!(
        "{}{}",
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr)
    );
    if !out.status.success() {
        return Err(format!("{tool} {}: {msg}", out.status).into());
    }
    Ok(if msg.trim().is_empty() {
        format!("{tool} completed")
    } else {
        msg
    })
}
#[cfg(test)]
mod basic {
    use super::*;
    #[test]
    fn missing_input() {
        assert!(arg(&[], 1).is_err());
        assert!(arg(&[" ".into()], 0).is_err())
    }
    #[test]
    fn unknown() {
        assert!(run(&["invalid-action".into()]).is_err())
    }
}

use std::{fs, path::PathBuf};
fn rank(s: &str, q: &str) -> Option<usize> {
    let lower = s.to_lowercase();
    let mut it = lower.chars().enumerate();
    let mut score = 0;
    for c in q.to_lowercase().chars() {
        score += it.find(|(_, x)| *x == c)?.0
    }
    Some(score)
}
fn run(a: &[String]) -> R {
    let p = PathBuf::from(env::var("HOME")?).join(".folderx-favorites");
    let mut items: Vec<String> = match fs::read_to_string(&p) {
        Ok(s) => s.lines().map(String::from).collect(),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => vec![],
        Err(e) => return Err(e.into()),
    };
    match a[0].as_str() {
        "add" | "forget" | "open" | "dialog" => {
            let path = PathBuf::from(arg(a, 1)?).canonicalize()?;
            let s = path.to_str().ok_or("Invalid path")?;
            if !path.is_dir() || s.contains(['\n', '\r']) {
                return Err("Select a folder".into());
            }
            if a[0] == "open" {
                return call("open", &[s]);
            }
            if a[0] == "dialog" {
                return call(
                    "osascript",
                    &[
                        "-e",
                        r#"on run argv
set folderPath to item 1 of argv
delay 4
tell application "System Events"
set frontApp to first application process whose frontmost is true
tell frontApp
if not (exists sheet 1 of window 1) then error "Focus a file dialog"
keystroke "g" using {command down, shift down}
delay 0.4
keystroke folderPath
end tell
end tell
end run"#,
                        "--",
                        s,
                    ],
                );
            }
            items.retain(|i| i != s);
            if a[0] == "add" {
                items.insert(0, s.into())
            }
            let tmp = p.with_extension(format!("{}.tmp", std::process::id()));
            fs::write(&tmp, items.join("\n"))?;
            fs::rename(tmp, p)?
        }
        "search" => {
            let q = arg(a, 1)?;
            items.retain(|s| rank(s, q).is_some());
            items.sort_by_key(|s| rank(s, q))
        }
        "list" => (),
        _ => return Err("Unknown operation".into()),
    }
    Ok(if items.is_empty() {
        "No folders".into()
    } else {
        items.join("\n")
    })
}
#[test]
fn fuzzy() {
    assert!(rank("/Users/Documents", "doc").is_some());
    assert_eq!(rank("abc", "ba"), None)
}
