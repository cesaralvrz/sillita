// Sillita landing page: language, theme and the interactive desktop.
// English copy lives in index.html; this file adds Spanish and the text that changes.

const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");

const store = {
  get(key) { try { return localStorage.getItem(key); } catch { return null; } },
  set(key, value) {
    try { value === null ? localStorage.removeItem(key) : localStorage.setItem(key, value); } catch {}
  },
};

/* ---------- Language ---------- */

const SPANISH = {
  "page.title": "Sillita: una silla para los archivos de tu escritorio",
  "page.description": "Sillita es una app gratuita y de código abierto para macOS que pone una silla en tu escritorio. Apila archivos y ordénalos en carpetas con un clic.",
  "skip": "Ir al contenido",
  "nav.label": "Principal",
  "nav.how": "Cómo funciona",
  "nav.skins": "Estilos",
  "nav.language": "Idioma",
  "nav.download": "Descargar",
  "hero.eyebrow": "Gratis y de código abierto · macOS 14+",
  "hero.titleLine1": "Un lugar para organizar",
  "hero.titleLine2": "tu",
  "hero.titleMess": "caos.",
  "hero.lede": "Ya conoces la silla donde se amontona la ropa. Sillita pone una en el escritorio de tu Mac, para capturas, descargas y borradores.",
  "hero.download": "Descargar para macOS",
  "hero.github": "Ver en GitHub",
  "video.label": "Vídeo de lanzamiento de Sillita",
  "video.play": "Reproducir el vídeo de lanzamiento",
  "demo.title": "Pruébalo tú mismo:",
  "demo.label": "Demo interactiva del escritorio",
  "demo.files": "Archivos en el escritorio",
  "demo.skin": "Estilo de la silla",
  "demo.drop": "Soltar 5 archivos",
  "demo.collect": "Recoger escritorio",
  "demo.tidy": "Recoger ✨",
  "demo.undo": "Deshacer",
  "demo.note": "Haz clic en un archivo o arrástralo, o suelta cinco más. La demo funciona en tu navegador y no toca nada de tu Mac.",
  "demo.reset": "Volver a desordenar",
  "how.title": "Amontona ahora, ordena después",
  "how.drop.title": "Suelta o captura",
  "how.manual": "Manual",
  "how.manual.text": "Arrastra archivos a la silla desde Finder, el Escritorio o el navegador.",
  "how.auto": "Automático",
  "how.auto.text": "Lo nuevo que llega al Escritorio pasa solo a la silla, cuando ha terminado de guardarse.",
  "how.pile.title": "Deja que se acumule",
  "how.pile.text": "La pila crece con tus archivos: de un vistazo sabes cuándo toca recoger.",
  "how.tidy.title": "Recoge ✨",
  "how.tidy.text": "Un clic lo ordena todo en carpetas, sin conexión y con opción de deshacer. Si el orden es más complicado, puedes pedírselo a Claude.",
  "alt.empty": "Silla de madera vacía",
  "alt.light": "Silla con una sudadera doblada",
  "alt.medium": "Silla con una sudadera, un gorro y una manta",
  "alt.overflow": "Silla enterrada bajo una pila alta de ropa",
  "skins.title": "Elige tu silla",
  "skins.text": "Cámbiala cuando quieras en Configuración. Haz clic en una silla para llenarla o vaciarla.",
  "skin.wood": "Madera",
  "skin.clay": "Arcilla",
  "skin.wood.text": "Veta color miel y punto suave. Es la que viene puesta.",
  "skin.pixel.text": "Contornos gruesos y asiento trenzado, como salida de un cuarto de 16 bits.",
  "skin.clay.text": "Redonda, blandita y un poco torcida, como moldeada a mano.",
  "ai.title": "Funciona al 100 % sin conexión — o conecta Claude para organizaciones complejas",
  "ai.text": "Claude es opcional y solo actúa si se lo pides: «agrúpalos por cliente».",
  "ai.cli": "Claude CLI",
  "ai.key": "Clave de API en el Llavero",
  "ai.metadata": "Solo metadatos — archivos en local",
  "details.title": "Como en casa en macOS",
  "details.space": "Espacio",
  "details.quicklook": "Pulsa Espacio para previsualizar cualquier archivo de la silla, igual que en Finder.",
  "details.bulk.title": "Selección múltiple",
  "details.bulk": "Selecciona todo lo visible y previsualízalo, muéstralo en Finder, devuélvelo al Escritorio o llévalo a la Papelera.",
  "details.move.title": "Ponla donde quieras",
  "details.move": "Arrastra la silla por cualquier monitor. Recuerda su sitio, su tamaño y si va siempre encima.",
  "details.menu.title": "Barra de menús",
  "details.menu": "Consulta cuántos archivos hay, recoge el Escritorio u oculta la silla sin abrir ninguna ventana.",
  "details.theme.title": "Claro y oscuro",
  "details.theme": "Sigue la apariencia de tu Mac, o la que elijas en Configuración.",
  "details.lang.title": "Español e inglés",
  "details.lang": "Sigue el idioma del sistema. Puedes cambiarlo en Configuración.",
  "details.gate.title": "La primera vez que la abras",
  "details.gate": "Sillita es de código abierto y se distribuye fuera de la App Store, así que macOS puede pedirte confirmación. Permítela en Ajustes del Sistema → Privacidad y seguridad. En macOS 14 también puedes hacer clic derecho en la app y elegir Abrir.",
  "footer.title": "Toma asiento.",
  "footer.label": "Pie de página",
  "footer.license": "Licencia MIT",
  "cat.screenshots": "Capturas",
  "cat.documents": "Documentos",
  "cat.videos": "Vídeos",
};

