(() => {
  const system = matchMedia("(prefers-color-scheme: dark)");
  const darkRules = [...document.styleSheets]
    .flatMap(sheet => [...sheet.cssRules])
    .filter(rule => rule.media?.mediaText.includes("prefers-color-scheme"));
  let chosen = null;
  try { chosen = localStorage.getItem("theme"); } catch {}

  const isDark = () => chosen ? chosen === "dark" : system.matches;

  function show() {
    const query = scheme => !chosen ? `(prefers-color-scheme: ${scheme})` : chosen === scheme ? "all" : "not all";
    darkRules.forEach(rule => rule.media.mediaText = query("dark"));
    document.querySelectorAll("[data-scheme]").forEach(element => element.setAttribute("media", query(element.dataset.scheme)));
    document.documentElement.style.colorScheme = chosen ?? "";
    document.querySelector(".theme")?.setAttribute("aria-pressed", isDark());
  }

  function toggle() {
    const next = isDark() ? "light" : "dark";
    chosen = (next === "dark") === system.matches ? null : next;
    try { chosen ? localStorage.setItem("theme", chosen) : localStorage.removeItem("theme"); } catch {}
    show();
  }

  show();
  system.addEventListener("change", show);
  document.addEventListener("readystatechange", () => {
    if (document.readyState !== "interactive") return;
    const button = document.querySelector(".theme");
    button.hidden = false;
    button.addEventListener("click", toggle);
    show();
  });
})();
