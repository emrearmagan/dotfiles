/**
 * Hooks Extension
 *
 * Sends pi's status (working, needs you, idle, closed) to
 * ~/.config/scripts/agent-status-hook, which shows it in sketchybar.
 * Runs in the background and never blocks pi.
 */
import { spawn } from "node:child_process";
import { homedir } from "node:os";
import { join } from "node:path";

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const AGENT_STATUS_HOOK = join(homedir(), ".config", "scripts", "agent-status-hook");

export default function (pi: ExtensionAPI) {
	pi.on("input", () => send("working"));
	pi.on("agent_start", () => send("working"));
	pi.on("tool_execution_start", () => send("working"));
	pi.on("agent_end", () => send("idle"));
	pi.on("session_shutdown", (event) => send((event as { reason?: string } | undefined)?.reason === "quit" ? "close" : "idle"));
	pi.events.on("permissions:ui_prompt", () => send("attention"));
	pi.events.on("permissions:decision", () => send("working"));
}

function send(state: string): void {
	try {
		const child = spawn(AGENT_STATUS_HOOK, ["--provider", "pi", "--state", state], {
			env: {
				...process.env,
				AGENT_STATUS_ID: process.env.AGENT_STATUS_ID ?? String(process.pid),
			},
			stdio: "ignore",
			detached: true,
		});
		child.on("error", () => {});
		child.unref();
	} catch {
		// best-effort; never disrupt pi
	}
}
