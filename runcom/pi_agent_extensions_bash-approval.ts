// NOT in use yet
import { type ExtensionAPI, isToolCallEventType } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
    const blockedNetwork = /\b(curl|wget|nc|netcat|ssh|scp|sftp)\b/i;

    pi.on("tool_call", async (event, ctx) => {
        if (!isToolCallEventType("bash", event)) return undefined;

        const cmd = event.input.command;

        // 1. Always block outbound network utilities
        if (blockedNetwork.test(cmd)) {
            return { block: true, reason: "Network commands are blocked by bash-approval.ts" };
        }

        // 2. Fail closed if running headless without a UI
        if (!ctx.hasUI) {
            return { block: true, reason: "Blocked: no interactive UI for approval" };
        }

        // 3. Prompt before running any bash or python command
        const ok = await ctx.ui.confirm("Approve Bash / Python Command?", cmd);
        if (!ok) {
            return { block: true, reason: "Blocked by user" };
        }

        return undefined;
    });
}