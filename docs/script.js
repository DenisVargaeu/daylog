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
        pill: 'v2.18.0 · versionCode 2035',
        file: 'daylog-v2.18.0-arm64-v8a.apk',
        sha256: 'cc2dbdbb49d32e65cf6a5092a90db7e68cca194bc4ac840c9b9470acd8c54a88'
      },
      armv7: {
        pill: 'v2.18.0 · versionCode 1035',
        file: 'daylog-v2.18.0-armeabi-v7a.apk',
        sha256: 'd0dbb24e145ecc6f3d9269885021bf06a417769486ed186ab5e14a1f6ad46da7'
      },
      x86_64: {
        pill: 'v2.18.0 · versionCode 4035',
        file: 'daylog-v2.18.0-x86_64.apk',
        sha256: 'dcdbb7c28fc41127358bbd6feec72f4744b9f9c8e45cd4c2c7f7267e74017c73'
      },
      universal: {
        pill: 'v2.18.0 · versionCode 35',
        file: 'daylog-v2.18.0-universal.apk',
        sha256: '90346f4d22def71c869a1a0b63b29911df99f5b5b157cdbb59deb149e256ccf3'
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

    let festiveEnabled = true;
    try {
      festiveEnabled = localStorage.getItem(STORAGE_KEY) !== 'off';
    } catch (_) {
      festiveEnabled = true;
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
})();
