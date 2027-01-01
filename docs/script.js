(function () {
  'use strict';

  const SHOTS = [
    {
      key: 'home',
      badge: 'Home',
      title: 'Home Overview',
      src: 'assets/screenshots/home.png',
      alt: 'Daylog Home overview screen with one-tap quick logging and 2x2 bento summary',
      caption: 'One-tap +250 ml water, + Food, and + Activity buttons, daily target rings, medications, currently reading, and 7-day rhythm strip.'
    },
    {
      key: 'journal',
      badge: 'Journal',
      title: 'Daily Journal',
      src: 'assets/screenshots/journal.png',
      alt: 'Daily Journal with focused category tabs and semantic colors',
      caption: 'Centered + Add to journal tab with color-coded sections for Mood, Sleep, Water, Food, Activity, Books, Medications, Habits, Body & BMI, and Notes.'
    },
    {
      key: 'ideas',
      badge: 'Ideas',
      title: 'Activity Ideas',
      src: 'assets/screenshots/ideas.png',
      alt: 'Activity Ideas suggesting approximate movement options',
      caption: 'Optional rough sport & duration ideas comparing logged food minus already-logged sports, with effort filters and 1-tap logging.'
    },
    {
      key: 'history',
      badge: 'History',
      title: 'History & Calendar',
      src: 'assets/screenshots/history.png',
      alt: 'History calendar with monthly highlights and daily summary',
      caption: 'Interactive monthly calendar highlighting logged days with full structured day reports, adult-only BMI info, and edit/delete controls.'
    },
    {
      key: 'analytics',
      badge: 'Analytics',
      title: 'Analytics Overview',
      src: 'assets/screenshots/analytics.png',
      alt: 'Analytics overview with color-coded tiles and range picker',
      caption: 'Week, Month, 90D, and Year views with period average rings, dashed target lines, reading progress, and honest missing-day gaps.'
    },
    {
      key: 'settings',
      badge: 'Settings',
      title: 'Settings & Appearance Studio',
      src: 'assets/screenshots/settings.png',
      alt: 'Settings with Appearance Studio, units, widgets, and offline backup',
      caption: '8 color themes, Monet Dynamic Color, AMOLED black, corner styles, text size, PIN & biometric lock, 4 widgets, and JSON / SQLite backups.'
    },
    {
      key: 'report',
      badge: 'Report',
      title: 'Day Detail Report',
      src: 'assets/screenshots/report.png',
      alt: 'Day detail report with food logs, activities, and non-medical disclaimer',
      caption: 'Structured food & snack logs, physical activities with approx. kcal, completed habits, and personal notes.'
    },
    {
      key: 'entries',
      badge: 'Search',
      title: 'All Entries & Search',
      src: 'assets/screenshots/entries.png',
      alt: 'Searchable chronological All Entries list',
      caption: 'Chronological list grouped by month with instant local search across notes, moods, foods, and activities.'
    },
    {
      key: 'charts-energy',
      badge: 'Charts',
      title: 'Activity & Energy Charts',
      src: 'assets/screenshots/charts-energy.png',
      alt: 'Physical activity bar chart and energy estimates summary',
      caption: 'Active minutes with target reference line and rough food intake vs. activity burn comparison with clear non-medical disclaimer.'
    },
    {
      key: 'charts-mood',
      badge: 'Mood',
      title: 'Mood Trend & Breakdown',
      src: 'assets/screenshots/charts-mood.png',
      alt: 'Mood overview trend and frequency distribution',
      caption: 'Interactive mood timeline paired with proportional tonal frequency bars.'
    },
    {
      key: 'charts-habits',
      badge: 'Habits',
      title: 'Habits & Weight Log',
      src: 'assets/screenshots/charts-habits.png',
      alt: 'Neutral weight log and habit consistency wavy bars',
      caption: 'Habit completion rates with Material 3 Expressive wavy progress bars and neutral optional weight chart.'
    },
    {
      key: 'about',
      badge: 'About',
      title: 'About Daylog',
      src: 'assets/screenshots/about.png',
      alt: 'About Daylog screen with version diagnostics and credits',
      caption: 'App version info, local database diagnostics, open-source MIT license, and creator credits.'
    }
  ];

  const root = document.documentElement;

  function safeSetStorage(key, value) {
    try {
      localStorage.setItem(key, value);
    } catch (_) {
      // Ignore private browsing storage errors.
    }
  }

  function safeGetStorage(key) {
    try {
      return localStorage.getItem(key);
    } catch (_) {
      return null;
    }
  }

  // Restore saved palette, AMOLED, and corner style across all pages
  const savedPalette = safeGetStorage('daylog-palette') || 'forest';
  const savedAmoled = safeGetStorage('daylog-amoled') === 'true';
  const savedCorners = safeGetStorage('daylog-corners') || 'balanced';
  root.setAttribute('data-palette', savedPalette);
  root.setAttribute('data-amoled', String(savedAmoled));
  root.setAttribute('data-corners', savedCorners);

  function syncStudioControls() {
    const curTheme = root.getAttribute('data-theme') || 'light';
    const curAmoled = root.getAttribute('data-amoled') === 'true';
    const curPalette = root.getAttribute('data-palette') || 'forest';
    const curCorners = root.getAttribute('data-corners') || 'balanced';

    document.querySelectorAll('[data-set-palette]').forEach((btn) => {
      const active = btn.dataset.setPalette === curPalette;
      btn.classList.toggle('is-active', active);
      btn.setAttribute('aria-pressed', String(active));
    });

    const activeMode = curTheme === 'dark' ? (curAmoled ? 'amoled' : 'dark') : 'light';
    document.querySelectorAll('[data-set-mode]').forEach((btn) => {
      const active = btn.dataset.setMode === activeMode;
      btn.classList.toggle('is-active', active);
      btn.setAttribute('aria-pressed', String(active));
    });

    document.querySelectorAll('[data-set-corners]').forEach((btn) => {
      const active = btn.dataset.setCorners === curCorners;
      btn.classList.toggle('is-active', active);
      btn.setAttribute('aria-pressed', String(active));
    });
  }

  // Header Theme Toggle
  const themeToggle = document.getElementById('theme-toggle');
  if (themeToggle) {
    themeToggle.addEventListener('click', () => {
      const next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
      root.setAttribute('data-theme', next);
      safeSetStorage('daylog-theme', next);
      syncStudioControls();
    });
  }

  // Live Appearance Studio Controls (Home page)
  document.querySelectorAll('[data-set-palette]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const palette = btn.dataset.setPalette || 'forest';
      root.setAttribute('data-palette', palette);
      safeSetStorage('daylog-palette', palette);
      syncStudioControls();
    });
  });

  document.querySelectorAll('[data-set-mode]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const mode = btn.dataset.setMode || 'light';
      if (mode === 'light') {
        root.setAttribute('data-theme', 'light');
        root.setAttribute('data-amoled', 'false');
        safeSetStorage('daylog-theme', 'light');
        safeSetStorage('daylog-amoled', 'false');
      } else if (mode === 'dark') {
        root.setAttribute('data-theme', 'dark');
        root.setAttribute('data-amoled', 'false');
        safeSetStorage('daylog-theme', 'dark');
        safeSetStorage('daylog-amoled', 'false');
      } else {
        root.setAttribute('data-theme', 'dark');
        root.setAttribute('data-amoled', 'true');
        safeSetStorage('daylog-theme', 'dark');
        safeSetStorage('daylog-amoled', 'true');
      }
      syncStudioControls();
    });
  });

  document.querySelectorAll('[data-set-corners]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const corners = btn.dataset.setCorners || 'balanced';
      root.setAttribute('data-corners', corners);
      safeSetStorage('daylog-corners', corners);
      syncStudioControls();
    });
  });

  syncStudioControls();

  // Header scroll shadow
  const header = document.querySelector('.site-header');
  if (header) {
    const updateScroll = () => {
      header.classList.toggle('is-scrolled', window.scrollY > 12);
    };
    updateScroll();
    window.addEventListener('scroll', updateScroll, { passive: true });
  }

  // Smooth scroll-triggered reveals
  const revealEls = document.querySelectorAll('.reveal');
  if (revealEls.length > 0 && 'IntersectionObserver' in window) {
    const revealObserver = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible');
            revealObserver.unobserve(entry.target);
          }
        });
      },
      { rootMargin: '0px 0px -8% 0px', threshold: 0.05 }
    );
    revealEls.forEach((el) => revealObserver.observe(el));
  } else {
    revealEls.forEach((el) => el.classList.add('is-visible'));
  }

  // Interactive Concentric Daily Target Rings Studio (Home page)
  const ringsDemo = document.getElementById('rings-demo');
  if (ringsDemo) {
    const state = { water: 1500, sleep: 450, activity: 20 };
    const targets = { water: 2000, sleep: 480, activity: 30 };

    const waterArc = document.getElementById('ring-arc-water');
    const sleepArc = document.getElementById('ring-arc-sleep');
    const actArc = document.getElementById('ring-arc-activity');
    const closedCountEl = document.getElementById('rings-closed-count');
    const waterValEl = document.getElementById('ring-val-water');
    const sleepValEl = document.getElementById('ring-val-sleep');
    const actValEl = document.getElementById('ring-val-activity');
    const waterPctEl = document.getElementById('ring-pct-water');
    const sleepPctEl = document.getElementById('ring-pct-sleep');
    const actPctEl = document.getElementById('ring-pct-activity');

    function setArc(el, ratio) {
      if (!el) return;
      const r = Number(el.getAttribute('r')) || 60;
      const circ = 2 * Math.PI * r;
      el.style.strokeDasharray = `${circ}`;
      const clamped = Math.max(0, Math.min(1, ratio));
      el.style.strokeDashoffset = `${circ * (1 - clamped)}`;
    }

    function fmtSleep(mins) {
      const h = Math.floor(mins / 60);
      const m = mins % 60;
      return m === 0 ? `${h}h` : `${h}h ${m}m`;
    }

    function fmtWater(ml) {
      return ml >= 1000 ? `${(ml / 1000).toFixed(2).replace(/\.?0+$/, '')} L` : `${ml} ml`;
    }

    function renderRings() {
      const wr = state.water / targets.water;
      const sr = state.sleep / targets.sleep;
      const ar = state.activity / targets.activity;

      setArc(waterArc, wr);
      setArc(sleepArc, sr);
      setArc(actArc, ar);

      const closed = (wr >= 1 ? 1 : 0) + (sr >= 1 ? 1 : 0) + (ar >= 1 ? 1 : 0);
      if (closedCountEl) closedCountEl.textContent = `${closed}/3`;

      if (waterValEl) waterValEl.textContent = `${fmtWater(state.water)} / 2 L`;
      if (sleepValEl) sleepValEl.textContent = `${fmtSleep(state.sleep)} / 8h`;
      if (actValEl) actValEl.textContent = `${state.activity}m / 30m`;

      const wp = Math.round(wr * 100);
      const sp = Math.round(sr * 100);
      const ap = Math.round(ar * 100);

      if (waterPctEl) {
        waterPctEl.textContent = wr >= 1 ? `✓ ${wp}%` : `${wp}%`;
        waterPctEl.classList.toggle('is-done', wr >= 1);
      }
      if (sleepPctEl) {
        sleepPctEl.textContent = sr >= 1 ? `✓ ${sp}%` : `${sp}%`;
        sleepPctEl.classList.toggle('is-done', sr >= 1);
      }
      if (actPctEl) {
        actPctEl.textContent = ar >= 1 ? `✓ ${ap}%` : `${ap}%`;
        actPctEl.classList.toggle('is-done', ar >= 1);
      }
    }

    ringsDemo.querySelectorAll('[data-ring-action]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const action = btn.dataset.ringAction;
        if (action === 'water') state.water = Math.min(3500, state.water + 250);
        if (action === 'sleep') state.sleep = Math.min(600, state.sleep + 30);
        if (action === 'activity') state.activity = Math.min(120, state.activity + 10);
        if (action === 'reset') {
          state.water = 750;
          state.sleep = 390;
          state.activity = 10;
        }
        renderRings();
      });
    });

    renderRings();
  }

  // Mobile Menu
  const menuToggle = document.getElementById('menu-toggle');
  const mobileNav = document.getElementById('mobile-nav');

  if (menuToggle && mobileNav) {
    menuToggle.addEventListener('click', () => {
      const open = mobileNav.hidden;
      mobileNav.hidden = !open;
      menuToggle.setAttribute('aria-expanded', String(open));
    });

    mobileNav.querySelectorAll('a').forEach((link) => {
      link.addEventListener('click', () => {
        mobileNav.hidden = true;
        menuToggle.setAttribute('aria-expanded', 'false');
      });
    });
  }

  // Hero Interactive Preview Switcher (Home page)
  const heroImg = document.getElementById('hero-screen-img');
  const heroBadge = document.getElementById('hero-screen-badge');
  const heroDesc = document.getElementById('hero-screen-desc');
  const heroZoomBtn = document.getElementById('hero-zoom-btn');
  const dockButtons = document.querySelectorAll('.dock-btn[data-preview]');
  let activeHeroIndex = 0;

  function setHeroPreview(key) {
    const idx = SHOTS.findIndex((s) => s.key === key);
    if (idx === -1 || !heroImg) return;
    activeHeroIndex = idx;
    const shot = SHOTS[idx];

    heroImg.classList.add('is-swapping');
    window.setTimeout(() => {
      heroImg.src = shot.src;
      heroImg.alt = shot.alt;
      if (heroBadge) heroBadge.textContent = shot.badge;
      if (heroDesc) heroDesc.textContent = shot.caption;
      heroImg.classList.remove('is-swapping');
    }, 90);

    dockButtons.forEach((btn) => {
      const selected = btn.dataset.preview === key;
      btn.classList.toggle('is-active', selected);
      btn.setAttribute('aria-selected', String(selected));
    });
  }

  dockButtons.forEach((btn) => {
    btn.addEventListener('click', () => setHeroPreview(btn.dataset.preview));
  });

  // Gallery Category Filter (Gallery page)
  const filterChips = document.querySelectorAll('.filter-chip[data-filter]');
  const shotCards = document.querySelectorAll('.shot-card[data-groups]');
  const galleryCount = document.getElementById('gallery-count');

  filterChips.forEach((chip) => {
    chip.addEventListener('click', () => {
      const filter = chip.dataset.filter;
      filterChips.forEach((c) => {
        const active = c === chip;
        c.classList.toggle('is-active', active);
        c.setAttribute('aria-selected', String(active));
      });
      let visible = 0;
      shotCards.forEach((card) => {
        const groups = (card.dataset.groups || '').split(' ');
        const show = groups.includes(filter);
        card.hidden = !show;
        if (show) visible += 1;
      });
      if (galleryCount) {
        galleryCount.textContent = `Showing ${visible} of ${SHOTS.length} screenshots`;
      }
    });
  });

  // Accessible Lightbox (Home & Gallery pages)
  const lightbox = document.getElementById('lightbox');
  const lbImg = document.getElementById('lightbox-img');
  const lbTitle = document.getElementById('lightbox-title');
  const lbCaption = document.getElementById('lightbox-caption');
  const lbCounter = document.getElementById('lightbox-counter');
  const lbPrev = document.getElementById('lightbox-prev');
  const lbNext = document.getElementById('lightbox-next');
  const lbClose = document.getElementById('lightbox-close');
  let currentShot = 0;
  let lastFocusedElement = null;

  function renderLightbox(index) {
    currentShot = (index + SHOTS.length) % SHOTS.length;
    const shot = SHOTS[currentShot];
    if (!lbImg) return;
    lbImg.src = shot.src;
    lbImg.alt = shot.alt;
    if (lbTitle) lbTitle.textContent = shot.title;
    if (lbCaption) lbCaption.textContent = shot.caption;
    if (lbCounter) lbCounter.textContent = `${currentShot + 1} / ${SHOTS.length}`;
  }

  function openLightbox(index) {
    if (!lightbox) return;
    lastFocusedElement = document.activeElement;
    renderLightbox(index);
    lightbox.hidden = false;
    document.body.style.overflow = 'hidden';
    if (lbClose) lbClose.focus();
  }

  function closeLightbox() {
    if (!lightbox || lightbox.hidden) return;
    lightbox.hidden = true;
    document.body.style.overflow = '';
    if (lastFocusedElement && typeof lastFocusedElement.focus === 'function') {
      lastFocusedElement.focus();
    }
  }

  document.querySelectorAll('.shot-trigger[data-shot-index]').forEach((btn) => {
    btn.addEventListener('click', () => {
      openLightbox(Number(btn.dataset.shotIndex) || 0);
    });
  });

  if (heroZoomBtn) {
    heroZoomBtn.addEventListener('click', () => openLightbox(activeHeroIndex));
  }

  if (heroImg) {
    heroImg.style.cursor = 'zoom-in';
    heroImg.addEventListener('click', () => openLightbox(activeHeroIndex));
  }

  if (lbPrev) lbPrev.addEventListener('click', () => renderLightbox(currentShot - 1));
  if (lbNext) lbNext.addEventListener('click', () => renderLightbox(currentShot + 1));

  document.querySelectorAll('[data-close-lightbox]').forEach((el) => {
    el.addEventListener('click', closeLightbox);
  });

  document.addEventListener('keydown', (e) => {
    if (!lightbox || lightbox.hidden) return;
    if (e.key === 'Escape') closeLightbox();
    if (e.key === 'ArrowLeft') renderLightbox(currentShot - 1);
    if (e.key === 'ArrowRight') renderLightbox(currentShot + 1);
  });

  // Interactive Verify Checksum ABI Switcher (Releases page)
  const verifyTabs = document.querySelectorAll('.verify-tab[data-abi]');
  if (verifyTabs.length > 0) {
    const ABI_DATA = {
      arm64: {
        pill: 'v3.6.0 · versionCode 2048',
        file: 'daylog-v3.6.0-arm64-v8a.apk',
        sha256: '2795338ddda3e29f06a4648661312fe06646400c86b9b613b481a7fe0c00a609'
      },
      armv7: {
        pill: 'v3.6.0 · versionCode 1048',
        file: 'daylog-v3.6.0-armeabi-v7a.apk',
        sha256: '4826e09bcfe7e16640aae536efa1781b37a32aa374b255f1a8df5f4b8c323a56'
      },
      x86_64: {
        pill: 'v3.6.0 · versionCode 4048',
        file: 'daylog-v3.6.0-x86_64.apk',
        sha256: 'c4ca31144b3ad10d3c5b6edc082ec494a7ea05a49b9661494c33edb0ee3b9bab'
      },
      universal: {
        pill: 'v3.6.0 · versionCode 48',
        file: 'daylog-v3.6.0-universal.apk',
        sha256: 'aada44854168ef70b999c4e56151a2916f59ff926eb99ea726fba013f328d73f'
      }
    };

    const pillEl = document.getElementById('verify-version-pill');
    const fileLabelEl = document.getElementById('verify-file-label');
    const shaValEl = document.getElementById('verify-sha-value');
    const shaCopyEl = document.getElementById('verify-sha-copy');
    const cmdValEl = document.getElementById('verify-cmd-value');
    const cmdCopyEl = document.getElementById('verify-cmd-copy');
    const stepFileEl = document.getElementById('verify-step-cmd');

    verifyTabs.forEach((tab) => {
      tab.addEventListener('click', () => {
        const info = ABI_DATA[tab.dataset.abi];
        if (!info) return;
        verifyTabs.forEach((t) => {
          const active = t === tab;
          t.classList.toggle('is-active', active);
          t.setAttribute('aria-selected', String(active));
        });
        if (pillEl) pillEl.textContent = info.pill;
        if (fileLabelEl) fileLabelEl.textContent = info.file;
        if (shaValEl) shaValEl.textContent = info.sha256;
        if (shaCopyEl) shaCopyEl.dataset.copy = info.sha256;
        const cmd = `apksigner verify --print-certs ${info.file}`;
        if (cmdValEl) cmdValEl.textContent = cmd;
        if (cmdCopyEl) cmdCopyEl.dataset.copy = cmd;
        if (stepFileEl) stepFileEl.textContent = `sha256sum ${info.file}`;
      });
    });
  }

  // Interactive Changelog Search & Category Filters (Releases page)
  const changelogSearch = document.getElementById('changelog-search');
  const changelogFilterBtns = document.querySelectorAll('.cl-filter-btn[data-cl-filter]');
  const timelineItems = document.querySelectorAll('.tl-item[data-tags]');
  const changelogCount = document.getElementById('changelog-count');
  const changelogEmpty = document.getElementById('changelog-empty');

  if (timelineItems.length > 0) {
    let activeFilter = 'all';

    function applyChangelogFilter() {
      const q = (changelogSearch ? changelogSearch.value : '').trim().toLowerCase();
      let shown = 0;

      timelineItems.forEach((item) => {
        const tags = (item.dataset.tags || '').split(' ');
        const matchesTag = activeFilter === 'all' || tags.includes(activeFilter);
        const matchesQuery = !q || item.textContent.toLowerCase().includes(q);
        const visible = matchesTag && matchesQuery;
        item.hidden = !visible;
        if (visible) shown += 1;
      });

      if (changelogCount) {
        changelogCount.textContent = `Showing ${shown} of ${timelineItems.length} releases`;
      }
      if (changelogEmpty) {
        changelogEmpty.hidden = shown > 0;
      }
    }

    changelogFilterBtns.forEach((btn) => {
      btn.addEventListener('click', () => {
        activeFilter = btn.dataset.clFilter || 'all';
        changelogFilterBtns.forEach((b) => {
          const active = b === btn;
          b.classList.toggle('is-active', active);
          b.setAttribute('aria-pressed', String(active));
        });
        applyChangelogFilter();
      });
    });

    if (changelogSearch) {
      changelogSearch.addEventListener('input', applyChangelogFilter);
    }

    applyChangelogFilter();
  }

  // Docs Sidebar TOC Scroll-Spy (Docs page)
  const tocLinks = document.querySelectorAll('.docs-toc a[href^="#"]');
  if (tocLinks.length > 0 && 'IntersectionObserver' in window) {
    const sections = Array.from(tocLinks)
      .map((a) => document.querySelector(a.getAttribute('href')))
      .filter(Boolean);

    const setActiveToc = (id) => {
      tocLinks.forEach((a) => {
        a.classList.toggle('is-active', a.getAttribute('href') === `#${id}`);
      });
    };

    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            setActiveToc(entry.target.id);
          }
        });
      },
      { rootMargin: '-18% 0px -68% 0px', threshold: 0 }
    );

    sections.forEach((sec) => observer.observe(sec));
  }

  // Copy Buttons (Hashes & Code Blocks across Docs & Releases)
  document.querySelectorAll('.copy-btn[data-copy]').forEach((btn) => {
    btn.addEventListener('click', async () => {
      const text = btn.dataset.copy || '';
      const original = btn.textContent;
      try {
        if (navigator.clipboard && navigator.clipboard.writeText) {
          await navigator.clipboard.writeText(text);
        } else {
          const area = document.createElement('textarea');
          area.value = text;
          area.style.position = 'fixed';
          area.style.opacity = '0';
          document.body.appendChild(area);
          area.select();
          document.execCommand('copy');
          document.body.removeChild(area);
        }
        btn.textContent = 'Copied';
        btn.classList.add('is-copied');
        window.setTimeout(() => {
          btn.textContent = original;
          btn.classList.remove('is-copied');
        }, 1600);
      } catch (_) {
        btn.textContent = 'Failed';
        window.setTimeout(() => {
          btn.textContent = original;
        }, 1600);
      }
    });
  });

  // =========================================================================
  // Cozy Christmas / Winter Spirit (Garland + Gentle Snowfall + Toggle)
  // =========================================================================
  (function initChristmasSpirit() {
    const STORAGE_KEY = 'daylog-festive';
    const root = document.documentElement;
    const reducedMotion =
      window.matchMedia &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    let festiveEnabled = false;
    try {
      festiveEnabled = localStorage.getItem(STORAGE_KEY) === 'on';
    } catch (_) {
      festiveEnabled = false;
    }

    const applyFestiveState = (enabled) => {
      festiveEnabled = enabled;
      root.setAttribute('data-festive', enabled ? 'on' : 'off');
      try {
        localStorage.setItem(STORAGE_KEY, enabled ? 'on' : 'off');
      } catch (_) {}
      if (toggleBtn) {
        toggleBtn.classList.toggle('is-active', enabled);
        toggleBtn.setAttribute('aria-pressed', String(enabled));
        toggleBtn.title = enabled
          ? 'Turn off winter snow & holiday lights'
          : 'Turn on winter snow & holiday lights';
      }
    };

    // 1. Inject Fairy-Light Garland cleanly under the sticky header
    const header = document.querySelector('.site-header');
    if (header && !header.querySelector('.festive-lights')) {
      const garland = document.createElement('div');
      garland.className = 'festive-lights';
      garland.setAttribute('aria-hidden', 'true');
      const wire = document.createElement('div');
      wire.className = 'festive-lights-wire';
      const bulbCount = window.innerWidth < 640 ? 14 : 28;
      for (let i = 0; i < bulbCount; i++) {
        const bulb = document.createElement('span');
        bulb.className = 'festive-bulb';
        wire.appendChild(bulb);
      }
      garland.appendChild(wire);
      const mobileNav = header.querySelector('.mobile-nav');
      if (mobileNav) {
        header.insertBefore(garland, mobileNav);
      } else {
        header.appendChild(garland);
      }
    }

    // 2. Inject 1-Click Snowflake Toggle Button in Header Actions
    let toggleBtn = null;
    const headerActions = document.querySelector('.header-actions');
    if (headerActions && !document.getElementById('festive-toggle')) {
      toggleBtn = document.createElement('button');
      toggleBtn.type = 'button';
      toggleBtn.id = 'festive-toggle';
      toggleBtn.className = 'icon-btn festive-toggle-btn';
      toggleBtn.setAttribute('aria-label', 'Toggle holiday snow and lights');
      toggleBtn.innerHTML =
        '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
        '<path d="M12 2v20M2 12h20M4.93 4.93l14.14 14.14M19.07 4.93 4.93 19.07"></path>' +
        '<path d="m10 4 2 2 2-2M10 20l2-2 2 2M4 10l2 2-2 2M20 10l-2 2 2 2"></path>' +
        '</svg>';
      const themeToggleBtn = document.getElementById('theme-toggle');
      if (themeToggleBtn) {
        headerActions.insertBefore(toggleBtn, themeToggleBtn);
      } else {
        headerActions.prepend(toggleBtn);
      }
      toggleBtn.addEventListener('click', () => {
        applyFestiveState(!festiveEnabled);
      });
    }

    applyFestiveState(festiveEnabled);

    // 3. Gentle Falling Snowflakes Canvas (respects reduced motion & tab visibility)
    if (reducedMotion) return;

    const canvas = document.createElement('canvas');
    canvas.className = 'festive-snow-canvas';
    canvas.setAttribute('aria-hidden', 'true');
    document.body.appendChild(canvas);
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let width = 0;
    let height = 0;
    let dpr = Math.min(window.devicePixelRatio || 1, 2);

    const resize = () => {
      width = window.innerWidth;
      height = window.innerHeight;
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      canvas.width = Math.floor(width * dpr);
      canvas.height = Math.floor(height * dpr);
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };
    resize();
    window.addEventListener('resize', resize, { passive: true });

    const flakeCount = width < 640 ? 28 : 48;
    const flakes = Array.from({ length: flakeCount }, () => ({
      x: Math.random() * width,
      y: Math.random() * height,
      r: 1.4 + Math.random() * 2.6,
      speedY: 0.35 + Math.random() * 0.75,
      swayAmp: 0.25 + Math.random() * 0.55,
      swayFreq: 0.008 + Math.random() * 0.014,
      phase: Math.random() * Math.PI * 2,
      alpha: 0.32 + Math.random() * 0.48
    }));

    let tick = 0;
    const render = () => {
      if (!document.hidden && festiveEnabled) {
        ctx.clearRect(0, 0, width, height);
        const isDark = root.getAttribute('data-theme') === 'dark';
        tick += 1;

        for (let i = 0; i < flakes.length; i++) {
          const f = flakes[i];
          f.y += f.speedY;
          f.x += Math.sin(tick * f.swayFreq + f.phase) * f.swayAmp;

          if (f.y > height + 8) {
            f.y = -8;
            f.x = Math.random() * width;
          }
          if (f.x > width + 8) f.x = -8;
          if (f.x < -8) f.x = width + 8;

          ctx.beginPath();
          ctx.arc(f.x, f.y, f.r, 0, Math.PI * 2);
          ctx.fillStyle = isDark
            ? `rgba(235, 246, 255, ${f.alpha})`
            : `rgba(126, 168, 194, ${f.alpha * 0.72})`;
          ctx.fill();
        }
      } else if (!festiveEnabled) {
        ctx.clearRect(0, 0, width, height);
      }
      window.requestAnimationFrame(render);
    };

    window.requestAnimationFrame(render);
  })();

  // Multi-Page Docs Hub Instant Search + Global Ctrl+K / Slash Command Palette
  const DOCS_INDEX = [
      {
        guide: '01 · Getting Started',
        title: 'Installation & Per-ABI APK Variants',
        href: 'docs-getting-started.html#installation',
        desc: 'Choose arm64-v8a (25.1 MB), armeabi-v7a, x86_64, or universal APK and upgrade seamlessly without data loss.',
        keywords: 'install apk arm64 armeabi x86_64 universal upgrade android versioncode'
      },
      {
        guide: '01 · Getting Started',
        title: 'GitHub Releases, Obtainium & Google Play Roadmap (2027)',
        href: 'docs-getting-started.html#obtainium',
        desc: 'Download signed GitHub APKs, enable Obtainium auto-updates, and follow progress toward Google Play release planned by the end of 2027.',
        keywords: 'obtainium updates github releases fdroid google play store 2027 roadmap distribution'
      },
      {
        guide: '01 · Getting Started',
        title: '7-Step First-Time Setup Guide & Permissions Hub',
        href: 'docs-getting-started.html#setup-guide',
        desc: 'Configure language (EN/SK/DE), name, appearance, units, daily goals, starter habits, and Step 7 optional permissions.',
        keywords: 'setup onboarding first launch permissions notifications activity usage access language'
      },
      {
        guide: '01 · Getting Started',
        title: '5-Slot Center-Plus Navbar & More Hub',
        href: 'docs-getting-started.html#navigation',
        desc: 'Home, History, center + Journal button, Analytics, and More hub (Ideas, Medications, Steps, Screen Time, Books, Settings).',
        keywords: 'navbar navigation bottom bar more hub center plus rail tablet'
      },
      {
        guide: '01 · Getting Started',
        title: 'Customizable Dashboard (10 Stats, 12 Sections, 4 Presets)',
        href: 'docs-getting-started.html#customizable-dashboard',
        desc: 'Pick today stats, toggle and drag-reorder 12 Home sections, or apply All, Minimal, Active, and Wellness presets.',
        keywords: 'customizable dashboard home stats reorder presets minimal active wellness'
      },
      {
        guide: '02 · Smart Log & Features',
        title: 'Offline Smart Log — 15/15 Natural-Language Quick Entry',
        href: 'docs-features.html#smart-log',
        desc: 'Type or dictate SK/EN/DE sentences to parse water, sleep, mood, caffeine + times, workouts, food, tags, weight, height, steps, pulse BPM, screen time, habits, medications, and books in < 2 ms.',
        keywords: 'smart log nlp ai local offline parser slovak english german sentence dictate chips optional pulse bpm heart rate screen time habits medications'
      },
      {
        guide: '02 · Smart Log & Features',
        title: 'Daily Journal, Expressive Wavy Sliders & Validation Rules',
        href: 'docs-features.html#daily-journal',
        desc: 'All optional journal fields, canonical metric storage, previous-day weight/height slider defaults, and input bounds.',
        keywords: 'daily journal sliders wavy hydration sleep weight height validation canonical ranges'
      },
      {
        guide: '02 · Smart Log & Features',
        title: 'Caffeine Tracker & 12 Neutral Feelings / Day Tags',
        href: 'docs-features.html#caffeine-tags',
        desc: 'Log 7 built-in or custom caffeinated drinks with timestamps, compare late caffeine >= 14:00 vs sleep, and tag days.',
        keywords: 'caffeine espresso coffee latte tea matcha energy cola tags feelings headache fatigue stressed'
      },
      {
        guide: '02 · Smart Log & Features',
        title: 'Offline Food Catalog & Activity Ideas (MET Scaling)',
        href: 'docs-features.html#food-ideas',
        desc: '24 seeded + custom foods, 10 sports, weight-adjusted rough MET burn estimates, Balance / Extra Active / Off modes.',
        keywords: 'food catalog calories snacks activity ideas met workouts balance extra active'
      },
      {
        guide: '02 · Smart Log & Features',
        title: 'Medications, Temporary Courses & Book Reading Tracker',
        href: 'docs-features.html#medications-books',
        desc: 'Regular supplements, short-term illness/antibiotic courses (3–14d), offline AlarmManager pre-dose reminders, and reading page tracker.',
        keywords: 'medications pills supplements antibiotics temporary course alarmmanager reminders books reading pages'
      },
      {
        guide: '02 · Smart Log & Features',
        title: 'Daily Target Rings & Informational Adult BMI',
        href: 'docs-features.html#rings-bmi',
        desc: '4 concentric target rings (Water, Sleep, Steps, Habits) and optional adult-only 6-tier BMI reference with non-medical warning.',
        keywords: 'rings goals targets apple health google fit bmi weight height adult non-medical'
      },
      {
        guide: '02 · Smart Log & Features',
        title: 'History Tag Filters, Full-Text Search & Honest Analytics',
        href: 'docs-features.html#history-analytics',
        desc: 'Calendar, local search, 1-tap tag filtering, and 7D/30D/90D/Year fl_chart graphs with real missing-day gaps.',
        keywords: 'history calendar search analytics charts fl_chart gaps missing data nullspot'
      },
      {
        guide: '03 · Widgets, Tiles & UI',
        title: '4 Native Material 3 Home Screen Widgets',
        href: 'docs-android.html#widgets',
        desc: 'Today Overview (4x2), Quick Hydration (2x2), Quick Mood (4x1), and Energy & Habits (4x2) with Monet colors & offline tap queues.',
        keywords: 'widgets home screen launcher remoteviews monet hydration mood energy overview'
      },
      {
        guide: '03 · Widgets, Tiles & UI',
        title: '5 Android Control Center Quick Settings Tiles',
        href: 'docs-android.html#quick-tiles',
        desc: '+ Water, - Water, Add Sleep, Daylog Entry, and Daylog Steps right next to Wi-Fi and Bluetooth.',
        keywords: 'quick settings tiles control center notification shade tileservice water sleep steps'
      },
      {
        guide: '03 · Widgets, Tiles & UI',
        title: 'Optical Camera PPG & Bluetooth LE Heart Rate (Pulse Check)',
        href: 'docs-android.html#steps-screentime',
        desc: 'Measure resting pulse via rear camera + LED flash (15s on-device DSP) or stream live BPM offline from Huawei Watch, Garmin, Polar & Wahoo over BLE 0x180D.',
        keywords: 'pulse heart rate bpm ppg camera flash bluetooth ble 0x180d 0x2a37 huawei watch garmin polar strap'
      },
      {
        guide: '03 · Widgets, Tiles & UI',
        title: 'Hardware Step Counter & Offline Screen Time',
        href: 'docs-android.html#steps-screentime',
        desc: 'Low-power TYPE_STEP_COUNTER sensor sync (zero GPS) and local UsageStatsManager screen time + top apps.',
        keywords: 'steps pedometer sensor screen time digital wellbeing usagestatsmanager'
      },
      {
        guide: '03 · Widgets, Tiles & UI',
        title: 'Theme Studio (6 Palettes, AMOLED) & DaylogMotion',
        href: 'docs-android.html#themes-motion',
        desc: 'Forest, Ocean, Clay, Indigo, Sage, Amber palettes, Monet Dynamic Color, AMOLED #000000, and HyperOS/M3 Expressive animations.',
        keywords: 'themes palette amoled dark mode monet dynamic color daylogmotion animations hyperos reduced motion'
      },
      {
        guide: '04 · Privacy & Backups',
        title: 'Zero-Network Proof & Local APK Audit Commands',
        href: 'docs-privacy-backup.html#privacy-audit',
        desc: 'Verify zero INTERNET permission, allowBackup=false, SHA-256 digest, and signing certificate with aapt2 & apksigner.',
        keywords: 'privacy zero internet permission allowbackup audit apksigner aapt2 sha256 security'
      },
      {
        guide: '04 · Privacy & Backups',
        title: 'Local PIN & Biometric App Lock (PBKDF2-HMAC-SHA256)',
        href: 'docs-privacy-backup.html#app-lock',
        desc: 'PBKDF2-HMAC-SHA256 (100k iterations, bounded 1k–1M) 4- or 6-digit PIN, restart-persistent cooldown, BiometricPrompt, widget masking, and App Lock vs. SQLite storage scope.',
        keywords: 'app lock pin 4 digit 6 digit biometric fingerprint face pbkdf2 sha256 salt masking security encryption sqlite fbe'
      },
      {
        guide: '04 · Privacy & Backups',
        title: 'JSON Backup v9 (Merge / Replace, v1–v9 Compatible)',
        href: 'docs-privacy-backup.html#json-backup',
        desc: 'Export/import all 12 tables (including pulse BPM & installed .dlmod modules) in portable JSON v9 with full backward compatibility back to v1.0.0.',
        keywords: 'json backup export import merge replace portability migration v9 dlmod modules'
      },
      {
        guide: '04 · Privacy & Backups',
        title: 'Raw SQLite Backup (VACUUM INTO) & Atomic Restore',
        href: 'docs-privacy-backup.html#sqlite-backup',
        desc: 'Export daylog.sqlite cleanly via VACUUM INTO and restore atomically with integrity checks and live reload.',
        keywords: 'sqlite backup vacuum restore database file daylog.sqlite'
      },
      {
        guide: '04 · Privacy & Backups',
        title: 'Independent Metric/Imperial Units & EN/SK/DE Languages',
        href: 'docs-privacy-backup.html#units-languages',
        desc: 'Switch kg/lb, cm/ft-in, ml/fl oz and live English, Slovak, and German translations anytime.',
        keywords: 'units metric imperial kg lb cm ft ml fl oz languages slovak german english localization'
      },
      {
        guide: '05 · Architecture & Build',
        title: 'Feature-First Architecture & 14 Kotlin Bridges',
        href: 'docs-developer.html#architecture',
        desc: 'Complete lib/ (17 features incl. Breathing Studio & .dlmod modules) and Android Kotlin directory tree (incl. DaylogChannelBridge, PulseCameraManager, BleHeartRateManager & WeightGoalReminderScheduler).',
        keywords: 'architecture riverpod gorouter kotlin methodchannel bridge repository structure pulse ble camera dlmod modules'
      },
      {
        guide: '05 · Architecture & Build',
        title: 'Drift SQLite Schema v9 (All 12 Tables + 9 FK Indexes)',
        href: 'docs-developer.html#sqlite-schema',
        desc: 'Full table reference for daily_entries (incl. pulse_bpm), activity_logs, food_items/logs, habits/logs, books/logs, medications/logs, caffeine_logs, and installed_modules + PRAGMA quick_check.',
        keywords: 'sqlite schema v9 drift tables indexes quick_check daily_entries pulse_bpm caffeine_logs medication_items books installed_modules migrations'
      },
      {
        guide: '05 · Architecture & Build',
        title: '100% From-Source SQLite 3.52.0 via Android NDK',
        href: 'docs-developer.html#from-source-sqlite',
        desc: 'Compiling unmodified Public Domain sqlite3.c from third_party/sqlite3/ with zero prebuilt binary blobs.',
        keywords: 'sqlite3 from source ndk c amalgamation third_party hooks user_defines'
      },
      {
        guide: '04 · Privacy & Backups',
        title: 'Encrypted .dlbak Backups (AES-256-CTR + PBKDF2 200k + HMAC)',
        href: 'docs-privacy-backup.html#json-backup',
        desc: 'Password-protected encrypted .dlbak export and Merge/Replace restore using gzipped JSON v9, FIPS-197 AES-256-CTR, PBKDF2-HMAC-SHA256 (200k iterations), and Encrypt-then-MAC HMAC-SHA256.',
        keywords: 'dlbak encrypted backup password aes 256 ctr pbkdf2 hmac sha256 export restore security'
      },
      {
        guide: '02 · Smart Log & Modules',
        title: 'Offline Patterns & Correlations (Analytics)',
        href: 'docs-features.html#history-analytics',
        desc: 'Missing-data-safe statistical pattern detector across recorded days: Steps, Sleep, Late Caffeine, Screen Time, Hydration, Activity, Breathing vs. Pulse BPM, and Day Tags.',
        keywords: 'patterns correlations insights analytics offline statistics steps mood caffeine sleep breathing pulse tags'
      },
      {
        guide: '05 · Architecture & Build',
        title: 'Pinned Toolchain (Flutter 3.47.7), Build Commands & 31 Test Suites',
        href: 'docs-developer.html#build-from-source',
        desc: 'Gradle 9.1.0, Java 21, build_runner, per-ABI & universal APK builds, 31 automated test suites, strict verify_release_apks.sh, and real-device matrix (CMF Phone 2 Pro & Samsung Galaxy A56, Android 16).',
        keywords: 'build from source flutter 3.47.7 gradle java 21 build_runner tests ci contribute verify_release_apks cmf phone 2 pro samsung galaxy a56 android 16 hardware'
      }
  ];

  const filterDocsIndex = (rawQuery) => {
    const q = rawQuery.trim().toLowerCase();
    if (!q) return DOCS_INDEX.slice(0, 8);
    const terms = q.split(/\s+/).filter(Boolean);
    return DOCS_INDEX.filter((item) => {
      const hay = `${item.guide} ${item.title} ${item.desc} ${item.keywords}`.toLowerCase();
      return terms.every((t) => hay.includes(t));
    });
  };

  const renderDocsCardsHtml = (matches) => {
    if (matches.length === 0) {
      return '<div class="docs-search-empty">No matching documentation sections found. Try <strong>Smart Log</strong>, <strong>Quick Tiles</strong>, <strong>Caffeine</strong>, <strong>SQLite</strong>, or <strong>Obtainium</strong>.</div>';
    }
    return matches
      .slice(0, 10)
      .map(
        (item) => `
          <a class="docs-search-result-item" href="${item.href}">
            <span class="docs-search-result-meta">${item.guide}</span>
            <span class="docs-search-result-title">${item.title}</span>
            <span class="docs-search-result-desc">${item.desc}</span>
          </a>
        `
      )
      .join('');
  };

  const docsSearchInput = document.getElementById('docs-hub-search');
  const docsSearchResults = document.getElementById('docs-hub-results');
  const docsSearchClear = document.getElementById('docs-hub-clear');
  if (docsSearchInput && docsSearchResults) {
    const renderHubResults = (rawQuery) => {
      const q = rawQuery.trim();
      if (docsSearchClear) docsSearchClear.hidden = q.length === 0;
      if (!q) {
        docsSearchResults.hidden = true;
        docsSearchResults.innerHTML = '';
        return;
      }
      docsSearchResults.hidden = false;
      docsSearchResults.innerHTML = renderDocsCardsHtml(filterDocsIndex(q));
    };

    docsSearchInput.addEventListener('input', () => renderHubResults(docsSearchInput.value));
    if (docsSearchClear) {
      docsSearchClear.addEventListener('click', () => {
        docsSearchInput.value = '';
        renderHubResults('');
        docsSearchInput.focus();
      });
    }
    document.querySelectorAll('.docs-quick-chip[data-docs-query]').forEach((chip) => {
      chip.addEventListener('click', () => {
        docsSearchInput.value = chip.dataset.docsQuery || '';
        renderHubResults(docsSearchInput.value);
        docsSearchInput.focus();
      });
    });
  }

  // Wikipedia × Notion Wiki Enhancements (active on body.docs-wiki)
  if (document.body.classList.contains('docs-wiki')) {
    // 1. Subtle M3 Expressive top reading progress bar
    const progressBar = document.createElement('div');
    progressBar.className = 'wiki-progress-bar';
    progressBar.setAttribute('aria-hidden', 'true');
    document.body.appendChild(progressBar);

    const updateReadingProgress = () => {
      const scrollable = document.documentElement.scrollHeight - window.innerHeight;
      const pct = scrollable > 0 ? Math.min(100, Math.max(0, (window.scrollY / scrollable) * 100)) : 0;
      progressBar.style.width = `${pct.toFixed(1)}%`;
    };
    window.addEventListener('scroll', updateReadingProgress, { passive: true });
    updateReadingProgress();

    // 2. Wikipedia/Notion hover '#' anchor links on section headings
    document.querySelectorAll('.wiki-section[id] > h2').forEach((heading) => {
      const section = heading.closest('.wiki-section[id]');
      if (!section || heading.querySelector('.wiki-anchor-link')) return;
      const a = document.createElement('a');
      a.className = 'wiki-anchor-link';
      a.href = `#${section.id}`;
      a.textContent = '#';
      a.setAttribute('aria-label', `Link to section ${heading.textContent.trim()}`);
      heading.appendChild(a);
    });

    // 3. Global Notion-style Command Palette (Ctrl+K / Cmd+K / '/' or sidebar button)
    const backdrop = document.createElement('div');
    backdrop.className = 'wiki-cmd-backdrop';
    backdrop.hidden = true;
    backdrop.setAttribute('role', 'dialog');
    backdrop.setAttribute('aria-modal', 'true');
    backdrop.setAttribute('aria-label', 'Quick search Daylog documentation');
    backdrop.innerHTML = `
      <div class="wiki-cmd-dialog">
        <div class="wiki-cmd-head">
          <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
            <circle cx="11" cy="11" r="7"></circle>
            <path d="m21 21-4.3-4.3"></path>
          </svg>
          <input type="search" id="wiki-cmd-input" placeholder="Jump to any Daylog Wiki topic (Pulse Check, Smart Log, SQLite v9, Quick Tiles)…" autocomplete="off" />
          <button type="button" class="wiki-cmd-esc" id="wiki-cmd-close">Esc</button>
        </div>
        <div class="wiki-cmd-body" id="wiki-cmd-results"></div>
      </div>
    `;
    document.body.appendChild(backdrop);

    const cmdInput = backdrop.querySelector('#wiki-cmd-input');
    const cmdResults = backdrop.querySelector('#wiki-cmd-results');
    const cmdClose = backdrop.querySelector('#wiki-cmd-close');

    const openCmd = () => {
      backdrop.hidden = false;
      cmdInput.value = '';
      cmdResults.innerHTML = renderDocsCardsHtml(filterDocsIndex(''));
      window.setTimeout(() => cmdInput.focus(), 10);
    };

    const closeCmd = () => {
      backdrop.hidden = true;
    };

    cmdInput.addEventListener('input', () => {
      cmdResults.innerHTML = renderDocsCardsHtml(filterDocsIndex(cmdInput.value));
    });
    cmdClose.addEventListener('click', closeCmd);
    backdrop.addEventListener('click', (e) => {
      if (e.target === backdrop) closeCmd();
    });
    cmdResults.addEventListener('click', (e) => {
      if (e.target.closest('a')) closeCmd();
    });

    document.querySelectorAll('[data-open-wiki-search]').forEach((btn) => {
      btn.addEventListener('click', openCmd);
    });

    document.addEventListener('keydown', (e) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        if (backdrop.hidden) openCmd();
        else closeCmd();
      } else if (
        e.key === '/' &&
        backdrop.hidden &&
        !['INPUT', 'TEXTAREA', 'SELECT'].includes(document.activeElement?.tagName || '')
      ) {
        e.preventDefault();
        openCmd();
      } else if (e.key === 'Escape' && !backdrop.hidden) {
        closeCmd();
      }
    });
  }

  // Official .dlmod Modules Library filter & search (modules.html)
  const modCards = Array.from(document.querySelectorAll('.mod-card[data-mod-cats]'));
  if (modCards.length > 0) {
    const modSearch = document.getElementById('module-search');
    const modFilters = Array.from(document.querySelectorAll('[data-mod-filter]'));
    const modEmpty = document.getElementById('module-empty');
    let activeModFilter = 'all';

    const applyModFilters = () => {
      const q = (modSearch?.value || '').trim().toLowerCase();
      let visibleCount = 0;
      modCards.forEach((card) => {
        const cats = (card.dataset.modCats || '').split(/\s+/);
        const matchesCat = activeModFilter === 'all' || cats.includes(activeModFilter);
        const matchesQuery = !q || card.textContent.toLowerCase().includes(q);
        const show = matchesCat && matchesQuery;
        card.hidden = !show;
        if (show) visibleCount++;
      });
      if (modEmpty) modEmpty.hidden = visibleCount > 0;
    };

    modFilters.forEach((btn) => {
      btn.addEventListener('click', () => {
        activeModFilter = btn.dataset.modFilter || 'all';
        modFilters.forEach((b) => {
          const isActive = b === btn;
          b.classList.toggle('is-active', isActive);
          b.setAttribute('aria-pressed', String(isActive));
        });
        applyModFilters();
      });
    });

    if (modSearch) {
      modSearch.addEventListener('input', applyModFilters);
    }
  }
})();