// Text the page writes while you use it. Status lines match ChairStage.swift.
const DYNAMIC = {
  en: {
    categories: { screenshots: "Screenshots", images: "Images", documents: "Documents", videos: "Videos", audio: "Audio", folders: "Folders", archives: "Archives", code: "Code", other: "Other" },
    status: { empty: "Your desktop is clean", light: "Just a couple of things here", medium: "Keep piling it on?", overflow: "This chair can't take any more!" },
    messy: "Your desktop isn't",
    headline: (n) => n ? `${n} ${n === 1 ? "file" : "files"} on the chair` : "Your chair is empty",
    invite: "Toss a file on me",
    clean: "Spotless!",
    target: "Drop on chair",
    tidied: (n, folders) => `${n} ${n === 1 ? "file" : "files"} tidied into ${folders} ${folders === 1 ? "folder" : "folders"}`,
    toss: (name) => `Put ${name} on the chair`,
    folder: (name, n) => `${name}, ${n}`,
    theme: { light: "Switch to light mode", dark: "Switch to dark mode" },
    skin: { wood: "Wood", pixel: "Pixel", clay: "Clay" },
    fill: "pile it up",
    clear: "clear it",
  },
  es: {
    categories: { screenshots: "Capturas", images: "Imágenes", documents: "Documentos", videos: "Vídeos", audio: "Audio", folders: "Carpetas", archives: "Comprimidos", code: "Código", other: "Otros" },
    status: { empty: "Tu escritorio está limpio", light: "Un par de cosas por aquí", medium: "¿Seguimos acumulando?", overflow: "¡Esta silla ya no puede más!" },
    messy: "Tu escritorio, no tanto",
    headline: (n) => n ? `${n} ${n === 1 ? "archivo" : "archivos"} en la silla` : "Tu silla está vacía",
    invite: "Échame un archivo",
    clean: "¡Impecable!",
    target: "Soltar en la silla",
    tidied: (n, folders) => `${n} ${n === 1 ? "archivo ordenado" : "archivos ordenados"} en ${folders} ${folders === 1 ? "carpeta" : "carpetas"}`,
    toss: (name) => `Poner ${name} en la silla`,
    folder: (name, n) => `${name}, ${n}`,
    theme: { light: "Cambiar a modo claro", dark: "Cambiar a modo oscuro" },
    skin: { wood: "Madera", pixel: "Pixel", clay: "Arcilla" },
    fill: "llenarla",
    clear: "vaciarla",
  },
};

