#!/usr/bin/env bun
// Compress an image currently on the Wayland clipboard to WebP with cwebp
// and copy a text/uri-list pointing at the compressed file to the clipboard.
//
// Usage:
//   clipboard-compress [-q <quality>] [--keep] [--quiet]

import { spawnSync } from "node:child_process";
import { mkdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import { performance } from "node:perf_hooks";
import { fileURLToPath, pathToFileURL } from "node:url";

const DEFAULT_QUALITY = 60;
const OUT_DIR = "/tmp/compressed";

// Preferred image MIME types, in priority order.
const PREFERRED_TYPES = [
  "image/png",
  "image/jpeg",
  "image/webp",
  "image/bmp",
  "image/tiff",
  "image/gif",
  "image/x-bmp",
  "image/x-MS-bmp",
  "image/x-icon",
  "image/x-ico",
];

function parseArgs(argv) {
  const opts = { quality: DEFAULT_QUALITY, keep: false, quiet: false, stdin: false };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === "-h" || arg === "--help") {
      opts.help = true;
    } else if (arg === "-q" || arg === "--quality") {
      const raw = argv[++i];
      if (raw === undefined) throw new Error(`${arg} requires a value`);
      const q = Number(raw);
      if (!Number.isInteger(q) || q < 0 || q > 100) {
        throw new Error(`quality must be an integer in 0..100, got: ${raw}`);
      }
      opts.quality = q;
    } else if (arg === "--keep") {
      opts.keep = true;
    } else if (arg === "--quiet") {
      opts.quiet = true;
    } else if (arg === "--stdin") {
      opts.stdin = true;
    } else {
      throw new Error(`unknown option: ${arg}`);
    }
  }
  return opts;
}

function run(cmd, args, input) {
  return spawnSync(cmd, args, {
    input,
    maxBuffer: 256 * 1024 * 1024,
  });
}

function fail(msg) {
  console.error(`clipboard-compress: ${msg}`);
  return 1;
}

function humanSize(n) {
  if (n >= 1024 * 1024) return `${(n / (1024 * 1024)).toFixed(2)} MiB`;
  if (n >= 1024) return `${(n / 1024).toFixed(1)} KiB`;
  return `${n} B`;
}

function notify(title, body) {
  const res = run("notify-send", ["-a", "clipboard-compress", "-t", "4000", title, body]);
  if (res.error || res.status !== 0) {
    const stderr = res.stderr?.toString().trim() || res.error?.message || "unknown error";
    console.error(`clipboard-compress: notify-send failed: ${stderr}`);
  }
}

function listTypes() {
  const res = run("wl-paste", ["--list-types"]);
  if (res.error || res.status !== 0) {
    const stderr = res.stderr?.toString().trim() || res.error?.message || "unknown error";
    throw new Error(`wl-paste --list-types failed: ${stderr}`);
  }
  return res.stdout
    .toString()
    .split(/\r?\n/)
    .map((s) => s.trim())
    .filter(Boolean);
}

function pickImageType(types) {
  for (const pref of PREFERRED_TYPES) {
    const hit = types.find((t) => t.toLowerCase() === pref.toLowerCase());
    if (hit) return hit;
  }
  return (
    types.find(
      (t) =>
        t.toLowerCase().startsWith("image/") &&
        t.toLowerCase() !== "image/svg+xml"
    ) ?? null
  );
}

// When the clipboard holds a copied file (e.g. from a file manager), there is
// no image/* target; instead the file URI is exposed via text/uri-list.
// Read the first local image file referenced there.
function readImageFromUriList(types) {
  const uriType = types.find((t) => t.toLowerCase() === "text/uri-list");
  if (!uriType) return null;

  const pasted = run("wl-paste", ["--type", uriType]);
  if (pasted.error || pasted.status !== 0) return null;

  const lines = pasted.stdout
    .toString()
    .split(/\r?\n/)
    .map((s) => s.trim())
    .filter((s) => s && !s.startsWith("#"));

  for (const line of lines) {
    let path;
    try {
      const url = new URL(line);
      if (url.protocol !== "file:") continue;
      path = fileURLToPath(url);
    } catch {
      continue;
    }

    try {
      if (!statSync(path).isFile()) continue;
    } catch {
      continue;
    }

    const probe = run("file", ["-b", "--mime-type", "--", path]);
    const mime = probe.status === 0 ? probe.stdout.toString().trim() : "";
    const lower = mime.toLowerCase();
    if (!lower.startsWith("image/") || lower === "image/svg+xml") continue;

    try {
      return { type: mime, data: readFileSync(path), path };
    } catch {
      continue;
    }
  }

  return null;
}

