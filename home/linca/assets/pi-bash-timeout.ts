/**
 * Bash Timeout Guard
 *
 * 内置 bash 工具执行前，如果调用方没有给出 `timeout`，就补上默认值；
 * 该调用因超时被杀后，在结果里追加提醒，要求 agent 重新考虑这条命令。
 */

import { type ExtensionAPI, isToolCallEventType } from "@earendil-works/pi-coding-agent";

const DEFAULT_BASH_TIMEOUT_SECONDS = 3;

/** 仅记录「默认值是我们补的」那些调用，显式给出 timeout 的调用不记录 */
const injectedTimeouts = new Map<string, number>();

const TIMEOUT_PATTERN = /timed out/i;

export default function (pi: ExtensionAPI) {
	pi.on("tool_call", (event) => {
		if (!isToolCallEventType("bash", event)) return;

		if (event.input.timeout === undefined || event.input.timeout === null) {
			event.input.timeout = DEFAULT_BASH_TIMEOUT_SECONDS;
			injectedTimeouts.set(event.toolCallId, DEFAULT_BASH_TIMEOUT_SECONDS);
		}
	});

	pi.on("tool_result", (event, ctx) => {
		if (!isToolCallEventType("bash", event)) return;

		const injected = injectedTimeouts.get(event.toolCallId);
		if (injected === undefined) return;
		injectedTimeouts.delete(event.toolCallId);

		const text = event.content
			.flatMap((part) => (part.type === "text" ? [part.text] : []))
			.join("\n");
		if (!event.isError || !TIMEOUT_PATTERN.test(text)) return;

		const reminder = [
			`NOTE: this command was killed by the ${injected}s timeout that the harness injected because the call did not specify one.`,
			"Before retrying, decide deliberately: does the command really need more than that, or did you simply forget to budget for its runtime?",
			"If it legitimately needs longer, retry with an explicit `timeout` in seconds. If not, consider a faster approach or a cheaper check.",
		].join(" ");

		if (ctx.hasUI) {
			ctx.ui.notify(`Command killed by injected ${injected}s timeout`, "warning");
		}

		return {
			content: [...event.content, { type: "text" as const, text: `\n\n${reminder}` }],
		};
	});
}
