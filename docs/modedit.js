(() => {
  'use strict';

  const STORAGE_KEY = 'daylog-modedit-draft-v1';
  const ID_RE = /^[a-z0-9][a-z0-9._-]{1,63}$/;
  const MAX_BYTES = 2 * 1024 * 1024;
  const MAX_ITEMS = 300;

  const FOOD_CATEGORIES = [
    ['meal', 'Meal'],
    ['snack', 'Snack'],
    ['sweet', 'Sweet'],
    ['fruit', 'Fruit & Veg'],
    ['drink', 'Drink'],
    ['other', 'Other'],
  ];

  const SPORT_ICONS = [
    'sport', 'ski', 'snowboard', 'skate', 'climb', 'martial', 'box',
    'tennis', 'soccer', 'basketball', 'volleyball', 'swim', 'kayak',
    'surf', 'row', 'run', 'cycle', 'walk', 'gym', 'yoga', 'dance',
    'golf', 'hockey', 'bolt',
  ];

  const HABIT_ICONS = [
    'check', 'stretch', 'walk', 'book', 'mindful', 'moon',
    'water', 'sun', 'journal', 'leaf', 'music',
  ];

  const CAFFEINE_ICONS = [
    'coffee', 'cafe', 'latte', 'tea', 'matcha', 'energy', 'drink', 'ice',
  ];

  const TAG_CATEGORIES = [
    ['context', 'Context'],
    ['body', 'Body'],
    ['mind', 'Mind'],
  ];

  const TAG_ICONS = [
    'tag', 'spa', 'sun', 'moon', 'heart', 'bolt', 'work', 'study',
    'music', 'nature', 'home', 'travel', 'social', 'health', 'water',
  ];

  function createStarterModule() {
    return {
      format: 'daylog.module',
      schemaVersion: 1,
      id: 'community.my-starter-pack',
      name: {
        en: 'My Custom Daylog Pack',
        sk: 'Môj vlastný Daylog balíček',
        de: 'Mein eigenes Daylog-Paket',
      },
      version: '1.0.0',
      author: 'Community Creator',
      description: {
        en: 'Custom trilingual foods, sports, habits, caffeine drinks, and day tags created with ModEdit.',
        sk: 'Vlastné trojjazyčné jedlá, športy, návyky, kofeínové nápoje a tagy vytvorené v ModEdit.',
        de: 'Eigene dreisprachige Speisen, Sportarten, Gewohnheiten, Koffeingetränke und Tags aus ModEdit.',
      },
      tags: ['community', 'custom'],
      foods: [
        {
          name: { en: 'Pho Bo Soup', sk: 'Polievka Pho Bo', de: 'Pho-Bo-Suppe' },
          category: 'meal',
          servingLabel: { en: '1 bowl', sk: '1 miska', de: '1 Schüssel' },
          caloriesPerServing: 450,
          aliases: ['pho', 'pho bo'],
        },
      ],
      sports: [
        {
          name: { en: 'Padel', sk: 'Padel', de: 'Padel' },
          icon: 'tennis',
          approxKcalPerMinute: 7.5,
          aliases: ['padel'],
        },
      ],
      habits: [
        {
          name: { en: '10 min sunlight walk', sk: '10 min prechádzka na slnku', de: '10 Min. Spaziergang in der Sonne' },
          icon: 'sun',
        },
      ],
      caffeineDrinks: [
        {
          name: { en: 'Espresso Tonic', sk: 'Espresso Tonic', de: 'Espresso Tonic' },
          caffeineMg: 65,
          icon: 'ice',
          aliases: ['espresso tonic'],
        },
      ],
      dayTags: [
        {
          name: { en: 'Great focus', sk: 'Skvelé sústredenie', de: 'Toller Fokus' },
          category: 'mind',
          icon: 'bolt',
          aliases: ['focus'],
        },
      ],
    };
  }

  function createBlankModule() {
    return {
      format: 'daylog.module',
      schemaVersion: 1,
      id: 'community.new-pack',
      name: { en: '', sk: '', de: '' },
      version: '1.0.0',
      author: '',
      description: { en: '', sk: '', de: '' },
      tags: [],
      foods: [],
      sports: [],
      habits: [],
      caffeineDrinks: [],
      dayTags: [],
    };
  }

  function normalizeState(raw) {
    const safeI18n = (v) => {
      if (v && typeof v === 'object') {
        return {
          en: typeof v.en === 'string' ? v.en : '',
          sk: typeof v.sk === 'string' ? v.sk : '',
          de: typeof v.de === 'string' ? v.de : '',
        };
      }
      if (typeof v === 'string') return { en: v, sk: '', de: '' };
      return { en: '', sk: '', de: '' };
    };
    const safeAliases = (v) =>
      Array.isArray(v) ? v.map((x) => String(x || '').trim()).filter(Boolean) : [];

    return {
      format: 'daylog.module',
      schemaVersion: 1,
      id: typeof raw?.id === 'string' ? raw.id : 'community.new-pack',
      name: safeI18n(raw?.name),
      version: typeof raw?.version === 'string' ? raw.version : '1.0.0',
      author: typeof raw?.author === 'string' ? raw.author : '',
      description: safeI18n(raw?.description),
      tags: safeAliases(raw?.tags),
      foods: Array.isArray(raw?.foods)
        ? raw.foods.map((f) => ({
            name: safeI18n(f?.name),
            category: FOOD_CATEGORIES.some(([k]) => k === f?.category) ? f.category : 'meal',
            servingLabel: safeI18n(f?.servingLabel),
            caloriesPerServing: Number.isFinite(Number(f?.caloriesPerServing))
              ? Math.round(Number(f.caloriesPerServing))
              : 250,
            aliases: safeAliases(f?.aliases),
          }))
        : [],
      sports: Array.isArray(raw?.sports)
        ? raw.sports.map((s) => ({
            name: safeI18n(s?.name),
            icon: SPORT_ICONS.includes(s?.icon) ? s.icon : 'sport',
            approxKcalPerMinute: Number.isFinite(Number(s?.approxKcalPerMinute))
              ? Number(Number(s.approxKcalPerMinute).toFixed(1))
              : 6.0,
            aliases: safeAliases(s?.aliases),
          }))
        : [],
      habits: Array.isArray(raw?.habits)
        ? raw.habits.map((h) => ({
            name: safeI18n(h?.name),
            icon: HABIT_ICONS.includes(h?.icon) ? h.icon : 'check',
          }))
        : [],
      caffeineDrinks: Array.isArray(raw?.caffeineDrinks)
        ? raw.caffeineDrinks.map((c) => ({
            name: safeI18n(c?.name),
            caffeineMg: Number.isFinite(Number(c?.caffeineMg))
              ? Math.round(Number(c.caffeineMg))
              : 80,
            icon: CAFFEINE_ICONS.includes(c?.icon) ? c.icon : 'coffee',
            aliases: safeAliases(c?.aliases),
          }))
        : [],
      dayTags: Array.isArray(raw?.dayTags)
        ? raw.dayTags.map((t) => ({
            name: safeI18n(t?.name),
            category: TAG_CATEGORIES.some(([k]) => k === t?.category) ? t.category : 'context',
            icon: TAG_ICONS.includes(t?.icon) ? t.icon : 'tag',
            aliases: safeAliases(t?.aliases),
          }))
        : [],
    };
  }

  let state = createStarterModule();
  let activeCat = 'foods';
  let previewLang = 'en';
  let toastTimer = null;

  // DOM refs
  const $ = (id) => document.getElementById(id);
  const metaId = $('meta-id');
  const metaVersion = $('meta-version');
  const metaAuthor = $('meta-author');
  const metaTags = $('meta-tags');
  const metaNameEn = $('meta-name-en');
  const metaNameSk = $('meta-name-sk');
  const metaNameDe = $('meta-name-de');
  const metaDescEn = $('meta-desc-en');
  const metaDescSk = $('meta-desc-sk');
  const metaDescDe = $('meta-desc-de');

  const itemsListEl = $('me-items-list');
  const rawJsonEl = $('me-raw-json');
  const errorsListEl = $('me-errors-list');
  const validBadgeEl = $('me-valid-badge');
  const statusBannerEl = $('me-status-banner');
  const statusTitleEl = $('me-status-title');
  const statusSubEl = $('me-status-sub');
  const sizePillEl = $('me-size-pill');
  const phonePreviewEl = $('me-phone-preview');
  const fileInputEl = $('me-file-input');
  const officialSelectEl = $('me-official-select');
  const dropzoneEl = $('me-dropzone');
  const toastEl = $('me-toast');

  function showToast(msg, isError = false) {
    if (!toastEl) return;
    toastEl.textContent = msg;
    toastEl.classList.toggle('is-error', isError);
    toastEl.hidden = false;
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(() => {
      toastEl.hidden = true;
    }, 3200);
  }

  function escapeHtml(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function buildExportObject(st) {
    const cleanStr = (s) => String(s || '').replace(/[\r\n\t]+/g, ' ').trim();
    const cleanI18n = (obj) => ({
      en: cleanStr(obj?.en),
      sk: cleanStr(obj?.sk),
      de: cleanStr(obj?.de),
    });
    const cleanAliases = (arr) => {
      const seen = new Set();
      const out = [];
      for (const item of arr || []) {
        const c = cleanStr(item);
        if (c && !seen.has(c.toLowerCase())) {
          seen.add(c.toLowerCase());
          out.push(c);
          if (out.length >= 12) break;
        }
      }
      return out;
    };

    const out = {
      format: 'daylog.module',
      schemaVersion: 1,
      id: cleanStr(st.id).toLowerCase(),
      name: cleanI18n(st.name),
      version: cleanStr(st.version) || '1.0.0',
      author: cleanStr(st.author),
    };

    const d = cleanI18n(st.description);
    if (d.en || d.sk || d.de) {
      out.description = d;
    }

    const tags = cleanAliases(st.tags);
    if (tags.length > 0) out.tags = tags;

    if (st.foods.length > 0) {
      out.foods = st.foods.map((f) => {
        const item = {
          name: cleanI18n(f.name),
          category: f.category,
          servingLabel: cleanI18n(f.servingLabel),
          caloriesPerServing: Number(f.caloriesPerServing),
        };
        const al = cleanAliases(f.aliases);
        if (al.length > 0) item.aliases = al;
        return item;
      });
    }

    if (st.sports.length > 0) {
      out.sports = st.sports.map((s) => {
        const item = {
          name: cleanI18n(s.name),
          icon: s.icon,
          approxKcalPerMinute: Number(Number(s.approxKcalPerMinute).toFixed(1)),
        };
        const al = cleanAliases(s.aliases);
        if (al.length > 0) item.aliases = al;
        return item;
      });
    }

    if (st.habits.length > 0) {
      out.habits = st.habits.map((h) => ({
        name: cleanI18n(h.name),
        icon: h.icon,
      }));
    }

    if (st.caffeineDrinks.length > 0) {
      out.caffeineDrinks = st.caffeineDrinks.map((c) => {
        const item = {
          name: cleanI18n(c.name),
          caffeineMg: Number(c.caffeineMg),
          icon: c.icon,
        };
        const al = cleanAliases(c.aliases);
        if (al.length > 0) item.aliases = al;
        return item;
      });
    }

    if (st.dayTags.length > 0) {
      out.dayTags = st.dayTags.map((t) => {
        const item = {
          name: cleanI18n(t.name),
          category: t.category,
          icon: t.icon,
        };
        const al = cleanAliases(t.aliases);
        if (al.length > 0) item.aliases = al;
        return item;
      });
    }

    return out;
  }

  function validateExport(obj, jsonText) {
    const errors = [];
    const bytes = new TextEncoder().encode(jsonText).length;
    if (bytes > MAX_BYTES) {
      errors.push('File size exceeds 2 MB limit.');
    }

    if (!ID_RE.test(obj.id || '')) {
      errors.push('Module ID must be 2–64 lowercase letters, digits, dots, hyphens, or underscores.');
    }
    if (!obj.version) errors.push('Version is required (e.g. 1.0.0).');
    if (!obj.author) errors.push('Author is required.');

    const checkI18n = (val, label, maxLen) => {
      for (const lang of ['en', 'sk', 'de']) {
        const s = val?.[lang] || '';
        if (!s) {
          errors.push(`${label}: missing ${lang.toUpperCase()} translation.`);
        } else if (s.length > maxLen) {
          errors.push(`${label} (${lang.toUpperCase()}): exceeds ${maxLen} chars.`);
        }
      }
    };

    checkI18n(obj.name, 'Module name', 80);
    if (obj.description) {
      checkI18n(obj.description, 'Module description', 400);
    }

    const totalItems =
      (obj.foods?.length || 0) +
      (obj.sports?.length || 0) +
      (obj.habits?.length || 0) +
      (obj.caffeineDrinks?.length || 0) +
      (obj.dayTags?.length || 0);

    if (totalItems === 0) {
      errors.push('Add at least 1 item (food, sport, habit, caffeine drink, or day tag).');
    }

    if ((obj.foods?.length || 0) > MAX_ITEMS) errors.push(`Foods exceed ${MAX_ITEMS} items.`);
    (obj.foods || []).forEach((f, i) => {
      checkI18n(f.name, `Food #${i + 1} name`, 80);
      checkI18n(f.servingLabel, `Food #${i + 1} serving`, 48);
      if (!Number.isInteger(f.caloriesPerServing) || f.caloriesPerServing < 0 || f.caloriesPerServing > 5000) {
        errors.push(`Food #${i + 1}: caloriesPerServing must be an integer 0–5000.`);
      }
    });

    if ((obj.sports?.length || 0) > MAX_ITEMS) errors.push(`Sports exceed ${MAX_ITEMS} items.`);
    (obj.sports || []).forEach((s, i) => {
      checkI18n(s.name, `Sport #${i + 1} name`, 60);
      if (!Number.isFinite(s.approxKcalPerMinute) || s.approxKcalPerMinute < 0.5 || s.approxKcalPerMinute > 30) {
        errors.push(`Sport #${i + 1}: approxKcalPerMinute must be 0.5–30.0.`);
      }
    });

    if ((obj.habits?.length || 0) > MAX_ITEMS) errors.push(`Habits exceed ${MAX_ITEMS} items.`);
    (obj.habits || []).forEach((h, i) => {
      checkI18n(h.name, `Habit #${i + 1} name`, 64);
    });

    if ((obj.caffeineDrinks?.length || 0) > MAX_ITEMS) errors.push(`Caffeine drinks exceed ${MAX_ITEMS} items.`);
    (obj.caffeineDrinks || []).forEach((c, i) => {
      checkI18n(c.name, `Caffeine #${i + 1} name`, 60);
      if (!Number.isInteger(c.caffeineMg) || c.caffeineMg < 1 || c.caffeineMg > 1000) {
        errors.push(`Caffeine #${i + 1}: caffeineMg must be an integer 1–1000.`);
      }
    });

    if ((obj.dayTags?.length || 0) > MAX_ITEMS) errors.push(`Day tags exceed ${MAX_ITEMS} items.`);
    (obj.dayTags || []).forEach((t, i) => {
      checkI18n(t.name, `Day tag #${i + 1} name`, 32);
    });

    return { valid: errors.length === 0, errors, bytes, totalItems };
  }

  function persistDraft() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch (_) {
      // Ignore storage quota errors
    }
  }

  function syncMetaInputsFromState() {
    metaId.value = state.id;
    metaVersion.value = state.version;
    metaAuthor.value = state.author;
    metaTags.value = state.tags.join(', ');
    metaNameEn.value = state.name.en;
    metaNameSk.value = state.name.sk;
    metaNameDe.value = state.name.de;
    metaDescEn.value = state.description.en;
    metaDescSk.value = state.description.sk;
    metaDescDe.value = state.description.de;
  }

  function renderCategoryCounts() {
    ['foods', 'sports', 'habits', 'caffeineDrinks', 'dayTags'].forEach((cat) => {
      const el = $(`count-${cat}`);
      if (el) el.textContent = String(state[cat].length);
    });
  }

  function renderInspector({ updateRawJson = true } = {}) {
    renderCategoryCounts();
    const exportObj = buildExportObject(state);
    const jsonText = JSON.stringify(exportObj, null, 2) + '\n';
    const check = validateExport(exportObj, jsonText);

    if (updateRawJson && document.activeElement !== rawJsonEl) {
      rawJsonEl.value = jsonText;
    }

    const kb = (check.bytes / 1024).toFixed(1);
    sizePillEl.textContent = `${kb} KB / 2 MB`;

    if (check.valid) {
      validBadgeEl.textContent = 'Valid · Ready';
      validBadgeEl.className = 'pill pill-primary';
      statusBannerEl.classList.remove('is-invalid');
      statusBannerEl.classList.add('is-valid');
      statusTitleEl.textContent = `Valid .dlmod (${check.totalItems} items)`;
      statusSubEl.textContent = 'Passes Daylog’s strict EN / SK / DE schema check — ready to export and open on Android.';
      errorsListEl.innerHTML =
        '<li class="me-ok-item">All required English, Slovak, and German translations and numeric bounds are valid.</li>';
    } else {
      validBadgeEl.textContent = `${check.errors.length} issue${check.errors.length === 1 ? '' : 's'}`;
      validBadgeEl.className = 'pill me-pill-err';
      statusBannerEl.classList.remove('is-valid');
      statusBannerEl.classList.add('is-invalid');
      statusTitleEl.textContent = `${check.errors.length} validation issue${check.errors.length === 1 ? '' : 's'} to fix`;
      statusSubEl.textContent = check.errors[0];
      errorsListEl.innerHTML = check.errors
        .slice(0, 10)
        .map((err) => `<li class="me-err-item">${escapeHtml(err)}</li>`)
        .join('') +
        (check.errors.length > 10
          ? `<li class="me-err-item">+${check.errors.length - 10} more issues…</li>`
          : '');
    }

    renderPhonePreview(exportObj);
    persistDraft();
  }

  function renderPhonePreview(obj) {
    const lang = previewLang;
    const title = obj.name?.[lang] || '(Untitled module)';
    const desc = obj.description?.[lang] || '';
    const badges = [];
    if (obj.foods?.length) badges.push(`${obj.foods.length} foods`);
    if (obj.sports?.length) badges.push(`${obj.sports.length} sports`);
    if (obj.habits?.length) badges.push(`${obj.habits.length} habits`);
    if (obj.caffeineDrinks?.length) badges.push(`${obj.caffeineDrinks.length} drinks`);
    if (obj.dayTags?.length) badges.push(`${obj.dayTags.length} tags`);

    const sampleItems = [];
    (obj.foods || []).slice(0, 2).forEach((f) => {
      sampleItems.push(`🍽 ${f.name[lang] || '?'} · ${f.servingLabel[lang] || ''} (~${f.caloriesPerServing} kcal)`);
    });
    (obj.sports || []).slice(0, 2).forEach((s) => {
      sampleItems.push(`🏃 ${s.name[lang] || '?'} (~${s.approxKcalPerMinute} kcal/min)`);
    });
    (obj.habits || []).slice(0, 2).forEach((h) => {
      sampleItems.push(`✓ ${h.name[lang] || '?'}`);
    });
    (obj.caffeineDrinks || []).slice(0, 2).forEach((c) => {
      sampleItems.push(`☕ ${c.name[lang] || '?'} (${c.caffeineMg} mg)`);
    });
    (obj.dayTags || []).slice(0, 2).forEach((t) => {
      sampleItems.push(`🏷 ${t.name[lang] || '?'}`);
    });

    phonePreviewEl.innerHTML = `
      <div class="me-prev-head">
        <strong>${escapeHtml(title)}</strong>
        <span>v${escapeHtml(obj.version || '1.0.0')} · ${escapeHtml(obj.author || 'Author')} · EN/SK/DE</span>
      </div>
      ${desc ? `<p class="me-prev-desc">${escapeHtml(desc)}</p>` : ''}
      <div class="me-prev-pills">
        ${badges.length ? badges.map((b) => `<span class="mod-count-pill">${escapeHtml(b)}</span>`).join('') : '<span class="mod-count-pill">0 items</span>'}
      </div>
      ${
        sampleItems.length
          ? `<ul class="me-prev-samples">${sampleItems.map((s) => `<li>${escapeHtml(s)}</li>`).join('')}</ul>`
          : ''
      }
    `;
  }

  function selectOptions(options, selected) {
    return options
      .map((opt) => {
        const [val, label] = Array.isArray(opt) ? opt : [opt, opt];
        return `<option value="${escapeHtml(val)}"${val === selected ? ' selected' : ''}>${escapeHtml(label)}</option>`;
      })
      .join('');
  }

  function renderItemsList() {
    const list = state[activeCat];
    if (!list || list.length === 0) {
      itemsListEl.innerHTML = `
        <div class="me-empty-items">
          <strong>No items in this category yet.</strong>
          <p>Click <em>+ Add Item</em> above to add your first trilingual entry.</p>
        </div>
      `;
      return;
    }

    itemsListEl.innerHTML = list
      .map((item, idx) => {
        let extraFields = '';
        if (activeCat === 'foods') {
          extraFields = `
            <div class="me-grid-3">
              <div class="me-field">
                <label>Category</label>
                <select data-idx="${idx}" data-prop="category">${selectOptions(FOOD_CATEGORIES, item.category)}</select>
              </div>
              <div class="me-field">
                <label>Calories / serving (0–5000)</label>
                <input type="number" min="0" max="5000" step="1" data-idx="${idx}" data-prop="caloriesPerServing" value="${escapeHtml(item.caloriesPerServing)}" />
              </div>
              <div class="me-field">
                <label>Smart Log aliases <span class="me-opt">(comma)</span></label>
                <input type="text" data-idx="${idx}" data-prop="aliases" value="${escapeHtml(item.aliases.join(', '))}" placeholder="halusky, dumplings" />
              </div>
            </div>
            <div class="me-i18n-sub">
              <span class="me-i18n-mini">Serving label <span class="me-req">* EN · SK · DE</span></span>
              <div class="me-grid-3">
                <input type="text" maxlength="48" data-idx="${idx}" data-i18n="servingLabel.en" value="${escapeHtml(item.servingLabel.en)}" placeholder="EN: 1 plate (350 g)" />
                <input type="text" maxlength="48" data-idx="${idx}" data-i18n="servingLabel.sk" value="${escapeHtml(item.servingLabel.sk)}" placeholder="SK: 1 tanier (350 g)" />
                <input type="text" maxlength="48" data-idx="${idx}" data-i18n="servingLabel.de" value="${escapeHtml(item.servingLabel.de)}" placeholder="DE: 1 Teller (350 g)" />
              </div>
            </div>
          `;
        } else if (activeCat === 'sports') {
          extraFields = `
            <div class="me-grid-3">
              <div class="me-field">
                <label>Icon</label>
                <select data-idx="${idx}" data-prop="icon">${selectOptions(SPORT_ICONS, item.icon)}</select>
              </div>
              <div class="me-field">
                <label>Approx kcal / min (0.5–30.0)</label>
                <input type="number" min="0.5" max="30" step="0.1" data-idx="${idx}" data-prop="approxKcalPerMinute" value="${escapeHtml(item.approxKcalPerMinute)}" />
              </div>
              <div class="me-field">
                <label>Smart Log aliases <span class="me-opt">(comma)</span></label>
                <input type="text" data-idx="${idx}" data-prop="aliases" value="${escapeHtml(item.aliases.join(', '))}" placeholder="skiing, lyzoval" />
              </div>
            </div>
          `;
        } else if (activeCat === 'habits') {
          extraFields = `
            <div class="me-grid-3">
              <div class="me-field">
                <label>Habit Icon</label>
                <select data-idx="${idx}" data-prop="icon">${selectOptions(HABIT_ICONS, item.icon)}</select>
              </div>
            </div>
          `;
        } else if (activeCat === 'caffeineDrinks') {
          extraFields = `
            <div class="me-grid-3">
              <div class="me-field">
                <label>Caffeine mg (1–1000)</label>
                <input type="number" min="1" max="1000" step="1" data-idx="${idx}" data-prop="caffeineMg" value="${escapeHtml(item.caffeineMg)}" />
              </div>
              <div class="me-field">
                <label>Icon</label>
                <select data-idx="${idx}" data-prop="icon">${selectOptions(CAFFEINE_ICONS, item.icon)}</select>
              </div>
              <div class="me-field">
                <label>Smart Log aliases <span class="me-opt">(comma)</span></label>
                <input type="text" data-idx="${idx}" data-prop="aliases" value="${escapeHtml(item.aliases.join(', '))}" placeholder="flat white, flatwhite" />
              </div>
            </div>
          `;
        } else if (activeCat === 'dayTags') {
          extraFields = `
            <div class="me-grid-3">
              <div class="me-field">
                <label>Category</label>
                <select data-idx="${idx}" data-prop="category">${selectOptions(TAG_CATEGORIES, item.category)}</select>
              </div>
              <div class="me-field">
                <label>Icon</label>
                <select data-idx="${idx}" data-prop="icon">${selectOptions(TAG_ICONS, item.icon)}</select>
              </div>
              <div class="me-field">
                <label>Smart Log aliases <span class="me-opt">(comma)</span></label>
                <input type="text" data-idx="${idx}" data-prop="aliases" value="${escapeHtml(item.aliases.join(', '))}" placeholder="saunoval, sauna" />
              </div>
            </div>
          `;
        }

        const titlePreview = item.name.en || item.name.sk || item.name.de || `Item #${idx + 1}`;
        return `
          <div class="me-item-card">
            <div class="me-item-head">
              <strong>#${idx + 1} · ${escapeHtml(titlePreview)}</strong>
              <div class="me-item-btns">
                <button type="button" class="copy-btn" data-action="up" data-idx="${idx}" ${idx === 0 ? 'disabled' : ''} title="Move up">&uarr;</button>
                <button type="button" class="copy-btn" data-action="down" data-idx="${idx}" ${idx === list.length - 1 ? 'disabled' : ''} title="Move down">&darr;</button>
                <button type="button" class="copy-btn" data-action="dup" data-idx="${idx}" title="Duplicate">Copy</button>
                <button type="button" class="copy-btn me-btn-danger" data-action="del" data-idx="${idx}" title="Remove">Delete</button>
              </div>
            </div>
            <div class="me-i18n-sub">
              <span class="me-i18n-mini">Name <span class="me-req">* EN · SK · DE</span></span>
              <div class="me-grid-3">
                <input type="text" maxlength="${activeCat === 'dayTags' ? 32 : 80}" data-idx="${idx}" data-i18n="name.en" value="${escapeHtml(item.name.en)}" placeholder="EN name" />
                <input type="text" maxlength="${activeCat === 'dayTags' ? 32 : 80}" data-idx="${idx}" data-i18n="name.sk" value="${escapeHtml(item.name.sk)}" placeholder="SK názov" />
                <input type="text" maxlength="${activeCat === 'dayTags' ? 32 : 80}" data-idx="${idx}" data-i18n="name.de" value="${escapeHtml(item.name.de)}" placeholder="DE Name" />
              </div>
            </div>
            ${extraFields}
          </div>
        `;
      })
      .join('');
  }

  function addNewItem() {
    if (state[activeCat].length >= MAX_ITEMS) {
      showToast(`Maximum ${MAX_ITEMS} items per category reached.`, true);
      return;
    }
    const templates = {
      foods: () => ({
        name: { en: '', sk: '', de: '' },
        category: 'meal',
        servingLabel: { en: '1 serving', sk: '1 porcia', de: '1 Portion' },
        caloriesPerServing: 250,
        aliases: [],
      }),
      sports: () => ({
        name: { en: '', sk: '', de: '' },
        icon: 'sport',
        approxKcalPerMinute: 6.5,
        aliases: [],
      }),
      habits: () => ({
        name: { en: '', sk: '', de: '' },
        icon: 'check',
      }),
      caffeineDrinks: () => ({
        name: { en: '', sk: '', de: '' },
        caffeineMg: 80,
        icon: 'coffee',
        aliases: [],
      }),
      dayTags: () => ({
        name: { en: '', sk: '', de: '' },
        category: 'context',
        icon: 'tag',
        aliases: [],
      }),
    };
    state[activeCat].push(templates[activeCat]());
    renderItemsList();
    renderInspector();
    const lastInput = itemsListEl.querySelector('.me-item-card:last-child input');
    if (lastInput) lastInput.focus();
  }

  function exportDlmodFile() {
    const obj = buildExportObject(state);
    const jsonText = JSON.stringify(obj, null, 2) + '\n';
    const check = validateExport(obj, jsonText);
    if (!check.valid) {
      showToast(`Fix ${check.errors.length} validation issue(s) before exporting: ${check.errors[0]}`, true);
      return;
    }
    const fileSlug = (obj.id || 'daylog-module').replace(/[^a-z0-9._-]/g, '-');
    const filename = `${fileSlug}.dlmod`;
    const blob = new Blob([jsonText], { type: 'application/json;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    URL.revokeObjectURL(url);
    showToast(`Exported ${filename} (${(check.bytes / 1024).toFixed(1)} KB)`);
  }

  async function copyJsonToClipboard() {
    const obj = buildExportObject(state);
    const jsonText = JSON.stringify(obj, null, 2) + '\n';
    try {
      await navigator.clipboard.writeText(jsonText);
      showToast('Copied .dlmod JSON to clipboard');
    } catch (_) {
      rawJsonEl.select();
      document.execCommand('copy');
      showToast('Copied .dlmod JSON');
    }
  }

  function loadJsonText(text, sourceLabel) {
    try {
      const parsed = JSON.parse(text);
      if (!parsed || typeof parsed !== 'object') {
        throw new Error('Root must be a JSON object.');
      }
      state = normalizeState(parsed);
      syncMetaInputsFromState();
      // Switch to first non-empty category for immediate visibility
      const firstCat = ['foods', 'sports', 'habits', 'caffeineDrinks', 'dayTags'].find(
        (c) => state[c].length > 0
      );
      if (firstCat) setActiveCategory(firstCat);
      else renderItemsList();
      renderInspector();
      showToast(`Loaded ${sourceLabel}`);
    } catch (err) {
      showToast(`Could not load module: ${err.message}`, true);
    }
  }

  function handleFile(file) {
    if (!file) return;
    if (file.size > MAX_BYTES) {
      showToast('File is too large (max 2 MB).', true);
      return;
    }
    const reader = new FileReader();
    reader.onload = () => loadJsonText(String(reader.result || ''), file.name);
    reader.onerror = () => showToast('Failed to read file.', true);
    reader.readAsText(file, 'utf-8');
  }

  async function loadOfficialPack(filename) {
    if (!filename) return;
    try {
      const resp = await fetch(`modules/${encodeURIComponent(filename)}`);
      if (!resp.ok) throw new Error(`HTTP ${resp.status}`);
      const text = await resp.text();
      loadJsonText(text, filename);
    } catch (err) {
      showToast(`Could not fetch ${filename}: ${err.message}`, true);
    }
  }

  function setActiveCategory(cat) {
    activeCat = cat;
    document.querySelectorAll('.me-cat-tab').forEach((btn) => {
      const active = btn.dataset.cat === cat;
      btn.classList.toggle('is-active', active);
      btn.setAttribute('aria-selected', String(active));
    });
    renderItemsList();
  }

  // Wire metadata listeners
  const bindMeta = (el, updater) => {
    el.addEventListener('input', () => {
      updater(el.value);
      renderInspector();
    });
  };
  bindMeta(metaId, (v) => { state.id = v; });
  bindMeta(metaVersion, (v) => { state.version = v; });
  bindMeta(metaAuthor, (v) => { state.author = v; });
  bindMeta(metaTags, (v) => {
    state.tags = v.split(',').map((s) => s.trim()).filter(Boolean);
  });
  bindMeta(metaNameEn, (v) => { state.name.en = v; });
  bindMeta(metaNameSk, (v) => { state.name.sk = v; });
  bindMeta(metaNameDe, (v) => { state.name.de = v; });
  bindMeta(metaDescEn, (v) => { state.description.en = v; });
  bindMeta(metaDescSk, (v) => { state.description.sk = v; });
  bindMeta(metaDescDe, (v) => { state.description.de = v; });

  // Category tabs
  document.querySelectorAll('.me-cat-tab').forEach((btn) => {
    btn.addEventListener('click', () => setActiveCategory(btn.dataset.cat));
  });

  // Preview language switcher
  document.querySelectorAll('[data-preview-lang]').forEach((btn) => {
    btn.addEventListener('click', () => {
      previewLang = btn.dataset.previewLang || 'en';
      document.querySelectorAll('[data-preview-lang]').forEach((b) => {
        b.classList.toggle('is-active', b === btn);
      });
      renderInspector({ updateRawJson: false });
    });
  });

  // Delegated item editing
  itemsListEl.addEventListener('input', (e) => {
    const target = e.target;
    const idx = Number(target.dataset.idx);
    if (!Number.isInteger(idx) || !state[activeCat][idx]) return;
    const item = state[activeCat][idx];

    if (target.dataset.i18n) {
      const [field, lang] = target.dataset.i18n.split('.');
      item[field][lang] = target.value;
      const heading = target.closest('.me-item-card')?.querySelector('.me-item-head strong');
      if (heading && field === 'name') {
        heading.textContent = `#${idx + 1} · ${item.name.en || item.name.sk || item.name.de || `Item #${idx + 1}`}`;
      }
    } else if (target.dataset.prop) {
      const prop = target.dataset.prop;
      if (prop === 'aliases') {
        item.aliases = target.value.split(',').map((s) => s.trim()).filter(Boolean);
      } else if (prop === 'caloriesPerServing' || prop === 'caffeineMg') {
        item[prop] = target.value === '' ? NaN : Number(target.value);
      } else if (prop === 'approxKcalPerMinute') {
        item[prop] = target.value === '' ? NaN : Number(target.value);
      } else {
        item[prop] = target.value;
      }
    }
    renderInspector();
  });

  itemsListEl.addEventListener('change', (e) => {
    const target = e.target;
    if (target.tagName !== 'SELECT') return;
    const idx = Number(target.dataset.idx);
    if (!Number.isInteger(idx) || !state[activeCat][idx]) return;
    state[activeCat][idx][target.dataset.prop] = target.value;
    renderInspector();
  });

  itemsListEl.addEventListener('click', (e) => {
    const btn = e.target.closest('button[data-action]');
    if (!btn) return;
    const idx = Number(btn.dataset.idx);
    const list = state[activeCat];
    if (!Number.isInteger(idx) || !list[idx]) return;
    const action = btn.dataset.action;

    if (action === 'del') {
      list.splice(idx, 1);
    } else if (action === 'dup') {
      const clone = JSON.parse(JSON.stringify(list[idx]));
      list.splice(idx + 1, 0, clone);
    } else if (action === 'up' && idx > 0) {
      [list[idx - 1], list[idx]] = [list[idx], list[idx - 1]];
    } else if (action === 'down' && idx < list.length - 1) {
      [list[idx + 1], list[idx]] = [list[idx], list[idx + 1]];
    }
    renderItemsList();
    renderInspector();
  });

  // Top & inspector buttons
  $('me-add-item-btn').addEventListener('click', addNewItem);
  $('me-download-btn').addEventListener('click', exportDlmodFile);
  $('header-export-btn').addEventListener('click', exportDlmodFile);
  $('me-copy-btn').addEventListener('click', copyJsonToClipboard);
  $('me-copy-json-inline').addEventListener('click', copyJsonToClipboard);

  $('me-apply-json-btn').addEventListener('click', () => {
    loadJsonText(rawJsonEl.value, 'edited JSON');
  });

  $('me-import-btn').addEventListener('click', () => fileInputEl.click());
  fileInputEl.addEventListener('change', () => {
    if (fileInputEl.files?.[0]) handleFile(fileInputEl.files[0]);
    fileInputEl.value = '';
  });

  officialSelectEl.addEventListener('change', () => {
    const chosen = officialSelectEl.value;
    if (chosen) {
      loadOfficialPack(chosen);
      officialSelectEl.value = '';
    }
  });

  $('me-new-btn').addEventListener('click', () => {
    state = createBlankModule();
    syncMetaInputsFromState();
    setActiveCategory('foods');
    renderInspector();
    showToast('Started a blank .dlmod pack');
  });

  $('me-sample-btn').addEventListener('click', () => {
    state = createStarterModule();
    syncMetaInputsFromState();
    setActiveCategory('foods');
    renderInspector();
    showToast('Loaded starter trilingual template');
  });

  // Drag & drop support across file bar & page
  ['dragenter', 'dragover'].forEach((ev) => {
    dropzoneEl.addEventListener(ev, (e) => {
      e.preventDefault();
      dropzoneEl.classList.add('is-dragover');
    });
  });
  ['dragleave', 'drop'].forEach((ev) => {
    dropzoneEl.addEventListener(ev, (e) => {
      e.preventDefault();
      dropzoneEl.classList.remove('is-dragover');
    });
  });
  dropzoneEl.addEventListener('drop', (e) => {
    const file = e.dataTransfer?.files?.[0];
    if (file) handleFile(file);
  });

  // Startup: check ?pack=... URL param first, then localStorage draft, else starter
  const params = new URLSearchParams(window.location.search);
  const packParam = params.get('pack');
  if (packParam && /^[a-z0-9._-]+\.dlmod$/i.test(packParam)) {
    syncMetaInputsFromState();
    renderItemsList();
    renderInspector();
    loadOfficialPack(packParam);
  } else {
    try {
      const saved = localStorage.getItem(STORAGE_KEY);
      if (saved) state = normalizeState(JSON.parse(saved));
    } catch (_) {
      state = createStarterModule();
    }
    syncMetaInputsFromState();
    renderItemsList();
    renderInspector();
  }
})();
