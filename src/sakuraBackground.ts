// Latar animasi MUSEGS: malam berbintang, meteor berjatuhan, Gunung Fuji,
// danau dengan pantulan, bukit pohon sakura lebat, kelopak berguguran
// tertiup angin. Semua digambar sendiri dengan canvas, tanpa aset gambar
// orang lain. Hemat baterai: berhenti saat aplikasi tersembunyi dan
// menghormati prefers-reduced-motion (gambar satu frame diam).

type Star = { x: number; y: number; r: number; phase: number; speed: number };
type Petal = {
  x: number; y: number; size: number; angle: number; spin: number;
  fall: number; sway: number; phase: number; hue: number;
};
type Meteor = { x: number; y: number; vx: number; vy: number; life: number; maxLife: number };
type Blossom = { x: number; y: number; r: number; shade: number };

let started = false;

export function initSakuraBackground(): void {
  if (started || typeof document === "undefined") return;
  started = true;
  const canvas = document.createElement("canvas");
  canvas.id = "sakura-bg";
  canvas.setAttribute("aria-hidden", "true");
  canvas.setAttribute("data-sakura-background", "animasi sakura fuji meteor");
  document.body.prepend(canvas);
  const ctx = canvas.getContext("2d");
  if (!ctx) return;

  const reduced = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;
  let w = 0;
  let h = 0;
  let stars: Star[] = [];
  let petals: Petal[] = [];
  let blossoms: Blossom[] = [];
  let meteors: Meteor[] = [];
  let raf = 0;
  let running = false;
  let nextMeteor = 1200;

  const rand = (a: number, b: number) => a + Math.random() * (b - a);

  function buildScene(): void {
    stars = Array.from({ length: Math.min(220, Math.floor(w / 3)) }, () => ({
      x: Math.random() * w,
      y: Math.random() * h * 0.62,
      r: rand(0.5, 1.8),
      phase: rand(0, Math.PI * 2),
      speed: rand(0.6, 2.2),
    }));
    petals = Array.from({ length: 42 }, () => ({
      x: Math.random() * w,
      y: Math.random() * h,
      size: rand(4, 9),
      angle: rand(0, Math.PI * 2),
      spin: rand(-1.6, 1.6),
      fall: rand(18, 46),
      sway: rand(14, 42),
      phase: rand(0, Math.PI * 2),
      hue: rand(0, 1),
    }));
    // Rumpun bunga sakura lebat di sekitar tajuk pohon (kiri) dan semak bukit.
    blossoms = [];
    const cx = w * 0.24;
    const cy = h * 0.66;
    for (let i = 0; i < 260; i++) {
      const a = rand(0, Math.PI * 2);
      const d = Math.pow(Math.random(), 0.55);
      blossoms.push({
        x: cx + Math.cos(a) * d * w * 0.34,
        y: cy + Math.sin(a) * d * h * 0.13 - d * h * 0.03,
        r: rand(7, 22),
        shade: Math.random(),
      });
    }
    for (let i = 0; i < 90; i++) {
      blossoms.push({
        x: rand(-20, w * 0.72),
        y: h * rand(0.78, 0.9),
        r: rand(5, 14),
        shade: Math.random(),
      });
    }
  }

  function resize(): void {
    const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
    w = window.innerWidth;
    h = window.innerHeight;
    canvas.width = Math.floor(w * dpr);
    canvas.height = Math.floor(h * dpr);
    canvas.style.width = `${w}px`;
    canvas.style.height = `${h}px`;
    ctx!.setTransform(dpr, 0, 0, dpr, 0, 0);
    buildScene();
    if (reduced) draw(performance.now(), 0);
  }

  function drawFuji(cx: number, baseY: number, width: number, height: number, alpha: number): void {
    const topY = baseY - height;
    const grad = ctx!.createLinearGradient(0, topY, 0, baseY);
    grad.addColorStop(0, `rgba(70,84,140,${alpha})`);
    grad.addColorStop(1, `rgba(24,30,66,${alpha})`);
    ctx!.fillStyle = grad;
    ctx!.beginPath();
    ctx!.moveTo(cx - width / 2, baseY);
    ctx!.quadraticCurveTo(cx - width * 0.2, baseY - height * 0.72, cx - width * 0.075, topY);
    ctx!.lineTo(cx + width * 0.075, topY);
    ctx!.quadraticCurveTo(cx + width * 0.2, baseY - height * 0.72, cx + width / 2, baseY);
    ctx!.closePath();
    ctx!.fill();
    // Tudung salju
    ctx!.fillStyle = `rgba(245,248,255,${alpha})`;
    ctx!.beginPath();
    const snowY = topY + height * 0.2;
    ctx!.moveTo(cx - width * 0.075, topY);
    ctx!.lineTo(cx + width * 0.075, topY);
    ctx!.lineTo(cx + width * 0.16, snowY);
    ctx!.quadraticCurveTo(cx + width * 0.08, snowY - height * 0.045, cx + width * 0.03, snowY);
    ctx!.quadraticCurveTo(cx - width * 0.02, snowY - height * 0.06, cx - width * 0.07, snowY);
    ctx!.quadraticCurveTo(cx - width * 0.12, snowY - height * 0.04, cx - width * 0.16, snowY);
    ctx!.closePath();
    ctx!.fill();
  }

  function draw(now: number, dt: number): void {
    const t = now / 1000;
    // Langit malam
    const sky = ctx!.createLinearGradient(0, 0, 0, h);
    sky.addColorStop(0, "#070b26");
    sky.addColorStop(0.45, "#141a44");
    sky.addColorStop(0.72, "#3a2a5e");
    sky.addColorStop(0.86, "#6d3a63");
    sky.addColorStop(1, "#1a1433");
    ctx!.fillStyle = sky;
    ctx!.fillRect(0, 0, w, h);

    // Bintang berkelip
    for (const s of stars) {
      const tw = 0.45 + 0.55 * (0.5 + 0.5 * Math.sin(t * s.speed + s.phase));
      ctx!.globalAlpha = tw;
      ctx!.fillStyle = "#ffffff";
      ctx!.beginPath();
      ctx!.arc(s.x, s.y, s.r, 0, Math.PI * 2);
      ctx!.fill();
    }
    ctx!.globalAlpha = 1;

    // Bulan sabit bercahaya
    const moonX = w * 0.82;
    const moonY = h * 0.13;
    const glow = ctx!.createRadialGradient(moonX, moonY, 4, moonX, moonY, 90);
    glow.addColorStop(0, "rgba(255,244,200,0.5)");
    glow.addColorStop(1, "rgba(255,244,200,0)");
    ctx!.fillStyle = glow;
    ctx!.fillRect(moonX - 90, moonY - 90, 180, 180);
    ctx!.fillStyle = "#fdf6d8";
    ctx!.beginPath();
    ctx!.arc(moonX, moonY, 22, 0, Math.PI * 2);
    ctx!.fill();
    ctx!.fillStyle = "#10163c";
    ctx!.beginPath();
    ctx!.arc(moonX + 11, moonY - 5, 19, 0, Math.PI * 2);
    ctx!.fill();

    // Meteor berjatuhan
    if (!reduced) {
      nextMeteor -= dt * 1000;
      if (nextMeteor <= 0) {
        meteors.push({
          x: rand(w * 0.25, w * 1.05),
          y: rand(-10, h * 0.3),
          vx: -rand(260, 460),
          vy: rand(170, 300),
          life: 0,
          maxLife: rand(0.8, 1.5),
        });
        nextMeteor = rand(1400, 4200);
      }
    }
    meteors = meteors.filter((m) => m.life < m.maxLife);
    for (const m of meteors) {
      m.life += dt;
      m.x += m.vx * dt;
      m.y += m.vy * dt;
      const fade = Math.sin((m.life / m.maxLife) * Math.PI);
      const tail = 0.22;
      const grad = ctx!.createLinearGradient(m.x, m.y, m.x - m.vx * tail, m.y - m.vy * tail);
      grad.addColorStop(0, `rgba(255,255,255,${0.95 * fade})`);
      grad.addColorStop(0.35, `rgba(180,210,255,${0.55 * fade})`);
      grad.addColorStop(1, "rgba(180,210,255,0)");
      ctx!.strokeStyle = grad;
      ctx!.lineWidth = 2.4;
      ctx!.lineCap = "round";
      ctx!.beginPath();
      ctx!.moveTo(m.x, m.y);
      ctx!.lineTo(m.x - m.vx * tail, m.y - m.vy * tail);
      ctx!.stroke();
      ctx!.fillStyle = `rgba(255,255,255,${fade})`;
      ctx!.beginPath();
      ctx!.arc(m.x, m.y, 2.2, 0, Math.PI * 2);
      ctx!.fill();
    }

    const horizon = h * 0.74;
    // Gunung Fuji
    drawFuji(w * 0.66, horizon, w * 1.05, h * 0.34, 0.96);
    // Pegunungan jauh kiri
    ctx!.fillStyle = "rgba(20,24,58,0.85)";
    ctx!.beginPath();
    ctx!.moveTo(0, horizon);
    ctx!.quadraticCurveTo(w * 0.14, h * 0.56, w * 0.3, horizon);
    ctx!.closePath();
    ctx!.fill();

    // Danau
    const lake = ctx!.createLinearGradient(0, horizon, 0, h);
    lake.addColorStop(0, "#2a2a5e");
    lake.addColorStop(0.35, "#1c2150");
    lake.addColorStop(1, "#0c1030");
    ctx!.fillStyle = lake;
    ctx!.fillRect(0, horizon, w, h - horizon);
    // Pantulan Fuji di danau (terbalik, samar, bergelombang)
    ctx!.save();
    ctx!.translate(0, horizon * 2);
    ctx!.scale(1, -0.42);
    drawFuji(w * 0.66, horizon, w * 1.05, h * 0.34, 0.2);
    ctx!.restore();
    // Kilau pantulan bintang/bulan di air
    for (let i = 0; i < 46; i++) {
      const yy = horizon + 6 + ((i * 37) % Math.max(10, h - horizon - 14));
      const xx = ((i * 173) % Math.max(10, w)) + Math.sin(t * 1.6 + i) * 7;
      const len = 8 + ((i * 29) % 30);
      ctx!.strokeStyle = `rgba(200,220,255,${0.1 + 0.16 * (0.5 + 0.5 * Math.sin(t * 2.2 + i * 1.7))})`;
      ctx!.lineWidth = 1.4;
      ctx!.beginPath();
      ctx!.moveTo(xx, yy);
      ctx!.lineTo(xx + len, yy);
      ctx!.stroke();
    }
    // Jalur cahaya bulan
    const moonPath = ctx!.createLinearGradient(0, horizon, 0, h);
    moonPath.addColorStop(0, "rgba(253,246,216,0.28)");
    moonPath.addColorStop(1, "rgba(253,246,216,0)");
    ctx!.fillStyle = moonPath;
    ctx!.beginPath();
    ctx!.moveTo(moonX - 14, horizon);
    ctx!.lineTo(moonX + 14, horizon);
    ctx!.lineTo(moonX + 44, h);
    ctx!.lineTo(moonX - 44, h);
    ctx!.closePath();
    ctx!.fill();

    // Bukit sakura di depan (kiri bawah)
    const hill = ctx!.createLinearGradient(0, h * 0.72, 0, h);
    hill.addColorStop(0, "#23204d");
    hill.addColorStop(1, "#100d2b");
    ctx!.fillStyle = hill;
    ctx!.beginPath();
    ctx!.moveTo(0, h);
    ctx!.lineTo(0, h * 0.8);
    ctx!.quadraticCurveTo(w * 0.28, h * 0.7, w * 0.58, h * 0.86);
    ctx!.quadraticCurveTo(w * 0.78, h * 0.95, w, h * 0.98);
    ctx!.lineTo(w, h);
    ctx!.closePath();
    ctx!.fill();

    // Batang & cabang pohon sakura
    ctx!.strokeStyle = "#241426";
    ctx!.lineCap = "round";
    const trunkX = w * 0.2;
    const trunkBase = h * 0.94;
    const trunkTop = h * 0.68;
    ctx!.lineWidth = Math.max(9, w * 0.028);
    ctx!.beginPath();
    ctx!.moveTo(trunkX, trunkBase);
    ctx!.quadraticCurveTo(trunkX - w * 0.03, h * 0.8, trunkX + w * 0.015, trunkTop);
    ctx!.stroke();
    const branches: Array<[number, number, number, number, number]> = [
      [trunkX + w * 0.01, h * 0.72, w * 0.02, h * 0.6, 6],
      [trunkX + w * 0.015, h * 0.7, w * 0.42, h * 0.58, 6],
      [trunkX + w * 0.01, h * 0.75, w * 0.5, h * 0.7, 5],
      [trunkX, h * 0.78, -w * 0.04, h * 0.7, 5],
      [trunkX + w * 0.015, trunkTop, w * 0.24, h * 0.52, 5],
    ];
    for (const [x1, y1, x2, y2, lw] of branches) {
      ctx!.lineWidth = lw;
      ctx!.beginPath();
      ctx!.moveTo(x1, y1);
      ctx!.quadraticCurveTo((x1 + x2) / 2, Math.min(y1, y2) - h * 0.03, x2, y2);
      ctx!.stroke();
    }

    // Bunga sakura lebat (berdenyut lembut tertiup angin)
    for (const b of blossoms) {
      const sway = Math.sin(t * 0.9 + b.x * 0.02 + b.y * 0.015) * 2.4;
      const pink = b.shade;
      ctx!.fillStyle =
        pink < 0.33
          ? "rgba(255,183,213,0.88)"
          : pink < 0.7
            ? "rgba(255,145,190,0.85)"
            : "rgba(244,114,182,0.8)";
      ctx!.beginPath();
      ctx!.arc(b.x + sway, b.y, b.r, 0, Math.PI * 2);
      ctx!.fill();
    }
    // Titik bunga terang
    ctx!.fillStyle = "rgba(255,230,242,0.75)";
    for (let i = 0; i < blossoms.length; i += 4) {
      const b = blossoms[i];
      const sway = Math.sin(t * 0.9 + b.x * 0.02) * 2.4;
      ctx!.beginPath();
      ctx!.arc(b.x + sway - b.r * 0.25, b.y - b.r * 0.25, Math.max(1.6, b.r * 0.28), 0, Math.PI * 2);
      ctx!.fill();
    }

    // Kelopak sakura berguguran tertiup angin
    for (const p of petals) {
      if (!reduced) {
        p.y += p.fall * dt;
        p.x += (26 + Math.sin(t * 1.3 + p.phase) * p.sway) * dt;
        p.angle += p.spin * dt;
        if (p.y > h + 14 || p.x > w + 20) {
          p.x = rand(-30, w * 0.55);
          p.y = rand(-40, h * 0.45);
        }
      }
      ctx!.save();
      ctx!.translate(p.x, p.y);
      ctx!.rotate(p.angle);
      ctx!.fillStyle = p.hue < 0.5 ? "rgba(255,192,220,0.92)" : "rgba(255,150,198,0.88)";
      ctx!.beginPath();
      ctx!.moveTo(0, -p.size);
      ctx!.quadraticCurveTo(p.size * 0.85, -p.size * 0.25, 0, p.size);
      ctx!.quadraticCurveTo(-p.size * 0.85, -p.size * 0.25, 0, -p.size);
      ctx!.fill();
      ctx!.restore();
    }
  }

  let last = performance.now();
  function frame(now: number): void {
    if (!running) return;
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    draw(now, dt);
    raf = requestAnimationFrame(frame);
  }
  function start(): void {
    if (running || reduced) return;
    running = true;
    last = performance.now();
    raf = requestAnimationFrame(frame);
  }
  function stop(): void {
    running = false;
    cancelAnimationFrame(raf);
  }

  resize();
  window.addEventListener("resize", resize);
  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState === "visible") start();
    else stop();
  });
  window.addEventListener("pagehide", stop);
  window.addEventListener("pageshow", start);
  start();
}