const description = $('meta[name="description"]');
const ENGLISH = { "page.title": document.title, "page.description": description.content };
const translatable = [
  ["[data-i18n]", "i18n", (el) => el.textContent, (el, text) => { el.textContent = text; }],
  ["[data-i18n-aria]", "i18nAria", (el) => el.getAttribute("aria-label"), (el, text) => el.setAttribute("aria-label", text)],
  ["[data-i18n-alt]", "i18nAlt", (el) => el.alt, (el, text) => { el.alt = text; }],
];
for (const [selector, key, read] of translatable) {
  for (const el of $$(selector)) ENGLISH[el.dataset[key]] = read(el);
}

// Same rule as the app: the first English or Spanish entry wins, English if there is none.
function preferredLanguage() {
  const saved = store.get("sillita-lang");
  if (saved === "en" || saved === "es") return saved;
  return (navigator.languages ?? [navigator.language])
    .map((tag) => tag.toLowerCase().split("-")[0])
    .find((tag) => tag === "en" || tag === "es") ?? "en";
}

let lang = preferredLanguage();
const t = () => DYNAMIC[lang];

function applyLanguage() {
  const copy = lang === "es" ? SPANISH : ENGLISH;
  document.documentElement.lang = lang;
  const messEl = $("#mess-word");
  if (messEl) {
    const word = lang === "es" ? SPANISH["hero.titleMess"] : "mess.";
    messEl.setAttribute("aria-label", word);
    messEl.innerHTML = [...word].map((ch, i) => `<span class="m${i + 1}">${ch}</span>`).join("");
  }
  document.title = copy["page.title"];
  description.content = copy["page.description"];
  for (const [selector, key, , write] of translatable) {
    for (const el of $$(selector)) write(el, copy[el.dataset[key]] ?? ENGLISH[el.dataset[key]]);
  }
  for (const button of $$("[data-lang]")) button.setAttribute("aria-pressed", button.dataset.lang === lang);
  labelTheme();
  labelGallery();
  renderIcons();
  renderChair();
  renderToast();
  tick();
}

for (const button of $$("[data-lang]")) {
  button.addEventListener("click", () => {
    lang = button.dataset.lang;
    store.set("sillita-lang", lang);
    applyLanguage();
  });
}

/* ---------- Theme ---------- */

const systemDark = matchMedia("(prefers-color-scheme: dark)");
const themeToggle = $("#theme-toggle");
const isDark = () => (document.documentElement.dataset.theme ?? (systemDark.matches ? "dark" : "light")) === "dark";

function labelTheme() {
  themeToggle.setAttribute("aria-label", t().theme[isDark() ? "light" : "dark"]);
}

themeToggle.addEventListener("click", () => {
  const next = isDark() ? "light" : "dark";
  // Back on the system's own theme: forget the choice, so the page follows the system again.
  if ((next === "dark") === systemDark.matches) {
    delete document.documentElement.dataset.theme;
    store.set("sillita-theme", null);
  } else {
    document.documentElement.dataset.theme = next;
    store.set("sillita-theme", next);
  }
  labelTheme();
});
systemDark.addEventListener("change", labelTheme);

/* ---------- Launch video ---------- */

// The markup has native controls, so the video still works without this script.
const video = $("#launch-video"), playButton = $("#launch-play");
video.controls = false;
playButton.hidden = false;

playButton.addEventListener("click", () => {
  video.muted = false;
  video.play().catch(() => {}); // If playback is refused, the native controls are there to retry.
  video.focus({ preventScroll: true });
});
// Also covers playback started from a media key or the context menu.
for (const type of ["play", "focus"]) {
  video.addEventListener(type, () => {
    video.controls = true;
    playButton.hidden = true;
  });
}

/* ---------- Desktop demo ---------- */

const START = ["Screenshot.png", "brief-v2.pdf", "demo.mp4", "References/", "invoice-final.pdf", "beach.heic", "voice-note.m4a", "assets.zip"];
const POOL = [
  "Screenshot (2).png", "notes.md", "logo-final-FINAL.svg", "Screenshot (3).png", "budget.xlsx",
  "screen-recording.mov", "index.html", "Old project/", "contract.docx", "photo-roof.jpg",
  "Screenshot (4).png", "podcast.mp3", "fonts.zip", "config.json", "moodboard.png",
];

