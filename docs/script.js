(function () {
  'use strict';

  const SHOTS = [
    {
      key: 'home',
      badge: 'Home',
      title: 'Home Overview',
      src: 'assets/screenshots/home.png',
      alt: 'Daylog Home overview screen with one-tap quick logging and 2x2 bento summary',
      caption: 'One-tap +250 ml water, + Food, and + Activity buttons, wavy completion progress, and an interactive 7-day rhythm strip.'
    },
    {
      key: 'journal',
      badge: 'Journal',
      title: 'Daily Journal',
      src: 'assets/screenshots/journal.png',
      alt: 'Daily Journal with focused category tabs and semantic colors',
      caption: 'Focused tabs for Check-in, Food, Activity, and Habits & Notes — every field optional and color-coded.'
    },
    {
      key: 'ideas',
      badge: 'Ideas',
      title: 'Activity Ideas (v1.5.0)',
      src: 'assets/screenshots/ideas.png',
      alt: 'Activity Ideas suggesting approximate movement options',
      caption: 'Approximate sport & duration suggestions based on logged food minus already-logged sports, with effort filters and 1-tap logging.'
    },
    {
      key: 'history',
      badge: 'History',
      title: 'History & Calendar',
      src: 'assets/screenshots/history.png',
      alt: 'History calendar with monthly highlights and daily summary',
      caption: 'Expressive monthly calendar with squircle day selection, mood markers, and daily energy overview.'
    },
    {
      key: 'analytics',
      badge: 'Analytics',
      title: 'Analytics Overview',
      src: 'assets/screenshots/analytics.png',
      alt: 'Analytics overview with color-coded tiles and range picker',
      caption: 'Week, Month, 90D, and Year views with category filters and honest missing-day gaps.'
    },
    {
      key: 'settings',
      badge: 'Settings',
      title: 'Settings & Themes',
      src: 'assets/screenshots/settings.png',
      alt: 'Settings with Monet dynamic color, units, and offline backup',
      caption: 'Monet Dynamic Color, metric/imperial units, Activity Ideas modes, and JSON / SQLite local backups.'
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
      caption: 'Active minutes and rough food intake vs. activity burn comparison with clear non-medical disclaimer.'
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
      caption: 'App version info, local database diagnostics, open-source licenses, and creator credits.'
    }
  ];

  // Theme Toggle (persisted across all pages)
  const root = document.documentElement;
  const themeToggle = document.getElementById('theme-toggle');

  if (themeToggle) {
    themeToggle.addEventListener('click', () => {
      const next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
      root.setAttribute('data-theme', next);
      try {
        localStorage.setItem('daylog-theme', next);
      } catch (_) {
        // Ignore storage errors in private browsing.
      }
    });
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
