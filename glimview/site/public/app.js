const PHOTOS = [
  {
    src: "assets/photo-1.jpg",
    name: "alpine-twilight.jxl",
    exif: [
      ["Format", "JPEG XL"],
      ["File size", "4.8 MB"],
      ["Dimensions", "6048 × 4024"],
      ["Camera", "Sony ILCE-7RM5"],
      ["Lens", "FE 35mm F1.4 GM"],
      ["Focal length", "35 mm"],
      ["Aperture", "f/2.0"],
      ["Shutter", "1/160 s"],
      ["ISO", "400"]
    ]
  },
  {
    src: "assets/photo-2.jpg",
    name: "yosemite-valley.arw",
    exif: [
      ["Format", "Sony ARW (RAW)"],
      ["File size", "62.4 MB"],
      ["Dimensions", "9504 × 6336"],
      ["Camera", "Sony ILCE-7RM5"],
      ["Lens", "FE 24-70mm F2.8 GM II"],
      ["Focal length", "32 mm"],
      ["Aperture", "f/5.6"],
      ["Shutter", "1/500 s"],
      ["ISO", "100"]
    ]
  },
  {
    src: "assets/photo-3.jpg",
    name: "ridge-sunrise.raf",
    exif: [
      ["Format", "Fujifilm RAF (RAW)"],
      ["File size", "41.2 MB"],
      ["Dimensions", "7728 × 5152"],
      ["Camera", "FUJIFILM X-T5"],
      ["Lens", "XF16-55mmF2.8 R LM WR"],
      ["Focal length", "23 mm"],
      ["Aperture", "f/4.0"],
      ["Shutter", "1/320 s"],
      ["ISO", "125"]
    ]
  }
];

let current = 0;
let zoom = 1;
let rotation = 0;
let panX = 0;
let panY = 0;
let dragging = false;
let dragStartX = 0;
let dragStartY = 0;

const stageEl = document.getElementById("canvas-stage");
const imgEl = document.getElementById("viewer-image");
const pillNameEl = document.getElementById("pill-filename");
const pillCounterEl = document.getElementById("pill-counter");
const pillZoomEl = document.getElementById("pill-zoom");
const pillZoomSepEl = document.getElementById("pill-zoom-sep");
const statusPillEl = document.getElementById("status-pill");
const pillToggleBtn = document.getElementById("btn-pill-toggle");
const popoverEl = document.getElementById("info-popover");
const popoverTitleEl = document.getElementById("popover-filename");
const exifListEl = document.getElementById("exif-list");
const infoBtn = document.getElementById("btn-info");

function applyTransform() {
  if (zoom <= 1) {
    panX = 0;
    panY = 0;
  }
  imgEl.style.transform = `translate(${panX}px, ${panY}px) scale(${zoom}) rotate(${rotation}deg)`;
  stageEl.classList.toggle("zoomed", zoom > 1);

  const showZoom = zoom !== 1;
  pillZoomEl.hidden = !showZoom;
  pillZoomSepEl.hidden = !showZoom;
  pillZoomEl.textContent = `${Math.round(zoom * 100)}%`;
}

function renderPhoto(idx) {
  current = (idx + PHOTOS.length) % PHOTOS.length;
  zoom = 1;
  rotation = 0;
  panX = 0;
  panY = 0;

  const item = PHOTOS[current];
  imgEl.src = item.src;
  imgEl.alt = item.name;
  pillNameEl.textContent = item.name;
  pillCounterEl.textContent = `${current + 1} / ${PHOTOS.length}`;
  popoverTitleEl.textContent = item.name;

  exifListEl.innerHTML = item.exif
    .map(([k, v]) => `<div class="exif-row"><dt>${k}</dt><dd>${v}</dd></div>`)
    .join("");

  applyTransform();
}

function setZoom(next) {
  zoom = Math.max(1, Math.min(3, +next.toFixed(2)));
  applyTransform();
}

function toggleInfo() {
  const willShow = popoverEl.hidden;
  popoverEl.hidden = !willShow;
  infoBtn.classList.toggle("active", willShow);
}

function togglePill() {
  const collapsed = statusPillEl.classList.toggle("collapsed");
  pillToggleBtn.textContent = collapsed ? "+" : "—";
}

document.getElementById("btn-prev").addEventListener("click", () => renderPhoto(current - 1));
document.getElementById("btn-next").addEventListener("click", () => renderPhoto(current + 1));
document.getElementById("btn-zoom-in").addEventListener("click", () => setZoom(zoom + 0.35));
document.getElementById("btn-zoom-out").addEventListener("click", () => setZoom(zoom - 0.35));
document.getElementById("btn-fit").addEventListener("click", () => {
  zoom = 1;
  rotation = 0;
  panX = 0;
  panY = 0;
  applyTransform();
});
document.getElementById("btn-rot-left").addEventListener("click", () => {
  rotation = (rotation - 90 + 360) % 360;
  applyTransform();
});
document.getElementById("btn-rot-right").addEventListener("click", () => {
  rotation = (rotation + 90) % 360;
  applyTransform();
});
infoBtn.addEventListener("click", toggleInfo);
pillToggleBtn.addEventListener("click", togglePill);

stageEl.addEventListener("pointerdown", (e) => {
  if (zoom <= 1 || e.target.closest(".status-pill, .info-popover")) return;
  dragging = true;
  dragStartX = e.clientX - panX;
  dragStartY = e.clientY - panY;
  stageEl.classList.add("dragging");
  stageEl.setPointerCapture(e.pointerId);
});

stageEl.addEventListener("pointermove", (e) => {
  if (!dragging) return;
  panX = Math.max(-360, Math.min(360, e.clientX - dragStartX));
  panY = Math.max(-240, Math.min(240, e.clientY - dragStartY));
  applyTransform();
});

const stopDrag = () => {
  dragging = false;
  stageEl.classList.remove("dragging");
};
stageEl.addEventListener("pointerup", stopDrag);
stageEl.addEventListener("pointercancel", stopDrag);

window.addEventListener("keydown", (e) => {
  if (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA") return;
  if (e.key === "ArrowLeft") renderPhoto(current - 1);
  else if (e.key === "ArrowRight") renderPhoto(current + 1);
  else if (e.key === "[") {
    rotation = (rotation - 90 + 360) % 360;
    applyTransform();
  } else if (e.key === "]") {
    rotation = (rotation + 90) % 360;
    applyTransform();
  } else if (e.key === "i" || e.key === "I") {
    toggleInfo();
  } else if (e.key === "+" || e.key === "=") {
    setZoom(zoom + 0.35);
  } else if (e.key === "-") {
    setZoom(zoom - 0.35);
  } else if (e.key === "0") {
    zoom = 1;
    rotation = 0;
    panX = 0;
    panY = 0;
    applyTransform();
  }
});

renderPhoto(0);