// A short version of FileCategory.swift.
const EXTENSIONS = {
  images: "png jpg jpeg gif heic webp svg psd fig",
  documents: "pdf doc docx xls xlsx ppt pptx pages numbers key txt md csv",
  videos: "mp4 mov m4v avi mkv webm",
  audio: "mp3 wav m4a aac flac",
  archives: "zip rar 7z tar gz dmg",
  code: "swift js ts py html css json sh yml",
};
const extensionOf = (name) => name.includes(".") ? name.split(".").pop().toLowerCase() : "";

function categorize(name) {
  if (name.endsWith("/")) return "folders";
  const extension = extensionOf(name);
  const match = Object.keys(EXTENSIONS).find((key) => EXTENSIONS[key].split(" ").includes(extension)) ?? "other";
  return match === "images" && /^screen ?shot/i.test(name) ? "screenshots" : match;
}

const stageFor = (count) => count < 1 ? "empty" : count <= 5 ? "light" : count <= 19 ? "medium" : "overflow";
const STAGES = ["empty", "light", "medium", "overflow"];

const room = $("#room"), icons = $("#icons"), chair = $("#chair"), bubble = $("#bubble"), badge = $("#badge");
const collectButton = $("#collect"), tidyButton = $("#tidy"), toast = $("#toast");

const file = (name) => ({ name, category: categorize(name) });
// Desktop slots hold a file, a folder ({ category, count }) or null, so nothing shifts when one leaves.
let slots = START.map(file);
let pile = [];
let airborne = 0;     // Files still flying: on the pile already, not yet in the count.
let flight = 0;       // Goes up when the pile is replaced, so late landings are ignored.
let poolIndex = 0;
let lastTidy = null;  // { slots, pile, folders } for Undo.
let freshFolders = false;

function fileIcon({ name = "", category, count }) {
  const icon = document.createElement("span");
  icon.className = "file-icon";
  icon.dataset.cat = category;
  const isFolder = count || category === "folders";
  const symbol = isFolder ? "folder" : category === "videos" ? "video"
    : category === "images" || category === "screenshots" ? "image" : "file";
  icon.innerHTML = `<svg aria-hidden="true"><use href="#i-${symbol}"/></svg>`;
  if (symbol === "file" && extensionOf(name)) {
    const label = document.createElement("b");
    label.textContent = extensionOf(name).slice(0, 4).toUpperCase();
    icon.append(label);
  }
  return icon;
}

function renderIcons() {
  icons.replaceChildren(...slots.map((slot, index) => {
    const li = document.createElement("li");
    if (!slot) {
      li.setAttribute("aria-hidden", "true");
      return li;
    }
    const isFolder = Boolean(slot.count);
    const item = document.createElement(isFolder ? "div" : "button");
    const label = document.createElement("span");
    label.textContent = isFolder ? `${t().categories[slot.category]} (${slot.count})` : slot.name;
    item.className = isFolder && freshFolders ? "desk-item folder" : "desk-item";
    if (isFolder) {
      item.style.animationDelay = `${index * 45}ms`;
    } else {
      item.type = "button";
      item.draggable = true;
      item.dataset.index = index;
      item.setAttribute("aria-label", t().toss(slot.name));
    }
    item.append(fileIcon(slot), label);
    li.append(item);
    return li;
  }));
  collectButton.disabled = !slots.some((slot) => slot?.name);
}

function renderChair() {
  const count = pile.length - airborne;
  const stage = stageFor(count);
  const hasFiles = slots.some((slot) => slot?.name);
  chair.dataset.stage = stage;
  badge.hidden = count === 0;
  badge.textContent = count;
  $("#menubar-count").textContent = count || "";
  $("#headline").textContent = t().headline(count);
  $("#status").textContent = count === 0 && hasFiles ? t().messy : t().status[stage];
  bubble.textContent = room.classList.contains("targeted") ? t().target
    : count > 0 ? t().status[stage] : hasFiles ? t().invite : t().clean;
  for (const li of $$("#meter li")) {
    const index = STAGES.indexOf(li.dataset.stage);
    li.classList.toggle("filled", index <= STAGES.indexOf(stage));
    li.classList.toggle("current", li.dataset.stage === stage);
  }
  // As in the app, the main button is Collect until there is something to tidy.
  tidyButton.disabled = pile.length === 0;
  for (const [button, primary] of [[tidyButton, pile.length > 0], [collectButton, pile.length === 0]]) {
    button.classList.toggle("primary", primary);
    button.classList.toggle("secondary", !primary);
  }
}

