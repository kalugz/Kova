(() => {
  const IS_STATIC_CDN = window.location.hostname.endsWith("github.io") || window.location.hostname.endsWith("pages.dev");
  const API_BASE = IS_STATIC_CDN ? "https://homeserver.tail91190b.ts.net" : window.location.origin;
  const GH_RAW = "https://raw.githubusercontent.com/kalugz/Kova/main/get.sh";
  const INSTALL_URL = IS_STATIC_CDN ? GH_RAW : `${window.location.origin}/install`;

  const I18N = {
    en: {
      navFeatures: "Features",
      navGallery: "Showcase",
      navInstall: "Install",
      navReleases: "Releases",
      heroEyebrow: "Hyprland 0.57+ Lua · Quickshell Qt6 · Matugen v4 · OpenRC & systemd",
      heroTitle: 'A sculptural <span class="accent-text">Material You</span> shell for Hyprland.',
      heroSub: "Warm tonal surfaces, 5 seamless bar geometries, Steam Wallpaper Engine Workshop, GPU display calibration, native cursor tinting, and 18-app live theming — all idling at ~129 MB RAM and 0% GPU.",
      paletteLabel: "Try live Matugen palette:",
      cmdStandard: "One-Liner",
      cmdDryRun: "Safe Dry-Run",
      btnCopy: "Copy",
      btnCopied: "Copied ✓",
      statDownloads: "Total Installs & Downloads",
      statStars: "GitHub Stars",
      statVersion: "Latest Release",
      statFootprint: "Idle PSS Footprint",
      statFootprintSub: "0% Idle GPU · Lazy Overlays",
      showKicker: "LIVE VISUAL TOUR",
      showTitle: "Every surface feels crafted together.",
      tabDesktop: "Desktop",
      tabMotion: "In Motion (GIF)",
      tabCC: "Control Center",
      tabStudio: "Kova Studio",
      tabHub: "Kova Hub",
      tabWeather: "Solar Arc Weather",
      tabWheel: "Radial Wheel",
      clickZoom: "Click to zoom",
      featKicker: "BUILT DIFFERENT",
      featTitle: "Power-user engineering, zero desktop bloat.",
      b1Title: "Seamless 4-Edge Bar & Sculpted Dock",
      b1Desc: "Switch live between Sculpted Crown, Island Notch, Floating, Attached, and Pills on Top, Bottom, Left, or Right — with C1 concave shoulders and 0.0 px drawer docking.",
      b2Title: "Live Wallpapers & Steam Workshop",
      b2Desc: "Auto-discovers Steam Wallpaper Engine Workshop items (native, Flatpak & custom drives). Video packs run natively on <code>mpvpaper</code> with Matugen frame sync and a 0% GPU Auto-Pause guard when gaming or covered.",
      b3Title: "GPU Color Calibration & Cursor Tint",
      b3Desc: "Unified 7-parameter GLES 3.00 shader for Brightness, Contrast, Gamma, Digital Vibrance & RGB Gain — plus a native Python Xcursor compiler matching your wallpaper in ~155 ms.",
      b4Title: "18-App Live Auto-Theming",
      b4Desc: "One wallpaper change harmonizes your entire Linux desktop with automatic <code>.bak</code> safety backups and clean toggle-off rollback.",
      b5Title: "Depth Lockscreen & Matching SDDM",
      b5Desc: "Places a sculptural two-tone clock behind your wallpaper's foreground mountains or skyline via cached RGBA cutouts — matched 1:1 with Kova's custom Qt6 SDDM login theme.",
      b6Title: "Ambient StandBy, Solar Arc Weather, PipeWire EQ & Power Tools",
      b6Desc: "Full-screen multi-monitor Ambient karaoke & vinyl StandBy (<code>SUPER+Shift+A</code>), Solar Arc 5-day weather dome, 10-band PipeWire DSP EQ, 2-Pane Clipboard Studio with pinned snippets, Drop-Down Quake Scratchpads (<code>SUPER+~</code>), Multi-Tab Markdown Checklists, OCR/QR Capture Studio & Optical Loupe.",
      instKicker: "PORTABLE ACROSS LINUX",
      instTitle: "First-class Arch, Gentoo, Fedora, openSUSE & NixOS.",
      relKicker: "RECENT RELEASES",
      relTitle: "Shipped fast, engineered carefully.",
      btnKofiNav: "Buy a Kova",
      supportTitle: "Enjoying Kova? Buy me a Kova!",
      supportDesc: 'Kova is 100% free, open-source, and self-hosted on a home lab. Named after the Polish word “kawa” (coffee) — optional Ko-fi tips directly fuel the next release.',
      supportBtn: "Support on Ko-fi",
      footerTag: 'Named after Polish "kawa" (coffee) · Self-hosted on Kova Home Lab',
    },
    pl: {
      navFeatures: "Funkcje",
      navGallery: "Galeria",
      navInstall: "Instalacja",
      navReleases: "Wydania",
      heroEyebrow: "Hyprland 0.57+ Lua · Quickshell Qt6 · Matugen v4 · OpenRC i systemd",
      heroTitle: 'Rzeźbiony shell <span class="accent-text">Material You</span> dla Hyprlanda.',
      heroSub: "Ciepłe powierzchnie tonalne, 5 stylów paska na każdej krawędzi, Steam Wallpaper Engine Workshop, kalibracja GPU, własne kolory kursora i auto-motywy dla 18 aplikacji — przy zaledwie ~129 MB RAM i 0% GPU w spoczynku.",
      paletteLabel: "Przetestuj paletę Matugen:",
      cmdStandard: "Jedna linia",
      cmdDryRun: "Podgląd Dry-Run",
      btnCopy: "Kopiuj",
      btnCopied: "Skopiowano ✓",
      statDownloads: "Łączne instalacje i pobrania",
      statStars: "Gwiazdki GitHub",
      statVersion: "Najnowsze wydanie",
      statFootprint: "Zużycie RAM (PSS)",
      statFootprintSub: "0% GPU w spoczynku · Leniwe nakładki",
      showKicker: "PODGLĄD NA ŻYWO",
      showTitle: "Każdy detal pasuje do reszty.",
      tabDesktop: "Pulpit",
      tabMotion: "W ruchu (GIF)",
      tabCC: "Centrum Sterowania",
      tabStudio: "Kova Studio",
      tabHub: "Kova Hub",
      tabWeather: "Pogoda Solar Arc",
      tabWheel: "Koło Akcji",
      clickZoom: "Kliknij aby powiększyć",
      featKicker: "INNA LIGA",
      featTitle: "Inżynieria dla power-userów, zero ociężałości.",
      b1Title: "Pasek na 4 krawędziach i Sculpted Dock",
      b1Desc: "Przełączaj w locie między Sculpted Crown, Island, Floating, Attached i Pills (góra/dół/lewo/prawo) — z wklęsłymi łukami C1 i dokowaniem 0.0 px.",
      b2Title: "Żywe tapety i Steam Wallpaper Engine",
      b2Desc: "Automatycznie skanuje Steam Workshop (431960, natywny, Flatpak i inne dyski). Tapety wideo działają natywnie na <code>mpvpaper</code> z synchronizacją Matugen i auto-pauzą 0% GPU.",
      b3Title: "Kalibracja GPU i Studio Kolorów Kursora",
      b3Desc: "7-parametrowy shader GLES 3.00 (Jasność, Kontrast, Gamma, Vibrance, RGB Gain) + natywny kompilator Xcursor w Pythonie dopasowujący kursor do tapety w ~155 ms.",
      b4Title: "Auto-motywy dla 18 aplikacji",
      b4Desc: "Jedna zmiana tapety od razu harmonizuje cały pulpit z bezpiecznymi kopiami <code>.bak</code> i czystym cofaniem zmian.",
      b5Title: "Depth Lockscreen i pasujący SDDM Qt6",
      b5Desc: "Dwutonowy zegar za górami/pierwszym planem tapety przy 0% dodatkowego GPU — identyczny 1:1 z ekranem logowania Kova SDDM Qt6.",
      b6Title: "Ambient StandBy, Pogoda Solar Arc, PipeWire EQ i Narzędzia",
      b6Desc: "Pełnoekranowy tryb Ambient karaoke &amp; vinyl (<code>SUPER+Shift+A</code>), 5-dniowa pogoda Solar Arc, 10-pasmowy EQ PipeWire, 2-panelowy schowek z przypinaniem, terminale Quake (<code>SUPER+~</code>), notatki Markdown z checklistami, OCR/QR i Lupa Optyczna.",
      instKicker: "DZIAŁA WSZĘDZIE NA LINUKSIE",
      instTitle: "Pełne wsparcie Arch, Gentoo, Fedora, openSUSE i NixOS.",
      relKicker: "OSTATNIE WYDANIA",
      relTitle: "Szybki rozwój, solidna architektura.",
      btnKofiNav: "Postaw kawę",
      supportTitle: "Podoba Ci się Kova? Postaw mi kawę!",
      supportDesc: 'Kova jest w 100% darmowa, open-source i hostowana na domowym serwerze. Nazwa pochodzi od polskiej „kawy” — opcjonalne wsparcie na Ko-fi bezpośrednio napędza kolejne wydania.',
      supportBtn: "Wesprzyj na Ko-fi",
      footerTag: 'Nazwa pochodzi od polskiej „kawy” · Self-hosted na Kova Home Lab',
    },
  };

  const SHOWCASE = [
    { src: "./assets/kova-desktop.jpg?v=5", caption: "Desktop Depth Clock (iOS 26), Sculpted Bar & Floating Dock" },
    { src: IS_STATIC_CDN ? "https://raw.githubusercontent.com/kalugz/Kova/main/screenshots/kova-demo.gif?v=5" : "./assets/kova-demo.gif", caption: "In Motion — Depth Clock, Kova Hub, Studio Canvas, Control Center & Game Bar" },
    { src: "./assets/kova-control-center.jpg?v=5", caption: "Editable Control Center Tile Grid, Peripheral Batteries & Tiled Workflow" },
    { src: "./assets/kova-studio-v46.jpg?v=5", caption: "Modular Lazy-Loaded Kova Studio v5.0 (17 Visual Customization Tabs)" },
    { src: "./assets/kova-studio-canvas.jpg?v=5", caption: "Unified Studio Canvas — Live Desktop, Lockscreen & Dock Editor (SUPER + Alt + W)" },
    { src: "./assets/kova-gamebar.jpg?v=5", caption: "Lazy-Loaded In-Game HUD Game Bar (SUPER + Shift + G)" },
    { src: "./assets/kova-weather.jpg?v=5", caption: "Kova Solar Arc Weather — Moon Phase, UV Index, Pressure & 24h Wave" },
    { src: "./assets/kova-hub.jpg?v=5", caption: "Kova Hub — Synced Karaoke Lyrics, Cava Visualizer & Wavy Progress Bar" },
  ];

  const DISTROS = {
    arch: {
      name: "Arch Linux / CachyOS / EndeavourOS / Garuda",
      desc: "Full interactive TUI installer with automatic pacman + paru/yay dependency resolution, GPU driver detection, SDDM/Ly login manager picker, and safe backups.",
      notes: ["pacman + paru/yay", "Auto AMD / Intel / NVIDIA", "SDDM / Ly option"],
      code: () => `# Recommended one-line installer:\ncurl -fsSL ${INSTALL_URL} | bash\n\n# Safe preview first (zero changes):\ncurl -fsSL ${INSTALL_URL} | bash -s -- --dry-run`,
    },
    gentoo: {
      name: "Gentoo Linux (OpenRC + elogind & systemd)",
      desc: "First-class Portage integration: auto-configures guru & hyproverlay, writes clean USE flags to /etc/portage/package.use/kova, supports --binpkg, and configures OpenRC/elogind power & PipeWire.",
      notes: ["OpenRC + elogind", "systemd ready", "Portage --binpkg", "guru + hyproverlay"],
      code: () => `# Recommended with Portage binary packages:\ncurl -fsSL ${INSTALL_URL} | bash -s -- --binpkg\n\n# Or verify installed deps first:\n./deps.sh --check-only && ./install.sh --skip-deps`,
    },
    fedora: {
      name: "Fedora Workstation / Atomic",
      desc: "Installs core packages via dnf + COPR repositories (Hyprland & Quickshell) and links the complete Material 3 desktop with zero manual wiring.",
      notes: ["dnf + COPR", "SELinux friendly", "Interactive TUI"],
      code: () => `curl -fsSL ${INSTALL_URL} | bash\n\n# Verify all runtime components afterwards:\nkova-ctl --doctor`,
    },
    opensuse: {
      name: "openSUSE Tumbleweed / Slowroll",
      desc: "Uses zypper + OBS repositories for Hyprland 0.57+ Lua & Quickshell with clean automatic config backup to ~/.local/share/kova/backups/.",
      notes: ["zypper + OBS", "Tumbleweed tested", "1-click rollback"],
      code: () => `curl -fsSL ${INSTALL_URL} | bash\n\n# Update anytime later:\nkova-update`,
    },
    nixos: {
      name: "NixOS (Declarative)",
      desc: "Declare Hyprland 0.57+, Quickshell, Matugen v4, awww, and optional mpvpaper/ffmpeg in configuration.nix, then deploy Kova configs cleanly with --skip-deps.",
      notes: ["Declarative packages", "--skip-deps symlink mode", "Zero imperatively touched store"],
      code: () => `git clone https://github.com/kalugz/Kova.git ~/Kova\ncd ~/Kova\n./install.sh --skip-deps`,
    },
  };

  let curLang = localStorage.getItem("kova_lang") || "en";
  let curInstallMode = "standard";
  let curDistro = "arch";

  const $ = (id) => document.getElementById(id);

  function setPalette(name) {
    document.documentElement.setAttribute("data-theme", name);
    localStorage.setItem("kova_palette", name);
    document.querySelectorAll("#palette-swatches .swatch").forEach((el) => {
      el.classList.toggle("active", el.dataset.palette === name);
    });
  }

  function setSurface(mode) {
    document.documentElement.setAttribute("data-surface", mode);
    localStorage.setItem("kova_surface", mode);
    $("surface-label").textContent = mode === "frosted" ? "Frosted" : "Solid";
  }

  function applyLang(lang) {
    curLang = lang === "pl" ? "pl" : "en";
    localStorage.setItem("kova_lang", curLang);
    document.documentElement.lang = curLang;
    $("lang-toggle").textContent = curLang.toUpperCase();
    const dict = I18N[curLang];
    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const key = el.getAttribute("data-i18n");
      if (dict[key]) el.innerHTML = dict[key];
    });
  }

  function getHeroCommand(mode) {
    if (mode === "binpkg") return `curl -fsSL ${INSTALL_URL} | bash -s -- --binpkg`;
    if (mode === "dryrun") return `curl -fsSL ${INSTALL_URL} | bash -s -- --dry-run`;
    if (mode === "github") return `curl -fsSL ${GH_RAW} | bash`;
    return `curl -fsSL ${INSTALL_URL} | bash`;
  }

  function renderHeroCmd() {
    $("hero-cmd").textContent = getHeroCommand(curInstallMode);
  }

  function renderDistro(id) {
    curDistro = id;
    const d = DISTROS[id] || DISTROS.arch;
    $("distro-name").textContent = d.name;
    $("distro-desc").textContent = d.desc;
    $("distro-notes").innerHTML = d.notes.map((n) => `<span>${n}</span>`).join("");
    $("distro-code").textContent = d.code();
    document.querySelectorAll("#distro-tabs .dtab").forEach((b) => {
      b.classList.toggle("active", b.dataset.distro === id);
    });
  }

  async function copyText(text, btn, trackEventName) {
    try {
      await navigator.clipboard.writeText(text);
    } catch {
      const ta = document.createElement("textarea");
      ta.value = text;
      document.body.appendChild(ta);
      ta.select();
      document.execCommand("copy");
      ta.remove();
    }
    const orig = btn.textContent;
    btn.classList.add("copied");
    btn.textContent = I18N[curLang].btnCopied;
    setTimeout(() => {
      btn.classList.remove("copied");
      btn.textContent = orig;
    }, 1700);
    if (trackEventName) trackEvent(trackEventName);
  }

  function animateNumber(el, target) {
    const start = parseInt(el.dataset.val || "0", 10) || 0;
    const end = Number(target) || 0;
    el.dataset.val = String(end);
    if (start === end) {
      el.textContent = end.toLocaleString();
      return;
    }
    const t0 = performance.now();
    const dur = 520;
    const tick = (now) => {
      const p = Math.min(1, (now - t0) / dur);
      const eased = 1 - Math.pow(1 - p, 3);
      el.textContent = Math.round(start + (end - start) * eased).toLocaleString();
      if (p < 1) requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  }

  function renderStats(st) {
    if (!st) return;
    if (st.version) {
      $("nav-version").textContent = st.version;
      $("stat-version").textContent = st.version;
    }
    if (typeof st.stars === "number") {
      $("nav-stars").textContent = `★ ${st.stars}`;
      animateNumber($("stat-stars"), st.stars);
      $("stat-forks").textContent = `${st.forks || 0} forks · kalugz/Kova`;
    }
    if (typeof st.totalDownloads === "number") {
      animateNumber($("stat-downloads"), st.totalDownloads);
      $("stat-downloads-sub").textContent =
        `${st.scriptInstalls || 0} script · ${st.copyInstalls || 0} copies · ${st.uniqueVisitors || 0} visits`;
    }
    if (st.releaseDate) {
      $("stat-date").textContent = `Published ${st.releaseDate}`;
    }
    if (Array.isArray(st.recentReleases) && st.recentReleases.length > 0) {
      $("releases-grid").innerHTML = st.recentReleases.slice(0, 3).map((r) => `
        <a class="release-card surface-card" href="${r.url}" target="_blank" rel="noopener">
          <span class="rel-tag">${r.tag}</span>
          <span class="rel-name">${r.name.replace(/^Kova\s+v[\d.]+\s*[—-]\s*/i, "")}</span>
          <span class="rel-date">${r.date || ""}</span>
        </a>
      `).join("");
    }
  }

  async function loadStats() {
    try {
      const res = await fetch(`${API_BASE}/api/stats`, { cache: "no-store" });
      if (res.ok) {
        renderStats(await res.json());
        return;
      }
    } catch {}
    // Graceful fallback straight to GitHub API if home server is temporarily offline
    try {
      const [rRepo, rRel] = await Promise.all([
        fetch("https://api.github.com/repos/kalugz/Kova"),
        fetch("https://api.github.com/repos/kalugz/Kova/releases?per_page=3"),
      ]);
      const repo = rRepo.ok ? await rRepo.json() : {};
      const rels = rRel.ok ? await rRel.json() : [];
      renderStats({
        version: rels[0]?.tag_name || "v5.0.2",
        stars: typeof repo.stargazers_count === "number" ? repo.stargazers_count : 14,
        forks: typeof repo.forks_count === "number" ? repo.forks_count : 1,
        releaseDate: (rels[0]?.published_at || "").slice(0, 10),
        recentReleases: Array.isArray(rels) ? rels.map((r) => ({ tag: r.tag_name, name: r.name || r.tag_name, date: (r.published_at || "").slice(0, 10), url: r.html_url })) : [],
      });
    } catch {}
  }

  async function trackEvent(eventName) {
    try {
      const res = await fetch(`${API_BASE}/api/track`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ event: eventName }),
      });
      if (res.ok) renderStats(await res.json());
    } catch {}
  }

  // Init saved preferences
  setPalette(localStorage.getItem("kova_palette") || "espresso");
  setSurface(localStorage.getItem("kova_surface") || "frosted");
  applyLang(curLang);
  renderHeroCmd();
  renderDistro("arch");

  // Palette buttons
  document.querySelectorAll("#palette-swatches .swatch").forEach((btn) => {
    btn.addEventListener("click", () => setPalette(btn.dataset.palette));
  });

  // Surface Frosted <-> Solid toggle
  $("surface-toggle").addEventListener("click", () => {
    const cur = document.documentElement.getAttribute("data-surface");
    setSurface(cur === "frosted" ? "solid" : "frosted");
  });

  // Language EN <-> PL toggle
  $("lang-toggle").addEventListener("click", () => {
    applyLang(curLang === "en" ? "pl" : "en");
  });

  // Hero install tabs + copy
  document.querySelectorAll("#hero-install-tabs .itab").forEach((btn) => {
    btn.addEventListener("click", () => {
      curInstallMode = btn.dataset.mode;
      document.querySelectorAll("#hero-install-tabs .itab").forEach((b) => b.classList.toggle("active", b === btn));
      renderHeroCmd();
    });
  });

  $("hero-copy").addEventListener("click", () => {
    copyText(getHeroCommand(curInstallMode), $("hero-copy-txt"), "copy_install");
  });

  // Distro tabs + copy
  document.querySelectorAll("#distro-tabs .dtab").forEach((btn) => {
    btn.addEventListener("click", () => renderDistro(btn.dataset.distro));
  });
  $("distro-copy").addEventListener("click", () => {
    copyText($("distro-code").textContent, $("distro-copy"), "copy_install");
  });

  // Showcase switcher + lightbox
  let curShotIdx = 0;
  document.querySelectorAll("#showcase-tabs .stab").forEach((btn) => {
    btn.addEventListener("click", () => {
      curShotIdx = Number(btn.dataset.idx) || 0;
      const item = SHOWCASE[curShotIdx];
      document.querySelectorAll("#showcase-tabs .stab").forEach((b) => b.classList.toggle("active", b === btn));
      const img = $("showcase-img");
      img.style.opacity = "0.25";
      setTimeout(() => {
        img.src = item.src;
        img.alt = item.caption;
        $("showcase-caption-title").textContent = item.caption;
        img.style.opacity = "1";
      }, 110);
    });
  });

  $("showcase-stage").addEventListener("click", () => {
    $("lightbox-img").src = SHOWCASE[curShotIdx].src;
    $("lightbox").classList.add("open");
    $("lightbox").setAttribute("aria-hidden", "false");
  });
  const closeLb = () => {
    $("lightbox").classList.remove("open");
    $("lightbox").setAttribute("aria-hidden", "true");
  };
  $("lightbox-close").addEventListener("click", closeLb);
  $("lightbox").addEventListener("click", (e) => { if (e.target === $("lightbox")) closeLb(); });
  document.addEventListener("keydown", (e) => { if (e.key === "Escape") closeLb(); });

  // Interactive Bar Style Demo
  document.querySelectorAll("#bar-demo-btns .mchip").forEach((btn) => {
    btn.addEventListener("click", () => {
      $("mini-desktop").setAttribute("data-barstyle", btn.dataset.style);
      document.querySelectorAll("#bar-demo-btns .mchip").forEach((b) => b.classList.toggle("active", b === btn));
    });
  });

  // Interactive Display Vibrance & Cursor Tint Playground
  $("cal-vib-slider").addEventListener("input", (e) => {
    const v = Number(e.target.value);
    $("cal-preview").style.filter = `saturate(${v / 100}) contrast(${0.92 + (v - 100) * 0.002})`;
    $("cal-badge").textContent = `Vibrance ${v}%`;
  });
  document.querySelectorAll("#cur-dots button").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.documentElement.style.setProperty("--cur-fill", btn.dataset.c);
      document.querySelectorAll("#cur-dots button").forEach((b) => b.classList.toggle("active", b === btn));
    });
  });

  // Track GitHub release clicks + initial page view
  $("nav-github").addEventListener("click", () => trackEvent("github_release"));
  loadStats();
  trackEvent("page_view");
})();
