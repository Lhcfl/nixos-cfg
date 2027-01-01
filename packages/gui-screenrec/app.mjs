#!/usr/bin/env node
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import os from "node:os";
import path from "node:path";

function pad(n) {
  return String(n).padStart(2, "0");
}

function timestamp(d = new Date()) {
  return (
    `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ` +
    `${pad(d.getHours())}-${pad(d.getMinutes())}-${pad(d.getSeconds())}`
  );
}

function runSlurp() {
  return new Promise((resolve, reject) => {
    const p = spawn("slurp", [], { stdio: ["ignore", "pipe", "inherit"] });
    let out = "";
    p.stdout.on("data", (chunk) => (out += chunk));
    p.on("error", reject);
    p.on("exit", (code) => {
      if (code === 0 && out.trim()) resolve(out.trim());
      else reject(new Error("已取消选择或 slurp 执行失败"));
    });
  });
}

async function notify(summary, body) {
  const p = spawn(
    "notify-send",
    ["-a", "gui-screenrec", "-t", "4000", summary, body],
    { stdio: "ignore" },
  );
  p.on("error", () => {});
}

function notifySaved(file) {
  return new Promise((resolve) => {
    const p = spawn(
      "notify-send",
      [
        "-a",
        "gui-screenrec",
        "-t",
        "8000",
        "-A",
        "default=打开视频",
        "录屏已保存",
        `${file}\n点击打开`,
      ],
      { stdio: ["ignore", "pipe", "inherit"] },
    );
    let out = "";
    p.stdout.on("data", (chunk) => (out += chunk));
    const onExit = () => {
      if (out.trim() === "default") {
        const opener = spawn("xdg-open", [file], {
          stdio: "ignore",
          detached: true,
        });
        opener.on("error", () => {});
        opener.unref();
      }
      resolve();
    };
    p.on("error", onExit);
    p.on("exit", onExit);
  });
}

async function main() {
  let geometry;
  try {
    geometry = await runSlurp();
  } catch (err) {
    console.error(String(err?.message ?? err));
    process.exit(1);
  }

  const videosDir =
    process.env.XDG_VIDEOS_DIR || path.join(os.homedir(), "Videos");
  const dir = path.join(videosDir, "Screenrecords");
  mkdirSync(dir, { recursive: true });
  const file = path.join(dir, `${timestamp()}.mp4`);

  const codec = process.env.WL_SCREENREC_CODEC || "hevc";
  const bitrate = process.env.WL_SCREENREC_BITRATE || "2 MB";
  const maxFps = process.env.WL_SCREENREC_MAX_FPS || "30";

  const rec = spawn(
    "wl-screenrec",
    [
      "-g",
      geometry,
      "-f",
      file,
      "--codec",
      codec,
      "-b",
      bitrate,
      "-m",
      maxFps,
    ],
    { stdio: ["ignore", "inherit", "inherit"] },
  );

  const recExit = new Promise((resolve) => {
    rec.on("error", (err) => resolve({ code: 1, error: err }));
    rec.on("exit", (code, signal) => resolve({ code, signal }));
  });

  let notif;
  const notifExit = new Promise((resolve) => {
    notif = spawn(
      "notify-send",
      [
        "-a",
        "gui-screenrec",
        "-t",
        "0",
        "-A",
        "stop=停止",
        "正在录屏",
        `点击“停止”结束录制\n${file}`,
      ],
      { stdio: ["ignore", "pipe", "inherit"] },
    );
    let out = "";
    notif.stdout.on("data", (chunk) => (out += chunk));
    notif.on("error", () => resolve(""));
    notif.on("exit", () => resolve(out.trim()));
  });

  let stopping = false;
  async function stop() {
    if (stopping) return;
    stopping = true;
    if (notif && notif.exitCode === null && !notif.killed) {
      notif.kill("SIGTERM");
    }
    if (rec.exitCode === null && !rec.killed) {
      rec.kill("SIGINT");
    }
    const r = await recExit;
    if (r.code === 0 || r.signal === "SIGINT") {
      console.error(`录屏已保存: ${file}`);
      await notifySaved(file);
    } else {
      console.error(`wl-screenrec 异常退出 (code=${r.code}, signal=${r.signal})`);
      await notify("录屏失败", `wl-screenrec 退出码 ${r.code ?? r.signal}`);
      process.exitCode = 1;
    }
  }

  process.on("SIGINT", () => stop());
  process.on("SIGTERM", () => stop());

  const first = await Promise.race([
    notifExit.then((action) => ({ kind: "notif", action })),
    recExit.then((r) => ({ kind: "rec", ...r })),
  ]);

  if (first.kind === "rec") {
    // 录制进程抢先结束（通常是错误）
    if (notif && notif.exitCode === null && !notif.killed) notif.kill("SIGTERM");
    if (first.code !== 0 && first.signal !== "SIGINT") {
      console.error(
        `wl-screenrec 异常退出 (code=${first.code}, signal=${first.signal})`,
      );
      process.exitCode = 1;
    }
  } else {
    await stop();
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
