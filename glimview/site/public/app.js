const PHOTOS = [
  {
    src: "assets/photo-1.jpg",
    name: "alpine-twilight.jxl",
    badge: "JXL",
    exif: [
      ["Format", "JPEG XL (10-bit)"],
      ["Resolution", "6048 × 4024"],
      ["File size", "4.8 MB"],
      ["Camera", "Sony A7R V"],
      ["Lens", "FE 35mm f/1.4 GM"],
      ["Exposure", "1/160 s · f/2.0 · ISO 400"],
      ["Color", "Display P3"]
    ]
  },
  {
    src: "assets/photo-2.jpg",
    name: "yosemite-valley.arw",
    badge: "ARW · RAW",
    exif: [
      ["Format", "Sony ARW (14-bit RAW)"],
      ["Resolution", "9504 × 6336"],
      ["File size", "62.4 MB"],
      ["Camera", "Sony A7R V"],
      ["Lens", "FE 24–70mm f/2.8 GM II"],
      ["Exposure", "1/500 s · f/5.6 · ISO 100"],
      ["Color", "Display P3"]
    ]
  },
  {
    src: "assets/photo-3.jpg",
    name: "ridge-sunrise.raf",
    badge: "RAF · RAW",
    exif: [
      ["Format", "Fujifilm RAF (RAW)"],
      ["Resolution", "7728 × 5152"],
      ["File size", "41.2 MB"],
      ["Camera", "FUJIFILM X-T5"],
      ["Lens", "XF 16–55mm f/2.8"],
      ["Exposure", "1/320 s · f/4.0 · ISO 125"],
      ["Color", "Display P3"]
    ]
  }
];

let current = 0;
let zoom = 1;
let rotation = 0;
let showExif = true;

const imgEl = document.getElementById("viewer-image");
const nameEl = document.getElementById("viewer-filename");
const badgeEl = document.getElementById("viewer-badge");
const indexEl = document.getElementById("viewer-index");
const zoomEl = document.getElementById("viewer-zoom");
const exifListEl = document.getElementById("exif-list");
const bodyEl = document.querySelector(".mac-body");
const infoBtn = document.getElementById("btn-info");
const stripEl = document.getElementById("thumb-strip");

function applyTransform() {
  imgEl.style.transform = `scale(${zoom}) rotate(${rotation}deg)`;
  zoomEl.textContent = zoom === 1 ? "Fit" : `${Math.round(zoom * 100)}%`;
}

function renderPhoto(idx) {
  current = (idx + PHOTOS.length) % PHOTOS.length;
  zoom = 1;
  rotation = 0;

  const item = PHOTOS[current];
  imgEl.src = item.src;
  imgEl.alt = item.name;
  nameEl.textContent = item.name;
  badgeEl.textContent = item.badge;
  indexEl.textContent = `${current + 1} / ${PHOTOS.length}`;

  exifListEl.innerHTML = item.exif
    .map(([k, v]) => `<div class="exif-row"><dt>${k}</dt><dd>${v}</dd></div>`)
    .join("");

  document.querySelectorAll(".thumb-btn").forEach((btn, i) => {
    btn.classList.toggle("active", i === current);
  });

  applyTransform();
}

function toggleExif() {
  showExif = !showExif;
  bodyEl.classList.toggle("no-exif", !showExif);
  infoBtn.classList.toggle("active", showExif);
}

PHOTOS.forEach((item, i) => {
  const btn = document.createElement("button");
  btn.type = "button";
  btn.className = "thumb-btn";
  btn.title = item.name;
  btn.innerHTML = `<img src="${item.src}" alt="${item.name}">`;
  btn.addEventListener("click", () => renderPhoto(i));
  stripEl.appendChild(btn);
});

document.getElementById("btn-prev").addEventListener("click", () => renderPhoto(current - 1));
document.getElementById("btn-next").addEventListener("click", () => renderPhoto(current + 1));
document.getElementById("stage-prev").addEventListener("click", () => renderPhoto(current - 1));
document.getElementById("stage-next").addEventListener("click", () => renderPhoto(current + 1));

document.getElementById("btn-zoom-in").addEventListener("click", () => {
  zoom = Math.min(2.25, +(zoom + 0.25).toFixed(2));
  applyTransform();
});

document.getElementById("btn-zoom-out").addEventListener("click", () => {
  zoom = Math.max(0.75, +(zoom - 0.25).toFixed(2));
  applyTransform();
});

document.getElementById("btn-rotate").addEventListener("click", () => {
  rotation = (rotation + 90) % 360;
  applyTransform();
});

infoBtn.addEventListener("click", toggleExif);

window.addEventListener("keydown", (e) => {
  if (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA") return;
  if (e.key === "ArrowLeft") renderPhoto(current - 1);
  else if (e.key === "ArrowRight") renderPhoto(current + 1);
  else if (e.key === "r" || e.key === "R") {
    rotation = (rotation + 90) % 360;
    applyTransform();
  } else if (e.key === "i" || e.key === "I") {
    toggleExif();
  } else if (e.key === "+" || e.key === "=") {
    zoom = Math.min(2.25, +(zoom + 0.25).toFixed(2));
    applyTransform();
  } else if (e.key === "-") {
    zoom = Math.max(0.75, +(zoom - 0.25).toFixed(2));
    applyTransform();
  } else if (e.key === "0") {
    zoom = 1;
    rotation = 0;
    applyTransform();
  }
});

renderPhoto(0);
