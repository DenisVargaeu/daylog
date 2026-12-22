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
        pill: 'v2.15.0 · versionCode 2032',
        file: 'daylog-v2.15.0-arm64-v8a.apk',
        sha256: 'cee84f3432bba7cc58ce752896355a28a9453e168300f1f6a7dfffda4131218f'
      },
      armv7: {
        pill: 'v2.15.0 · versionCode 1032',
        file: 'daylog-v2.15.0-armeabi-v7a.apk',
        sha256: '8f38c856d4abe827faa8a5db2c4f66315ca690ca77f0ccdcc92e0e87b810d339'
      },
      x86_64: {
        pill: 'v2.15.0 · versionCode 4032',
        file: 'daylog-v2.15.0-x86_64.apk',
        sha256: '566cdcca2421d11e76337499639b4630bb71e8475b50756bc425b5326aaa8964'
      },
      universal: {
        pill: 'v2.15.0 · versionCode 32',
        file: 'daylog-v2.15.0-android.apk',
        sha256: 'a52fc4f036222c55a18d6eddc1266be81148229274de2f434577f3d275e73d70'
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
})();