function renderToast() {
  toast.hidden = !lastTidy;
  if (lastTidy) $("#toast-text").textContent = t().tidied(lastTidy.pile.length, lastTidy.folders);
}

// Same squash and stretch as ChairIllustration in the app.
function bounce(el) {
  if (reducedMotion.matches) return;
  el.animate([
    { transform: "scale(1, 1)" },
    { transform: "scale(1.07, .9)", offset: .16 },
    { transform: "scale(.97, 1.05)", offset: .36 },
    { transform: "scale(1.015, .985)", offset: .62 },
    { transform: "scale(1, 1)" },
  ], { duration: 640, easing: "ease-out" });
}

/** Puts files on the chair. Each entry is { item, from }, with `from` a point inside the room. */
function toss(entries) {
  if (!entries.length) return;
  lastTidy = null;
  renderToast();
  pile.push(...entries.map(({ item }) => item));

  if (reducedMotion.matches) {
    renderChair();
    return;
  }

  airborne += entries.length;
  const current = flight;
  const roomBox = room.getBoundingClientRect();
  const seat = $("#seat").getBoundingClientRect();
  const chairSize = chair.offsetWidth;
  const target = {
    x: seat.left - roomBox.left + seat.width / 2,
    y: seat.bottom - roomBox.top - chairSize * .55,
  };
  entries.forEach(({ item, from }, index) => {
    const flier = fileIcon(item);
    flier.classList.add("flier");
    room.append(flier);
    const x = target.x + (Math.random() - .5) * chairSize * .3 - 22;
    const y = target.y - 26;
    const spin = (Math.random() - .5) * 50;
    const peak = Math.max(-20, Math.min(from.y, y) - 70);
    const animation = flier.animate([
      { transform: `translate(${from.x}px, ${from.y}px) rotate(0)`, easing: "cubic-bezier(.2, .6, .5, 1)" },
      { transform: `translate(${(from.x + x) / 2}px, ${peak}px) rotate(${spin}deg)`, offset: .45, easing: "cubic-bezier(.5, 0, .8, .5)" },
      { transform: `translate(${x}px, ${y}px) rotate(${spin * 1.6}deg) scale(.8)` },
    ], { duration: 560, delay: index * 85, fill: "both" });
    animation.finished.catch(() => {}).then(() => {
      flier.remove();
      if (current !== flight) return;
      airborne -= 1;
      renderChair();
      bounce(chair);
    });
  });
  renderChair();
}

function settle() {
  flight += 1;
  airborne = 0;
  for (const flier of $$(".flier", room)) flier.remove();
}

function pointOf(index) {
  const box = icons.children[index].getBoundingClientRect();
  const roomBox = room.getBoundingClientRect();
  return { x: box.left - roomBox.left + box.width / 2 - 22, y: box.top - roomBox.top + 8 };
}

function takeFromDesktop(indices, from) {
  const entries = indices.map((index) => ({ item: slots[index], from: from ?? pointOf(index) }));
  for (const index of indices) slots[index] = null;
  freshFolders = false;
  const hadFocus = icons.contains(document.activeElement);
  renderIcons();
  toss(entries);
  // The clicked file is gone, so keyboard users continue from the next one.
  if (hadFocus) {
    const left = $$("button", icons);
    (left.find((button) => Number(button.dataset.index) > indices[0]) ?? left[0] ?? tidyButton).focus();
  }
}

function dropFromAbove(items) {
  const width = room.clientWidth;
  toss(items.map((item, index) => ({
    item, from: { x: width * (.3 + .6 * (index + .5) / items.length) - 22, y: -60 },
  })));
}

icons.addEventListener("click", (event) => {
  const button = event.target.closest("button");
  if (button) takeFromDesktop([Number(button.dataset.index)]);
});

