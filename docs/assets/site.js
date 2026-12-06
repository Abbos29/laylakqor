// Laylakqor site: language menu, menu bar clock, and snow that settles on the page's windows the way the app's
// snow settles on real ones.
(() => {
  "use strict";

  // Language: remember a choice, so the English page doesn't send this visitor back to their browser's language.
  for (const link of document.querySelectorAll("[data-lang]")) {
    link.addEventListener("click", () => {
      try { localStorage.setItem("laylakqor-lang", link.dataset.lang); } catch (e) { /* private mode */ }
    });
  }

  const menu = document.querySelector("details.menu");
  if (menu) {
    document.addEventListener("click", (event) => { if (menu.open && !menu.contains(event.target)) menu.open = false; });
    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && menu.open) { menu.open = false; menu.querySelector("summary").focus(); }
    });
  }

  const clock = document.querySelector(".clock");
  if (clock) {
    const locale = clock.dataset.locale;
    let format;
    try {
      format = new Intl.DateTimeFormat(locale, { weekday: "short", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" });
    } catch (e) {
      format = new Intl.DateTimeFormat(undefined, { hour: "2-digit", minute: "2-digit" });
    }
    // Some browsers have no Uzbek dates and print "M12": the menu bar spells them out itself.
    const uzbek = (date) => {
      const days = ["Ya", "Du", "Se", "Ch", "Pa", "Ju", "Sh"];
      const months = ["yan", "fev", "mar", "apr", "may", "iyn", "iyl", "avg", "sen", "okt", "noy", "dek"];
      const pad = (n) => String(n).padStart(2, "0");
      return `${days[date.getDay()]}, ${date.getDate()}-${months[date.getMonth()]}, ${pad(date.getHours())}:${pad(date.getMinutes())}`;
    };
    const tick = () => {
      const now = new Date();
      clock.textContent = locale === "uz" ? uzbek(now) : format.format(now);
      clock.dateTime = now.toISOString();
    };
    tick();
    setInterval(tick, 15000);
  }

  // Windows move by their title bars, as on a Mac. The one last moved comes to the front, and none goes above the
  // menu bar or wholly off the page.
  const MENU_BAR = 32;
  const stack = [...document.querySelectorAll(".window")];
  for (const win of stack) {
    const bar = win.querySelector(".titlebar");
    let grab = null;
    const offset = () => ({ x: parseFloat(win.dataset.dx) || 0, y: parseFloat(win.dataset.dy) || 0 });

    bar.addEventListener("pointerdown", (event) => {
      if (event.button !== 0) return;
      stack.splice(stack.indexOf(win), 1);
      stack.push(win);
      stack.forEach((w, k) => { w.style.zIndex = String(k + 1); });
      const { x, y } = offset();
      grab = { x: event.clientX - x, y: event.clientY - y, lastX: event.clientX, lastY: event.clientY, lastAt: event.timeStamp };
      try { bar.setPointerCapture(event.pointerId); } catch (e) { /* the pointer is already gone */ }
      win.dataset.dragging = "1";
      win.classList.add("dragging");
      event.preventDefault();
    });

    bar.addEventListener("pointermove", (event) => {
      if (!grab) return;
      const now = offset();
      const rect = win.getBoundingClientRect();
      const home = { left: rect.left - now.x, top: rect.top - now.y };
      const x = Math.min(Math.max(event.clientX - grab.x, 80 - home.left - rect.width), window.innerWidth - 80 - home.left);
      const y = Math.max(event.clientY - grab.y, MENU_BAR - home.top);
      win.dataset.dx = String(x);
      win.dataset.dy = String(y);
      win.style.translate = `${x}px ${y}px`;
      const dt = Math.max(1, event.timeStamp - grab.lastAt);
      win.dataset.vx = String(((event.clientX - grab.lastX) / dt) * 1000);
      win.dataset.vy = String(((event.clientY - grab.lastY) / dt) * 1000);
      win.dataset.movedAt = String(performance.now());
      grab.lastX = event.clientX;
      grab.lastY = event.clientY;
      grab.lastAt = event.timeStamp;
    });

    const drop = () => {
      grab = null;
      delete win.dataset.dragging;
      win.dataset.vx = "0";
      win.dataset.vy = "0";
      win.classList.remove("dragging");
    };
    bar.addEventListener("pointerup", drop);
    bar.addEventListener("pointercancel", drop);
    // A double click on the title bar puts it back where it was.
    bar.addEventListener("dblclick", () => {
      win.dataset.dx = "0";
      win.dataset.dy = "0";
      win.style.translate = "";
    });
  }

  if (matchMedia("(prefers-reduced-motion: reduce)").matches) return;

  // Snow

  const canvas = document.createElement("canvas");
  canvas.className = "snow";
  canvas.setAttribute("aria-hidden", "true");
  document.body.appendChild(canvas);
  const ctx = canvas.getContext("2d");

  const COLUMN = 3;     // px of window edge per column of snow
  const DEPTH = 13;     // deepest a drift gets, px
  const SHAPE = 2.5;    // the corner curve: a superellipse, as in the app

  let width = 0, height = 0, wanted = 0;
  const flakes = [];
  const puffs = [];
  const pointer = { x: -1e4, y: -1e4, vx: 0, at: 0 };

  const surfaces = [...document.querySelectorAll("[data-snow]")].map((el) => {
    const target = el.matches("figure") ? el.querySelector("img") : el;
    return { el: target, radius: 0, size: 0, drift: null, rect: null };
  });

  // How far the window's top edge has dropped at distance d from its end, following its rounded corner.
  const cornerDrop = (d, r) => (d >= r ? 0 : r - r * Math.pow(1 - Math.pow(1 - d / r, SHAPE), 1 / SHAPE));
  // How much snow fits there: none right at the end, the full depth once past the corner.
  const room = (d, r) => (d >= r ? DEPTH : DEPTH * Math.pow(1 - Math.pow(1 - d / r, SHAPE), 1 / SHAPE));

  function makeFlake(anywhere) {
    const r = 0.7 + Math.pow(Math.random(), 2) * 2.4;
    return {
      x: Math.random() * width,
      y: anywhere ? Math.random() * height : -8 - Math.random() * 40,
      r,
      fall: 26 + r * 16 + Math.random() * 10,
      sway: 6 + Math.random() * 14,
      phase: Math.random() * Math.PI * 2,
      alpha: 0.45 + Math.random() * 0.5,
    };
  }

  function resize() {
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    width = window.innerWidth;
    height = window.innerHeight;
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
    ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
    wanted = Math.min(240, Math.round((width * height) / 6500));
    while (flakes.length < wanted) flakes.push(makeFlake(true));
    flakes.length = wanted;
  }

  function measure(surface) {
    const rect = surface.el.getBoundingClientRect();
    surface.rect = rect;
    const size = Math.round(rect.width);
    if (size !== surface.size) {
      surface.size = size;
      surface.radius = parseFloat(getComputedStyle(surface.el).borderTopLeftRadius) || 0;
      const columns = Math.max(1, Math.ceil(size / COLUMN));
      surface.drift = new Float32Array(columns);
      // The page opens with some snow already lying.
      for (let i = 0; i < columns; i++) {
        const d = Math.min((i + 0.5) * COLUMN, size - (i + 0.5) * COLUMN);
        surface.drift[i] = room(d, surface.radius) * (0.38 + 0.12 * Math.sin(i * 0.21) + 0.08 * Math.sin(i * 0.53 + 1));
      }
    }
  }

  function settle(surface, x, amount) {
    const { drift, size, radius } = surface;
    const centre = Math.floor(x / COLUMN);
    for (let k = -3; k <= 3; k++) {
      const i = centre + k;
      if (i < 0 || i >= drift.length) continue;
      const d = Math.min((i + 0.5) * COLUMN, size - (i + 0.5) * COLUMN);
      drift[i] = Math.min(room(d, radius), drift[i] + amount * (1 - Math.abs(k) / 4));
    }
  }

  // Snow slumps: no column stands much taller than its neighbours.
  function slump(drift) {
    for (let i = 0; i < drift.length - 1; i++) {
      const step = drift[i] - drift[i + 1];
      if (Math.abs(step) > 1.2) {
        const move = (step - Math.sign(step) * 1.2) * 0.25;
        drift[i] -= move;
        drift[i + 1] += move;
      }
    }
  }

  function edgeY(surface, i) {
    const { size, radius, rect } = surface;
    const d = Math.min((i + 0.5) * COLUMN, size - (i + 0.5) * COLUMN);
    return rect.top + cornerDrop(d, radius);
  }

  // The cursor sweeps snow off a window top and throws it up as a puff.
  function sweep(surface, now) {
    const { rect, drift } = surface;
    if (now - pointer.at > 120) return;
    if (pointer.x < rect.left || pointer.x > rect.right) return;
    if (pointer.y < rect.top - DEPTH - 14 || pointer.y > rect.top + 10) return;
    const centre = Math.floor((pointer.x - rect.left) / COLUMN);
    for (let k = -5; k <= 5; k++) {
      const i = centre + k;
      if (i < 0 || i >= drift.length || drift[i] < 0.6) continue;
      const taken = drift[i] * 0.5;
      drift[i] -= taken;
      if (Math.random() < taken / 3) {
        puffs.push({
          x: rect.left + (i + 0.5) * COLUMN,
          y: edgeY(surface, i) - drift[i],
          vx: pointer.vx * 0.35 + (Math.random() - 0.5) * 60,
          vy: -60 - Math.random() * 110,
          r: 0.8 + Math.random() * 1.6,
          life: 1,
        });
      }
    }
  }

  // A window being dragged loses its snow: it slips off the way the window goes.
  function shed(surface) {
    const { rect, drift } = surface;
    const vx = parseFloat(surface.el.dataset.vx) || 0;
    const vy = parseFloat(surface.el.dataset.vy) || 0;
    // Only while it moves: a window held still keeps what is left.
    if (Math.abs(vx) + Math.abs(vy) < 30 || performance.now() - (parseFloat(surface.el.dataset.movedAt) || 0) > 100) return;
    for (let i = 0; i < drift.length; i++) {
      if (drift[i] < 0.3) continue;
      const lost = drift[i] * 0.08;
      drift[i] -= lost;
      if (puffs.length < 500 && Math.random() < lost / 2.5) {
        puffs.push({
          x: rect.left + (i + 0.5) * COLUMN,
          y: edgeY(surface, i) - drift[i],
          vx: vx * 0.6 + (Math.random() - 0.5) * 40,
          vy: Math.max(0, vy * 0.3) + 20 + Math.random() * 60,
          r: 0.9 + Math.random() * 1.8,
          life: 1,
        });
      }
    }
  }

  window.addEventListener("pointermove", (event) => {
    const now = performance.now();
    const dt = Math.max(16, now - pointer.at);
    pointer.vx = ((event.clientX - pointer.x) / dt) * 1000;
    if (!isFinite(pointer.vx) || Math.abs(pointer.vx) > 3000) pointer.vx = 0;
    pointer.x = event.clientX;
    pointer.y = event.clientY;
    pointer.at = now;
  }, { passive: true });

  window.addEventListener("resize", resize);
  resize();

  let last = performance.now();
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    const t = now / 1000;

    const visible = [];
    for (const surface of surfaces) {
      measure(surface);
      const { rect } = surface;
      if (rect.bottom > 0 && rect.top - DEPTH < height && rect.width > 0) {
        visible.push(surface);
        if (surface.el.dataset.dragging) shed(surface);
        sweep(surface, now);
        slump(surface.drift);
      }
    }

    ctx.clearRect(0, 0, width, height);

    // Falling flakes, and where they land.
    for (let n = 0; n < flakes.length; n++) {
      const f = flakes[n];
      const before = f.y;
      f.y += f.fall * dt;
      f.x += Math.sin(t * 0.7 + f.phase) * f.sway * dt + 4 * dt;
      let landed = false;
      for (const surface of visible) {
        const { rect, drift } = surface;
        if (f.x < rect.left || f.x >= rect.right) continue;
        const i = Math.min(drift.length - 1, Math.floor((f.x - rect.left) / COLUMN));
        const top = edgeY(surface, i) - drift[i];
        if (before <= top && f.y >= top) {
          settle(surface, f.x - rect.left, f.r * 0.9);
          landed = true;
          break;
        }
      }
      if (landed || f.y > height + 10 || f.x > width + 10) {
        flakes[n] = makeFlake(false);
        continue;
      }
      ctx.globalAlpha = f.alpha;
      ctx.beginPath();
      ctx.arc(f.x, f.y, f.r, 0, Math.PI * 2);
      ctx.fillStyle = "#fff";
      ctx.fill();
    }

    ctx.fillStyle = "#fff";
    for (let n = puffs.length - 1; n >= 0; n--) {
      const p = puffs[n];
      p.vy += 420 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt * 0.9;
      if (p.life <= 0 || p.y > height + 10) { puffs.splice(n, 1); continue; }
      ctx.globalAlpha = Math.max(0, p.life);
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.globalAlpha = 1;

    // The drifts on window tops.
    for (const surface of visible) {
      const { rect, drift } = surface;
      ctx.beginPath();
      ctx.moveTo(rect.left, edgeY(surface, 0));
      for (let i = 0; i < drift.length; i++) {
        ctx.lineTo(Math.min(rect.right, rect.left + (i + 0.5) * COLUMN), edgeY(surface, i) - drift[i]);
      }
      ctx.lineTo(rect.right, edgeY(surface, drift.length - 1));
      for (let i = drift.length - 1; i >= 0; i--) {
        ctx.lineTo(Math.min(rect.right, rect.left + (i + 0.5) * COLUMN), edgeY(surface, i) + 0.5);
      }
      ctx.closePath();
      ctx.fillStyle = "rgba(244, 248, 255, 0.97)";
      ctx.fill();
    }

    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
})();
