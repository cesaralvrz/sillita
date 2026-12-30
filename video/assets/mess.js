// Shared by the scenes: file icons, the desktop pile, loose clothes and the wallpaper. Everything is seeded, so every render is identical.
window.Mess = (() => {
  const rng = (s) => () => ((s = (s * 16807) % 2147483647) - 1) / 2147483646;
  const page = (inner) => `<path d="M20 6h38l20 20v62a5 5 0 0 1-5 5H20a5 5 0 0 1-5-5V11a5 5 0 0 1 5-5Z" fill="#fffdf9" stroke="#d9cbb7"/><path d="M58 6v15a5 5 0 0 0 5 5h15Z" fill="#eadfce"/>${inner}`;
  const lines = [38, 47, 56].map((y, i) => `<rect x="25" y="${y}" width="${[42, 36, 40][i]}" height="4" rx="2" fill="#d5c8b6"/>`).join("");
  const tag = (t, c) => `<rect x="25" y="66" width="43" height="18" rx="5" fill="${c}"/><text x="46.5" y="79.5" text-anchor="middle" font-family="Inter" font-weight="700" font-size="12.5" fill="#fff">${t}</text>`;
  const art = {
    shot: (i) => { const [a, b] = [["#8FA9B8", "#DCE6E8"], ["#C98B6B", "#F3DCC7"], ["#8E9B78", "#E2E6D0"], ["#A28BA6", "#EADFEA"]][i % 4];
      return `<rect x="2" y="17" width="92" height="62" rx="5" fill="#fff" stroke="#d9cbb7"/><rect x="6" y="21" width="84" height="54" rx="2" fill="${a}"/><rect x="17" y="29" width="62" height="38" rx="4" fill="${b}"/><circle cx="23" cy="35" r="2" fill="${a}"/><circle cx="29" cy="35" r="2" fill="${a}"/><rect x="23" y="43" width="${26 + (i % 3) * 8}" height="4" rx="2" fill="${a}"/><rect x="23" y="51" width="34" height="4" rx="2" fill="${a}"/>`; },
    doc: () => page(lines + tag("DOC", "#4A6C94")), pdf: () => page(lines + tag("PDF", "#B5483A")), csv: () => page(lines + tag("CSV", "#5B7D4B")),
    zip: () => page(`<path d="M44 8v50" stroke="#b7a78f" stroke-width="6" stroke-dasharray="5 4"/>` + tag("ZIP", "#7A6A58")),
    fig: () => page(`<circle cx="38" cy="46" r="9" fill="#C87D32"/><rect x="48" y="37" width="18" height="18" rx="4" fill="#4A6C94"/>` + tag("FIG", "#231F1D")),
    vid: () => `<rect x="2" y="17" width="92" height="62" rx="7" fill="#2A2521"/><path d="M8 23v50M88 23v50" stroke="#6b5f54" stroke-width="5" stroke-dasharray="6 5"/><circle cx="48" cy="48" r="16" fill="#FAF3E8"/><path d="M43 39.5v17l14-8.5Z" fill="#2A2521"/>`,
    dir: () => `<path d="M4 24a7 7 0 0 1 7-7h23l9 10h42a7 7 0 0 1 7 7v44a7 7 0 0 1-7 7H11a7 7 0 0 1-7-7Z" fill="#5E93B8"/><path d="M4 39h88v39a7 7 0 0 1-7 7H11a7 7 0 0 1-7-7Z" fill="#84B5D4"/>`,
  };
  const svg = (type, i) => `<svg viewBox="0 0 96 96">${art[type](i)}</svg>`;

  // The pile fills the screen from the bottom up. {type, x, y (centre), rot, size}
  const pile = () => {
    const r = rng(4711), types = ["shot", "shot", "doc", "shot", "pdf", "shot", "dir", "fig", "shot", "vid", "csv", "shot", "zip"], out = [];
    for (let row = 0; row < 9; row++) {
      const cols = Array.from({ length: 17 }, (_, c) => c).sort(() => r() - 0.5);
      cols.forEach((c) => out.push({ type: types[Math.floor(r() * types.length)], x: 20 + c * 117 + (r() - 0.5) * 70, y: 1035 - row * 114 + (r() - 0.5) * 60, rot: (r() - 0.5) * 56, size: 118 + r() * 62 }));
    }
    return out;
  };
  const pileHTML = (p, id) => p.map((f, i) => `<div class="m-file" id="${id}${i}" style="left:${(f.x - f.size / 2).toFixed(1)}px;top:${(f.y - f.size / 2).toFixed(1)}px;width:${f.size.toFixed(1)}px;height:${f.size.toFixed(1)}px">${svg(f.type, i)}</div>`).join("");

  // Soft lineless 2D illustrated garments matching the bedroom scene
  const clothArt = {
    hoodie: [260, 175, `<svg viewBox="0 0 260 175" aria-hidden="true">
      <path d="M36 90 C36 62 66 50 130 50 C194 50 224 62 224 90 L228 128 C228 148 206 158 130 158 C54 158 32 148 32 128 Z" fill="#2E446E"/>
      <path d="M40 96 C58 116 94 126 130 126 C166 126 202 116 220 96 L224 128 C224 146 202 156 130 156 C58 156 36 146 36 128 Z" fill="#243659"/>
      <path d="M46 72 C66 58 100 54 130 54 C160 54 194 58 214 72 C202 84 170 92 130 92 C90 92 58 84 46 72 Z" fill="#415E94"/>
      <path d="M76 58 C84 28 108 18 130 18 C152 18 176 28 184 58 C166 72 148 76 130 76 C112 76 94 72 76 58 Z" fill="#395487"/>
      <path d="M98 54 C106 38 118 34 130 34 C142 34 154 38 162 54 C150 62 140 64 130 64 C120 64 110 62 98 54 Z" fill="#233558"/>
      <path d="M114 66 C106 90 100 108 94 126" fill="none" stroke="#F4E7CF" stroke-width="7" stroke-linecap="round"/>
      <path d="M146 66 C152 92 158 110 162 128" fill="none" stroke="#F4E7CF" stroke-width="7" stroke-linecap="round"/>
      <circle cx="94" cy="128" r="6" fill="#E8D4B4"/>
      <circle cx="162" cy="130" r="6" fill="#E8D4B4"/>
    </svg>`],
    beanie: [190, 165, `<svg viewBox="0 0 190 165" aria-hidden="true">
      <circle cx="95" cy="30" r="22" fill="#F4B33A"/>
      <path d="M32 108 C32 54 60 36 95 36 C130 36 158 54 158 108 Z" fill="#E89D24"/>
      <path d="M68 42 C60 66 56 88 56 106 M95 38 V106 M122 42 C130 66 134 88 134 106" fill="none" stroke="#C97E14" stroke-width="5" stroke-linecap="round"/>
      <rect x="20" y="96" width="150" height="46" rx="22" fill="#F4B33A"/>
      <path d="M46 102 V136 M70 102 V136 M95 102 V136 M120 102 V136 M144 102 V136" stroke="#D18818" stroke-width="4.5" stroke-linecap="round"/>
    </svg>`],
    sweater: [250, 140, `<svg viewBox="0 0 250 140" aria-hidden="true">
      <rect x="22" y="34" width="206" height="86" rx="34" fill="#F2E2C9"/>
      <path d="M24 84 C70 98 180 98 226 84 C226 106 206 120 184 120 H66 C44 120 24 106 24 84 Z" fill="#DEC7A6"/>
      <path d="M48 48 C90 36 160 36 202 48 C184 62 154 68 125 68 C96 68 66 62 48 48 Z" fill="#FAF0DF"/>
      <path d="M56 62 L66 54 L76 62 M96 64 L106 56 L116 64 M136 64 L146 56 L156 64 M176 62 L186 54 L196 62" fill="none" stroke="#CBB08B" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
    </svg>`],
    knit: [240, 138, `<svg viewBox="0 0 240 138" aria-hidden="true">
      <rect x="20" y="32" width="200" height="84" rx="32" fill="#6381A3"/>
      <path d="M22 80 C68 94 172 94 218 80 C218 102 200 116 178 116 H62 C40 116 22 102 22 80 Z" fill="#4C6787"/>
      <path d="M46 46 C86 34 154 34 194 46 C176 60 148 66 120 66 C92 66 64 60 46 46 Z" fill="#7896B8"/>
      <path d="M58 60 Q72 48 86 60 T114 60 T142 60 T170 60" fill="none" stroke="#455E7B" stroke-width="4" stroke-linecap="round"/>
    </svg>`],
    scarf: [260, 150, `<svg viewBox="0 0 260 150" aria-hidden="true">
      <path d="M26 52 C74 22 146 24 196 58 C216 72 224 96 226 126 L176 132 C174 106 168 90 152 80 C114 58 68 68 34 86 Z" fill="#C25C3C"/>
      <path d="M44 64 C84 42 134 44 176 70" fill="none" stroke="#DC7D5B" stroke-width="6" stroke-linecap="round"/>
      <path d="M180 132 L176 146 M192 131 L190 146 M204 130 L204 146 M216 128 L218 144" stroke="#A64629" stroke-width="5.5" stroke-linecap="round"/>
    </svg>`],
  };
  const garment = (name, id, k) => {
    const [w, h, markup] = clothArt[name];
    const sw = (w * k).toFixed(1), sh = (h * k).toFixed(1);
    return `<div class="m-cloth" id="${id}" style="position:absolute;width:${sw}px;height:${sh}px;margin:${(-h * k / 2).toFixed(1)}px 0 0 ${(-w * k / 2).toFixed(1)}px">${markup}</div>`;
  };

  const wallpaper = (p) => `<svg viewBox="0 0 1920 1080" preserveAspectRatio="none" aria-hidden="true" style="position:absolute;inset:0;width:100%;height:100%"><defs>
    <linearGradient id="${p}sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#EBCFA9"/><stop offset=".62" stop-color="#F8E9CF"/></linearGradient>
    <radialGradient id="${p}sun"><stop offset="0" stop-color="#FFF9EA"/><stop offset=".3" stop-color="#FFF3D9" stop-opacity=".85"/><stop offset="1" stop-color="#FFF3D9" stop-opacity="0"/></radialGradient>
    <linearGradient id="${p}h1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E6CDA4"/><stop offset="1" stop-color="#EBD9B8"/></linearGradient>
    <linearGradient id="${p}h2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#CDBF96"/><stop offset="1" stop-color="#D8CDAA"/></linearGradient>
    <linearGradient id="${p}h3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ABB08C"/><stop offset="1" stop-color="#BFC0A0"/></linearGradient></defs>
    <rect width="1920" height="1080" fill="url(#${p}sky)"/><circle data-layout-allow-overflow cx="1270" cy="430" r="620" fill="url(#${p}sun)"/>
    <path d="M0 640C260 520 480 560 760 640S1330 720 1920 540V1080H0Z" fill="url(#${p}h1)"/><path d="M0 770C330 830 560 690 920 730S1540 860 1920 700V1080H0Z" fill="url(#${p}h2)"/><path d="M0 890C300 800 620 850 960 850S1600 830 1920 880V1080H0Z" fill="url(#${p}h3)"/></svg>`;
  const menubar = `<b>Finder</b><span>File</span><span>Edit</span><span>View</span><span>Go</span><span>Window</span><span>Help</span><span style="flex:1"></span><span>Thu 18:45</span>`;

  // Cartoon squash, reused by every chair
  const squash = (tl, el, t, k = 1) => {
    tl.to(el, { scaleX: 1 + 0.08 * k, scaleY: 1 - 0.11 * k, duration: 0.08, ease: "power2.out" }, t);
    tl.to(el, { scaleX: 1 - 0.03 * k, scaleY: 1 + 0.05 * k, duration: 0.12, ease: "sine.inOut" }, t + 0.08);
    tl.to(el, { scaleX: 1, scaleY: 1, duration: 0.14, ease: "back.out(3)" }, t + 0.2);
  };
  const shake = (tl, el, t, amp, dur) => {
    const r = rng(Math.round(t * 1000) + 7), n = Math.round(dur / 0.04);
    for (let i = 0; i < n; i++) { const a = amp * (1 - i / n); tl.to(el, { x: (r() - 0.5) * 2 * a, y: (r() - 0.5) * 2 * a, duration: 0.04, ease: "none" }, t + i * 0.04); }
    tl.to(el, { x: 0, y: 0, duration: 0.04, ease: "none" }, t + n * 0.04);
  };
  return { rng, svg, pile, pileHTML, garment, wallpaper, menubar, squash, shake };
})();
