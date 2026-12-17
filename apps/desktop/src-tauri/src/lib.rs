use std::sync::{Arc, Mutex};

use tauri::{AppHandle, Emitter, State};

use tauri_plugin_shell::{
    ShellExt,
    process::{CommandChild, CommandEvent},
};

#[derive(Default)]
struct SidecarState {
    child: Arc<Mutex<Option<CommandChild>>>,
}

#[tauri::command]
fn start_sidecar(app: AppHandle, state: State<'_, SidecarState>) -> Result<u32, String> {
    let mut slot = state.child.lock().map_err(|e| e.to_string())?;

    // Avoid starting multiple instances.
    if let Some(child) = slot.as_ref() {
        return Ok(child.pid());
    }

    // Find and launch the bundled sidecar.
    let command = app
        .shell()
        .sidecar("macos-sidecar")
        .map_err(|e| e.to_string())?;

    let (mut rx, child) = command.spawn().map_err(|e| e.to_string())?;

    let pid = child.pid();

    // Store the process handle.
    *slot = Some(child);

    drop(slot);

    // Keep a reference to shared process state.
    let child_state = Arc::clone(&state.child);

    // Read messages from Swift asynchronously.
    tauri::async_runtime::spawn(async move {
        while let Some(event) = rx.recv().await {
            match event {
                CommandEvent::Stdout(bytes) => {
                    let message = String::from_utf8_lossy(&bytes);

                    println!("[Swift stdout] {}", message.trim_end());

                    let _ = app.emit("sidecar-message", message.to_string());
                }

                CommandEvent::Stderr(bytes) => {
                    eprintln!(
                        "[Swift stderr] {}",
                        String::from_utf8_lossy(&bytes).trim_end()
                    );
                }

                CommandEvent::Terminated(payload) => {
                    eprintln!(
                        "[Rust] Swift sidecar terminated: code={:?}, signal={:?}",
                        payload.code, payload.signal
                    );

                    let _ = app.emit(
                        "sidecar-exited",
                        serde_json::json!({
                            "code": payload.code,
                            "signal": payload.signal
                        }),
                    );

                    if let Ok(mut slot) = child_state.lock() {
                        slot.take();
                    }

                    break;
                }

                CommandEvent::Error(error) => {
                    eprintln!("[Sidecar Error] {error}");
                }

                _ => {}
            }
        }
    });

    Ok(pid)
}

#[tauri::command]
fn ping_sidecar(state: State<'_, SidecarState>) -> Result<(), String> {
    let mut slot = state.child.lock().map_err(|e| e.to_string())?;

    let child = slot.as_mut().ok_or("Sidecar is not running")?;

    child
        .write(b"{\"action\":\"ping\"}\n")
        .map_err(|e| e.to_string())?;

    Ok(())
}

#[tauri::command]
fn stop_sidecar(state: State<'_, SidecarState>) -> Result<(), String> {
    let mut slot = state.child.lock().map_err(|e| e.to_string())?;

    let child = slot.as_mut().ok_or("Sidecar is not running")?;

    child
        .write(b"{\"action\":\"shutdown\"}\n")
        .map_err(|e| e.to_string())?;

    Ok(())
}

// Learn more about Tauri commands at https://tauri.app/develop/calling-rust/
#[tauri::command]
fn greet(name: &str) -> String {
    format!("Hello, {}! You've been greeted from Rust!", name)
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_shell::init())
        .plugin(tauri_plugin_opener::init())
        .manage(SidecarState::default())
        .invoke_handler(tauri::generate_handler![
            start_sidecar,
            ping_sidecar,
            stop_sidecar,
            greet
        ])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