function main() {
  let opts;
  try {
    opts = parseArgs(process.argv.slice(2));
  } catch (err) {
    console.error(`clipboard-compress: ${err.message}`);
    console.error("Try 'clipboard-compress --help'.");
    return 2;
  }

  if (opts.help) {
    console.log(
      `Usage: clipboard-compress [-q <quality>] [--keep] [--quiet] [--stdin]\n\n` +
        `Read an image from the clipboard, compress it with cwebp into\n` +
        `${OUT_DIR}/<timestamp>.webp, then copy its file URI to the clipboard\n` +
        `as text/uri-list.\n\n` +
        `Options:\n` +
        `  -q, --quality <0-100>  cwebp lossy quality (default ${DEFAULT_QUALITY})\n` +
        `  --keep                 Write the file but do not modify the clipboard\n` +
        `  --quiet                Suppress status output\n` +
        `  --stdin                Read image bytes from stdin instead of the clipboard\n` +
        `  -h, --help             Show this help`
    );
    return 0;
  }

  if (!process.env.WAYLAND_DISPLAY) {
    return fail("WAYLAND_DISPLAY is not set; this tool requires a Wayland session.");
  }

  // Drain piped stdin when not in --stdin mode, so an upstream producer (e.g.
  // `wl-paste | clipboard-compress`) does not hit EPIPE.
  if (!opts.stdin && !process.stdin.isTTY) {
    try {
      readFileSync(0);
    } catch {
      // ignore
    }
  }

  let type;
  let input;

  if (opts.stdin) {
    input = readFileSync(0);
    if (!input || input.length === 0) {
      return fail("stdin returned no image data");
    }
    const probe = run("file", ["-b", "--mime-type", "-"], input);
    type = probe.status === 0 ? probe.stdout.toString().trim() : "application/octet-stream";
    if (!type.toLowerCase().startsWith("image/")) {
      return fail(`stdin data is not an image (detected type: ${type})`);
    }
  } else {
    let types;
    try {
      types = listTypes();
    } catch (err) {
      return fail(err.message);
    }

    type = pickImageType(types);
    if (!type) {
      const fileImage = readImageFromUriList(types);
      if (fileImage) {
        type = fileImage.type;
        input = fileImage.data;
      } else {
        return fail(
          `clipboard does not contain an image. Available types: ${
            types.length ? types.join(", ") : "(empty clipboard)"
          }`
        );
      }
    } else {
      const pasted = run("wl-paste", ["--type", type]);
      if (pasted.error || pasted.status !== 0) {
        const stderr = pasted.stderr?.toString().trim() || pasted.error?.message || "unknown error";
        return fail(`failed to read clipboard (${type}): ${stderr}`);
      }
      input = pasted.stdout;
      if (!input || input.length === 0) {
        return fail(`clipboard returned empty data for ${type}`);
      }
    }
  }

  mkdirSync(OUT_DIR, { recursive: true });
  const outPath = join(OUT_DIR, `${Date.now()}.webp`);

  const cwebpArgs = ["-quiet", "-q", String(opts.quality), "-o", outPath, "--", "-"];
  const started = performance.now();
  const enc = run("cwebp", cwebpArgs, input);
  const elapsed = performance.now() - started;
  if (enc.error || enc.status !== 0) {
    const stderr = enc.stderr?.toString().trim() || enc.error?.message || "unknown error";
    return fail(`cwebp failed: ${stderr}`);
  }

  const outSize = statSync(outPath).size;

  const summary = `${type} (${humanSize(input.length)}) → WebP (${humanSize(outSize)}, q=${opts.quality})`;

  if (!opts.keep) {
    if (outSize >= input.length) {
      if (!opts.quiet) {
        console.error(
          `clipboard-compress: compressed result (${(outSize / 1024).toFixed(1)} KiB) is not smaller than original (${(input.length / 1024).toFixed(1)} KiB); clipboard left unchanged.`
        );
      }
      notify("图像压缩完成（未变小）", `${summary}；剪贴板保持不变`);
      return 0;
    }
    const uriList = `${pathToFileURL(outPath).href}\r\n`;
    const cop = run("wl-copy", ["--type", "text/uri-list"], Buffer.from(uriList));
    if (cop.error || cop.status !== 0) {
      const stderr = cop.stderr?.toString().trim() || cop.error?.message || "unknown error";
      return fail(`wl-copy failed: ${stderr}`);
    }
    notify("图像压缩成功", `${summary}；已复制文件路径到剪贴板`);
  } else {
    notify("图像压缩完成", `${summary}；剪贴板保持不变`);
  }

  if (!opts.quiet) {
    const kb = (n) => `${(n / 1024).toFixed(1)} KiB`;
    console.log(
      `clipboard-compress: ${type} (${kb(input.length)}) -> ${outPath} (${kb(
        outSize
      )}, q=${opts.quality}, ${elapsed.toFixed(0)} ms)` +
        (opts.keep ? " [clipboard unchanged]" : " [copied file URI to clipboard]")
    );
  }
  return 0;
}

process.exit(main());
