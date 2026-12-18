import { useEffect } from "react";
import { invoke } from "@tauri-apps/api/core";
import "./App.css";
import { listen } from "@tauri-apps/api/event";

async function startSidecar() {
    try {
        const pid = await invoke<number>("start_sidecar");
        console.log("Sidecar started. PID:", pid);
    } catch (error) {
        console.error("Start failed:", error);
    }
}

async function pingSidecar() {
    try {
        await invoke("ping_sidecar");
        console.log("Ping sent");
    } catch (error) {
        console.error("Ping failed:", error);
    }
}

async function stopSidecar() {
    try {
        await invoke("stop_sidecar");
        console.log("Shutdown requested");
    } catch (error) {
        console.error("Stop failed:", error);
    }
}

function App() {
    useEffect(() => {
        let unlisten: (() => void) | undefined;
        let disposed = false;

        listen<string>("sidecar-message", (event) => {
            console.log("[React received from Rust]", event.payload);
        }).then((stopListening) => {
            if (disposed) {
                stopListening();
            } else {
                unlisten = stopListening;
            }
        });

        return () => {
            disposed = true;
            unlisten?.();
        };
    }, []);

    return (
        <main className="container">
            <h1>Welcome to Better ME</h1>

            <button onClick={() => void startSidecar()}>Start Sidecar</button>

            <button onClick={() => void pingSidecar()}>Ping Sidecar</button>

            <button onClick={() => void stopSidecar()}>Stop Sidecar</button>
        </main>
    );
}

export default App;
