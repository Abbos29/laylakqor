// The New Year garland under the menu bar, and its chimes: a port of the app's Garland.swift, GarlandPhysics.swift and
// Sounds.swift, with the same lights, the same swing and the same synthesised glass.
(() => {
  "use strict";

  const strip = document.querySelector(".garland");
  if (!strip) return;
  const svg = strip.querySelector("svg");
  const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const NS = "http://www.w3.org/2000/svg";

  // Garland.swift
  const HEIGHT = 52;
  const HOLE = 130;
  const COLORS = [[1, 0.78, 0.16], [0.14, 0.72, 0.42], [0.94, 0.2, 0.3], [0.2, 0.5, 0.96], [1, 0.96, 0.86]];
  const GREEN = [0.1, 0.22, 0.15];

  // GarlandPhysics.swift
  const FREQUENCY = 1.5;
  const MAX_ANGLE = (35 * Math.PI) / 180;
  const CHIME_SPEED = 400;
  const REACH = 14;
  const CHIME_GAP = 0.15;
  const SWEEP_GAP = 0.3;
  const BASE = 1046.5;
  const STEPS = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21];
  const GLASS_DROP = 6;
  const KICK = 0.0027;
  const HARDEST = 2500;
  const DAMPING = 0.1;
  const SHARES = [[-2, 0.12], [-1, 0.35], [1, 0.35], [2, 0.12]];

  const note = (bulb) => BASE * Math.pow(2, STEPS[bulb % STEPS.length] / 12);
  const rgb = (c, alpha = 1) => `rgba(${Math.round(c[0] * 255)}, ${Math.round(c[1] * 255)}, ${Math.round(c[2] * 255)}, ${alpha})`;

  // The bulbs as pendulums on a springy wire. Coordinates run down the page; an angle above zero swings the glass
  // toward +x, as in the app.
  class Physics {
    constructor(caps) {
      this.caps = caps;
      this.angles = caps.map(() => 0);
      this.spins = caps.map(() => 0);
      this.rungAt = caps.map(() => -Infinity);
      this.sweep = null;
    }

    get isStill() {
      const omega = 2 * Math.PI * FREQUENCY;
      const rest = (0.5 * Math.PI) / 180;
      return this.angles.every((a, k) => Math.abs(a) < rest && Math.abs(this.spins[k]) < omega * rest);
    }

    glass(bulb) {
      const cap = this.caps[bulb];
      const a = this.angles[bulb];
      return { x: cap.x + Math.sin(a) * GLASS_DROP, y: cap.y + Math.cos(a) * GLASS_DROP };
    }

    move(from, to, dt, time, rings) {
      if (!(dt > 0)) return [];
      const dx = to.x - from.x;
      const dy = to.y - from.y;
      const speed = Math.hypot(dx, dy) / dt;
      const along = [];
      for (let k = 0; k < this.caps.length; k++) {
        if (distanceToSegment(this.glass(k), from, to) <= REACH) along.push(k);
      }
      if (!along.length) return [];
      const touched = dx < 0 ? along.reverse() : along;
      if (this.sweep && time - this.sweep.last > SWEEP_GAP) this.sweep = null;
      const touches = [];
      for (const bulb of touched) {
        const bulbs = new Set(this.sweep ? this.sweep.bulbs : []);
        bulbs.add(bulb);
        this.sweep = { last: time, bulbs };
        const sideways = Math.abs(dx) >= 2 * Math.abs(dy);
        const chimes = rings && speed >= CHIME_SPEED && (sideways || bulbs.size >= 2) && time - this.rungAt[bulb] >= CHIME_GAP;
        if (chimes) this.rungAt[bulb] = time;
        const direction = dx !== 0 ? (dx > 0 ? 1 : -1) : (this.glass(bulb).x >= to.x ? 1 : -1);
        this.knock(bulb, (Math.abs(dx) + 0.3 * Math.abs(dy)) / dt, direction);
        touches.push({ bulb, speed, chimes });
      }
      return touches;
    }

    knock(bulb, speed, direction) {
      const push = Math.min(speed, HARDEST) * KICK * (direction < 0 ? -1 : 1);
      this.spins[bulb] += push;
      for (const [offset, share] of SHARES) {
        const k = bulb + offset;
        if (k >= 0 && k < this.caps.length) this.spins[k] += push * share;
      }
    }

    step(dt) {
      const omega = 2 * Math.PI * FREQUENCY;
      let left = Math.min(dt, 0.1);
      while (left > 0) {
        const h = Math.min(left, 1 / 120);
        left -= h;
        for (let k = 0; k < this.angles.length; k++) {
          this.spins[k] += (-omega * omega * Math.sin(this.angles[k]) - 2 * DAMPING * omega * this.spins[k]) * h;
          this.angles[k] += this.spins[k] * h;
          if (Math.abs(this.angles[k]) > MAX_ANGLE) {
            this.angles[k] = this.angles[k] < 0 ? -MAX_ANGLE : MAX_ANGLE;
            this.spins[k] *= -0.3;
          }
        }
      }
    }
  }

  function distanceToSegment(p, a, b) {
    const abx = b.x - a.x, aby = b.y - a.y;
    const apx = p.x - a.x, apy = p.y - a.y;
    const length = abx * abx + aby * aby;
    const t = length > 0 ? Math.max(0, Math.min(1, (apx * abx + apy * aby) / length)) : 0;
    return Math.hypot(apx - t * abx, apy - t * aby);
  }

  // Sounds.swift: struck glass, made from sine waves, played through twelve voices.

  const SAMPLE_RATE = 44100;
  const PEAK = Math.fround(0.3);
  const VOICES = 12;
  const RINGING = 1.4;
  const STEAL_AFTER = 0.4;
  const HEADROOM = 3;
  const PARTIALS = [[1, 1, 0.38], [2.32, 0.5, 0.22], [4.25, 0.28, 0.12], [6.63, 0.15, 0.07]];
  const MASK = (1n << 64n) - 1n;

  function noise(seed) {
    let state = BigInt(seed) | 1n;
    return () => {
      state ^= (state << 13n) & MASK;
      state ^= state >> 7n;
      state ^= (state << 17n) & MASK;
      return Number(state >> 40n) / 8388608 - 1;
    };
  }

  function chimeSamples(frequency) {
    const next = noise(Math.trunc(frequency * 1000));
    const length = Math.trunc(1.4 * SAMPLE_RATE);
    const samples = new Float32Array(length);
    for (let n = 0; n < length; n++) {
      const t = n / SAMPLE_RATE;
      let value = 0;
      for (const [ratio, level, decay] of PARTIALS) value += level * Math.exp(-t / decay) * Math.sin(2 * Math.PI * frequency * ratio * t);
      if (t < 0.005) value += 0.3 * next() * (1 - t / 0.005);
      samples[n] = value;
    }
    // The last 50 ms taper to silence, so nothing ends in a click.
    const tail = Math.min(length, Math.trunc(0.05 * SAMPLE_RATE));
    for (let k = 0; k < tail; k++) samples[length - 1 - k] = Math.fround(samples[length - 1 - k] * Math.fround(k / tail));
    let top = 0;
    for (const s of samples) top = Math.max(top, Math.abs(s));
    if (top > 0) for (let n = 0; n < length; n++) samples[n] = Math.fround(Math.fround(samples[n] / top) * PEAK);
    return samples;
  }

  const sound = {
    context: null,
    buffers: new Map(),
    voices: Array.from({ length: VOICES }, () => ({ start: null, level: 0, source: null, gain: null })),
    on: (() => { try { return localStorage.getItem("laylakqor-sounds") !== "off"; } catch (e) { return true; } })(),

    ensure() {
      if (!this.context) {
        const Context = window.AudioContext || window.webkitAudioContext;
        if (!Context) return null;
        this.context = new Context();
      }
      return this.context;
    },

    // Browsers let a page make sound only after a click or a key: the first one wakes the audio.
    wake() {
      const context = this.ensure();
      if (context && context.state === "suspended") context.resume();
    },

    play(frequency, loudness) {
      if (!this.on || !this.context || this.context.state !== "running") return;
      const context = this.context;
      const volume = Math.max(0, Math.min(1, loudness));
      let buffer = this.buffers.get(frequency);
      if (!buffer) {
        const samples = chimeSamples(frequency);
        buffer = context.createBuffer(1, samples.length, SAMPLE_RATE);
        buffer.copyToChannel(samples, 0);
        this.buffers.set(frequency, buffer);
      }
      const now = context.currentTime;
      const index = this.voice(now);
      if (index === null) return;
      const voice = this.voices[index];
      if (voice.source) { try { voice.source.stop(); } catch (e) { /* already ended */ } voice.source.disconnect(); }
      if (!voice.gain) { voice.gain = context.createGain(); voice.gain.connect(context.destination); }
      const source = context.createBufferSource();
      source.buffer = buffer;
      source.connect(voice.gain);
      source.start(now);
      voice.source = source;
      voice.start = now;
      voice.level = volume;
      // Louder together than the headroom, every voice still ringing is turned down alike.
      const ringing = this.voices.filter((v) => v.start !== null && now - v.start < RINGING);
      const total = ringing.reduce((sum, v) => sum + v.level, 0);
      const scale = total > HEADROOM ? HEADROOM / total : 1;
      for (const v of ringing) v.gain.gain.setValueAtTime(v.level * scale, now);
    },

    // A free voice, else the oldest once it has mostly rung out, else none.
    voice(now) {
      const free = this.voices.findIndex((v) => v.start === null || now - v.start >= RINGING);
      if (free >= 0) return free;
      let oldest = 0;
      this.voices.forEach((v, k) => { if (v.start < this.voices[oldest].start) oldest = k; });
      return now - this.voices[oldest].start >= STEAL_AFTER ? oldest : null;
    },
  };

  for (const type of ["pointerdown", "keydown", "touchend"]) {
    window.addEventListener(type, () => { if (sound.on) sound.wake(); }, { passive: true });
  }

  const toggle = document.querySelector(".sound");
  if (toggle) {
    const show = () => toggle.setAttribute("aria-pressed", String(sound.on));
    show();
    toggle.addEventListener("click", () => {
      sound.on = !sound.on;
      try { localStorage.setItem("laylakqor-sounds", sound.on ? "on" : "off"); } catch (e) { /* private mode */ }
      if (sound.on) sound.wake();
      show();
    });
  }

  // The lights

  let physics = new Physics([]);
  let bulbs = [];
  let width = 0;

  function el(name, attributes, parent) {
    const node = document.createElementNS(NS, name);
    for (const [key, value] of Object.entries(attributes)) node.setAttribute(key, value);
    if (parent) parent.appendChild(node);
    return node;
  }

  function build() {
    width = strip.clientWidth;
    svg.replaceChildren();
    svg.setAttribute("viewBox", `0 0 ${width} ${HEIGHT}`);
    const defs = el("defs", {}, svg);
    COLORS.forEach((c, k) => {
      const glow = el("radialGradient", { id: `glow-${k}` }, defs);
      el("stop", { offset: "0", "stop-color": rgb(c, 0.6) }, glow);
      el("stop", { offset: "0.45", "stop-color": rgb(c, 0.18) }, glow);
      el("stop", { offset: "1", "stop-color": rgb(c, 0) }, glow);
    });

    const swags = Math.max(1, Math.round(width / 210));
    const span = width / swags;
    const hang = (x) => {
      const t = ((x / span) % 1) * 2 - 1;
      return 1 + 17 * (1 - t * t);
    };

    let d = `M0 ${hang(0)}`;
    for (let x = 0; x <= width; x += 4) d += `L${x} ${hang(x).toFixed(2)}`;
    el("path", { d, fill: "none", stroke: rgb(GREEN, 0.9), "stroke-width": "1.4" }, svg);

    const count = swags * 6;
    const caps = [];
    bulbs = [];
    for (let k = 0; k < count; k++) {
      const x = ((k + 0.5) * width) / count;
      const y = hang(x);
      const c = COLORS[k % COLORS.length];
      const holder = el("g", { class: "bulb", transform: `translate(${x.toFixed(2)} ${y.toFixed(2)})` }, svg);
      holder.style.animationDelay = `${-((k % COLORS.length) * 0.9 + (k % 7) * 0.23)}s`;
      const swing = el("g", {}, holder);
      const glow = el("circle", { class: "glow", cx: "0", cy: "9", r: "18", fill: `url(#glow-${k % COLORS.length})` }, swing);
      const glass = c.map((v) => v * 0.82 + 0.18);
      el("ellipse", { cx: "0", cy: "8.75", rx: "3.8", ry: "5.75", fill: rgb(glass) }, swing);
      el("ellipse", { cx: "-1.1", cy: "8.7", rx: "1.1", ry: "2.3", fill: "rgba(255, 255, 255, 0.75)" }, swing);
      el("rect", { x: "-2.2", y: "-0.5", width: "4.4", height: "4.5", rx: "1", fill: rgb(GREEN) }, swing);
      bulbs.push({ swing, glow });
      caps.push({ x, y });
    }
    physics = new Physics(caps);
    stopTicking();
  }

  function ring(bulb, loudness) {
    sound.play(note(bulb), loudness);
    if (!still) return;
    // With motion reduced it doesn't swing: its glow flares for a moment instead.
    const glow = bulbs[bulb].glow;
    glow.classList.remove("flare");
    void glow.getBoundingClientRect();
    glow.classList.add("flare");
  }

  let ticking = false;
  let tickedAt = 0;

  function startTicking() {
    if (still || ticking) return;
    ticking = true;
    tickedAt = performance.now();
    requestAnimationFrame(tick);
  }

  function stopTicking() {
    ticking = false;
    for (const b of bulbs) b.swing.removeAttribute("transform");
  }

  function tick(now) {
    if (!ticking) return;
    physics.step((now - tickedAt) / 1000);
    tickedAt = now;
    bulbs.forEach((b, k) => b.swing.setAttribute("transform", `rotate(${(-physics.angles[k] * 180) / Math.PI})`));
    if (physics.isStill) { stopTicking(); return; }
    requestAnimationFrame(tick);
  }

  // The cursor

  let last = null;

  // The garland pales around the cursor, so what is under it can be seen; away from it the hole waits past its end.
  function follow(point) {
    const near = point.x > -HOLE && point.x < width + HOLE && point.y > -HOLE && point.y < HEIGHT + HOLE;
    strip.style.setProperty("--hole-x", `${near ? point.x : -HOLE}px`);
    strip.style.setProperty("--hole-y", `${near ? point.y : 0}px`);
  }

  function moved(point, time, rings) {
    const previous = last;
    last = { point, time };
    if (!previous || time - previous.time >= 0.1) return;
    const margin = REACH + 10;
    if (!(Math.max(point.y, previous.point.y) > -margin && Math.min(point.y, previous.point.y) < HEIGHT + margin)) return;
    const touches = physics.move(previous.point, point, Math.max(time - previous.time, 1 / 240), time, rings);
    for (const touch of touches) if (touch.chimes) ring(touch.bulb, Math.min(1, touch.speed / 1500));
    if (touches.length) startTicking();
  }

  window.addEventListener("pointermove", (event) => {
    const box = strip.getBoundingClientRect();
    const events = event.getCoalescedEvents ? event.getCoalescedEvents() : [];
    for (const e of events.length ? events : [event]) {
      const point = { x: e.clientX - box.left, y: e.clientY - box.top };
      // A window dragged along under it swings the bulbs but doesn't ring them.
      moved(point, e.timeStamp / 1000, (event.buttons & 1) === 0);
    }
    follow({ x: event.clientX - box.left, y: event.clientY - box.top });
  }, { passive: true });

  window.addEventListener("resize", () => { if (strip.clientWidth !== width) build(); });
  build();
})();
