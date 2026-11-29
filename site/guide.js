// Mark the chapter being read in the sidebar.
(() => {
  const links = new Map([...document.querySelectorAll(".chapters a")]
    .map((a) => [a.getAttribute("href").slice(1), a]));
  if (!links.size || !("IntersectionObserver" in window)) return;
  const mark = (id) => links.forEach((a, key) => {
    if (key === id) a.setAttribute("aria-current", "true"); else a.removeAttribute("aria-current");
  });
  const seen = new IntersectionObserver((entries) => {
    for (const entry of entries) if (entry.isIntersecting) mark(entry.target.id);
  }, { rootMargin: "-20% 0px -70% 0px" });
  for (const id of links.keys()) {
    const section = document.getElementById(id);
    if (section) seen.observe(section);
  }
})();
