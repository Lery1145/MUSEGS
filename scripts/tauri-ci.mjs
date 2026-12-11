// Pembungkus CLI Tauri: meneruskan argumen & kode keluar apa adanya.
// Di CI, bila build gagal, ekor output ditulis sebagai anotasi ::error::
// dan ringkasan job supaya sebab gagal terlihat tanpa membuka log penuh.
import { spawn } from "node:child_process";
import { appendFileSync, existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const bin = join(root, "node_modules", ".bin", "tauri");
const cmd = existsSync(bin) ? bin : "tauri";

const child = spawn(cmd, process.argv.slice(2), {
  cwd: root,
  env: process.env,
  stdio: ["inherit", "pipe", "pipe"],
});

const tail = [];
const keep = (chunk, out) => {
  out.write(chunk);
  for (const line of chunk.toString().split(/\r?\n/)) {
    if (line.trim()) tail.push(line);
  }
  while (tail.length > 8000) tail.shift();
};
child.stdout.on("data", (c) => keep(c, process.stdout));
child.stderr.on("data", (c) => keep(c, process.stderr));

child.on("error", (err) => {
  console.error(`tauri-ci: gagal menjalankan CLI Tauri: ${err.message}`);
  process.exit(1);
});

child.on("close", (code) => {
  const exit = code ?? 1;
  if (exit !== 0 && process.env.GITHUB_ACTIONS) {
    const esc = (s) =>
      s.replace(/%/g, "%25").replace(/\r/g, "%0D").replace(/\n/g, "%0A");
    const pat = /(^|\s)e: |error:|FAILED|What went wrong|Execution failed|Compilation error|Unresolved reference|Type mismatch|Cannot access|overload|jvm signature|panicked|undefined reference/i;
    const picked = [];
    tail.forEach((line, i) => {
      if (pat.test(line)) picked.push(...tail.slice(i, i + 4));
    });
    const lines = [...new Set(picked.length ? picked : tail.slice(-40))];
    // Anotasi publik dibatasi jumlahnya: kemas per ~1400 karakter.
    let chunk = "";
    for (const line of lines) {
      if ((chunk + line).length > 1400 && chunk) {
        console.log(`::error title=Tauri build::${esc(chunk)}`);
        chunk = "";
      }
      chunk += (chunk ? "\n" : "") + line;
    }
    if (chunk) console.log(`::error title=Tauri build::${esc(chunk)}`);
    if (process.env.GITHUB_STEP_SUMMARY) {
      try {
        appendFileSync(
          process.env.GITHUB_STEP_SUMMARY,
          `\n## Tauri build gagal (exit ${exit})\n\n\`\`\`\n${tail.slice(-120).join("\n")}\n\`\`\`\n`,
        );
      } catch {
        // ringkasan hanya bantuan diagnosis
      }
    }
  }
  process.exit(exit);
});
