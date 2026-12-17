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
        let unlisteners: Array<() => void> = [];
        let disposed = false;

        Promise.all([
            listen<string>("sidecar-message", (event) => {
                console.log("[Swift]", event.payload);
            }),

            listen<string>("sidecar-exited", (event) => {
                console.log("[Rust]", event.payload);
            }),
        ]).then((listeners) => {
            if (disposed) {
                listeners.forEach((unlisten) => unlisten());
            } else {
                unlisteners = listeners;
            }
        });

        return () => {
            disposed = true;
            unlisteners.forEach((unlisten) => unlisten());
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