collectButton.addEventListener("click", () => {
  takeFromDesktop(slots.flatMap((slot, index) => slot?.name ? [index] : []));
  if (collectButton.disabled) tidyButton.focus();
});

$("#drop").addEventListener("click", () => {
  dropFromAbove(Array.from({ length: 5 }, () => file(POOL[poolIndex++ % POOL.length])));
});

tidyButton.addEventListener("click", () => {
  if (!pile.length) return;
  settle();
  const counts = new Map();
  for (const { category } of pile) counts.set(category, (counts.get(category) ?? 0) + 1);
  lastTidy = { slots: [...slots], pile: [...pile], folders: counts.size };

  for (const [category, count] of counts) {
    const existing = slots.findIndex((slot) => slot?.count && slot.category === category);
    const free = slots.indexOf(null);
    const index = existing >= 0 ? existing : free >= 0 ? free : slots.length;
    slots[index] = { category, count: count + (existing >= 0 ? slots[existing].count : 0) };
  }
  pile = [];
  freshFolders = true;
  renderIcons();
  renderChair();
  renderToast();
  bounce(chair);
  $("#undo").focus({ preventScroll: true });
});

$("#undo").addEventListener("click", () => {
  if (!lastTidy) return;
  ({ slots, pile } = lastTidy);
  lastTidy = null;
  freshFolders = false;
  renderIcons();
  renderChair();
  renderToast();
  bounce(chair);
  tidyButton.focus({ preventScroll: true });
});

$("#reset").addEventListener("click", () => {
  settle();
  slots = START.map(file);
  pile = [];
  poolIndex = 0;
  lastTidy = null;
  freshFolders = false;
  renderIcons();
  renderChair();
  renderToast();
});

// Drag and drop: the sample files, or real ones, of which only the names are read.
let dragged = null;
const setTargeted = (on) => {
  room.classList.toggle("targeted", on);
  renderChair();
};
icons.addEventListener("dragstart", (event) => {
  const button = event.target.closest?.("button");
  if (!button) return;
  dragged = Number(button.dataset.index);
  event.dataTransfer.effectAllowed = "move";
  event.dataTransfer.setData("text/plain", slots[dragged].name);
});
addEventListener("dragend", () => { dragged = null; setTargeted(false); });
room.addEventListener("dragover", (event) => {
  if (dragged === null && !event.dataTransfer.types.includes("Files")) return;
  event.preventDefault();
  if (!room.classList.contains("targeted")) setTargeted(true);
});
room.addEventListener("dragleave", (event) => {
  if (!room.contains(event.relatedTarget)) setTargeted(false);
});
room.addEventListener("drop", (event) => {
  event.preventDefault();
  setTargeted(false);
  const box = room.getBoundingClientRect();
  const from = { x: event.clientX - box.left - 22, y: event.clientY - box.top - 26 };
  if (dragged !== null) {
    takeFromDesktop([dragged], from);
    dragged = null;
  } else {
    toss([...event.dataTransfer.files].map(({ name }) => ({ item: file(name), from })));
  }
});

const demoSkins = $$(".controls [data-skin]");
for (const button of demoSkins) {
  button.addEventListener("click", () => {
    for (const other of demoSkins) other.setAttribute("aria-pressed", other === button);
    for (const img of $$("img", chair)) img.src = `assets/chairs/${button.dataset.skin}-${img.dataset.stage}.webp`;
    bounce(chair);
  });
}

/* ---------- Skins gallery ---------- */

const gallery = $$(".skin-chair");
function labelGallery() {
  for (const button of gallery) {
    const isFull = button.getAttribute("aria-pressed") === "true";
    button.setAttribute("aria-label", `${t().skin[button.dataset.skin]}: ${isFull ? t().clear : t().fill}`);
  }
}
for (const button of gallery) {
  button.addEventListener("click", () => {
    button.setAttribute("aria-pressed", button.getAttribute("aria-pressed") !== "true");
    labelGallery();
    bounce(button);
  });
}

/* ---------- Menu bar clock ---------- */

function tick() {
  $("#clock").textContent = new Intl.DateTimeFormat(lang, {
    weekday: "short", hour: "numeric", minute: "2-digit",
  }).format(new Date());
}
setInterval(tick, 15_000);

applyLanguage();
