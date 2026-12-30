/// Natural Slovak (`sk`) translation dictionary for Daylog.
const Map<String, String> translationsSk = {
  // Navigation & common actions
  'nav_home': 'Domov',
  'nav_journal': 'Denník',
  'nav_ideas': 'Nápady',
  'nav_history': 'História',
  'nav_analytics': 'Prehľad',
  'nav_settings': 'Nastavenia',

  'common_cancel': 'Zrušiť',
  'common_save': 'Uložiť',
  'common_add': 'Pridať',
  'common_edit': 'Upraviť',
  'common_delete': 'Zmazať',
  'common_done': 'Hotovo',
  'common_close': 'Zavrieť',
  'common_skip': 'Preskočiť',
  'common_back': 'Späť',
  'common_continue': 'Pokračovať',
  'common_retry': 'Skúsiť znova',
  'common_clear': 'Vymazať',
  'common_all': 'Všetko',
  'common_today': 'Dnes',
  'common_yesterday': 'Včera',
  'common_optional': 'Voliteľné',
  'common_custom': 'Vlastné',
  'common_restore': 'Obnoviť',
  'common_archive': 'Archivovať',
  'common_log': 'Zapísať',
  'common_see_all': 'Zobraziť všetko',
  'common_search': 'Hľadať',
  'common_not_logged': 'Nezapísané',
  'common_kcal': 'kcal',

  // Greetings
  'greeting_late_night': 'Pokojnú noc',
  'greeting_morning': 'Dobré ráno',
  'greeting_afternoon': 'Dobrý deň',
  'greeting_evening': 'Dobrý večer',

  // Launch screen
  'launch_subtitle': 'Offline denný denník zdravia a životného štýlu',

  // Setup guide (First-time onboarding)
  'setup_step_of': 'Krok {current} z {total}',
  'setup_start_journaling': 'Začať zapisovať',
  'setup_welcome_title': 'Vitajte v Daylogu',
  'setup_welcome_body':
      'Pokojný offline denník zdravia a životného štýlu. Vyberte si jazyk a nastavenia za 30 sekúnd — alebo tento krok preskočte.',
  'setup_choose_language': 'Vyberte si jazyk',
  'setup_language_default_hint':
      'Predvolený: English · Zmeniť môžete kedykoľvek v Nastaveniach',
  'setup_highlight_offline_title': '100 % offline a súkromné',
  'setup_highlight_offline_body':
      'Žiadne povolenie na internet, žiadne účty ani trackery. Všetko ostáva lokálne v SQLite.',
  'setup_highlight_optional_title': 'Každé pole je voliteľné',
  'setup_highlight_optional_body':
      'Zapíšte si pohár vody, jedlo, šport, spánok, náladu, návyky alebo poznámky — vlastným tempom.',
  'setup_highlight_neutral_title': 'Neutrálne a poctivé grafy',
  'setup_highlight_neutral_body':
      'Žiadne porovnávanie tela ani tlak na série. Nezapísané dni ostávajú prázdne, nie ako nula.',
  'setup_look_title': 'Prispôsobte si vzhľad',
  'setup_look_body':
      'Vyberte si tému a preferované jednotky. Všetko sa prejaví okamžite a dá sa kedykoľvek zmeniť v Nastaveniach.',
  'setup_ideas_title': 'Nápady na pohyb',
  'setup_ideas_body':
      'Keď si zapíšete jedlo alebo snack, Daylog môže v karte Nápady ukázať orientačné možnosti športu, záťaže a dĺžky — s automatickým odpočítaním už zapísaných aktivít.',
  'setup_habits_title': 'Vyberte si denné návyky',
  'setup_habits_body':
      'Zvoľte si, ktoré prednastavené návyky sa zobrazia v Denníku, alebo si hneď pridajte vlastný. Kedykoľvek ich môžete upraviť.',
  'setup_habits_error': 'Návyky sa teraz nepodarilo načítať.',
  'setup_habit_active': 'Aktívny v dennom zozname',
  'setup_habit_hidden': 'Skrytý z denného zoznamu',
  'setup_add_custom_habit': 'Pridať vlastný návyk',
  'setup_all_set_note':
      'Všetko je pripravené! Tohoto sprievodcu si môžete kedykoľvek znova otvoriť v Nastaveniach.',
  'setup_new_habit_dialog_title': 'Nový denný návyk',
  'setup_new_habit_label': 'Názov návyku',
  'setup_new_habit_hint': 'napr. Večerný strečing',

  // Themes & units
  'theme_system': 'Systém',
  'theme_light': 'Svetlá',
  'theme_dark': 'Tmavá',
  'unit_weight': 'Hmotnosť',
  'unit_height': 'Výška',
  'unit_hydration': 'Pitný režim',

  // Suggestion modes
  'mode_balance': 'Vyrovnať',
  'mode_balance_desc':
      'Orientačne vyrovnať zapísaný príjem jedla (~0 bilancia)',
  'mode_extra': 'Do mínusu',
  'mode_extra_desc': 'Pridať voliteľnú rezervu pohybu nad zapísané jedlo',
  'mode_off': 'Vypnúť',
  'mode_off_desc': 'Úplne skryť kartu Nápady z dolnej navigácie',
  'mode_extra_margin_label': 'Extra rezerva pohybu nad zapísané jedlo',

  // Mood levels
  'mood_very_low': 'Veľmi nízka',
  'mood_low': 'Nízka',
  'mood_neutral': 'Vyrovnaná',
  'mood_good': 'Dobrá',
  'mood_great': 'Výborná',

  // Sleep quality
  'sleep_q_restless': 'Nekľudný',
  'sleep_q_fair': 'Ľahký',
  'sleep_q_okay': 'Ujde',
  'sleep_q_good': 'Dobrý',
  'sleep_q_restorative': 'Výdatný',

  // Activity types
  'activity_walk': 'Chôdza',
  'activity_run': 'Beh',
  'activity_cycle': 'Bicykel',
  'activity_strength': 'Silový tréning',
  'activity_yoga': 'Joga',
  'activity_swim': 'Plávanie',
  'activity_stretch': 'Mobilita',
  'activity_hike': 'Turistika',
  'activity_sport': 'Šport',
  'activity_other': 'Iné',

  // Activity intensities
  'intensity_light': 'Ľahká',
  'intensity_moderate': 'Stredná',
  'intensity_vigorous': 'Intenzívna',

  // Food categories
  'food_cat_meal': 'Jedlo',
  'food_cat_snack': 'Snack',
  'food_cat_sweet': 'Sladké',
  'food_cat_fruit': 'Ovocie a zelenina',
  'food_cat_drink': 'Nápoj',
  'food_cat_other': 'Ostatné',

  // Disclaimer & energy card
  'disclaimer_default':
      'Nie je to lekárske ani výživové poradenstvo. Údaje o prijatých a spálených kalóriách sú len orientačné odhady a nikdy nie sú presné.',
  'disclaimer_ideas':
      'Nie je to lekárske, športové ani výživové poradenstvo. Kalorické príjmy, spaľovanie a dĺžky cvičenia sú len hrubé odhady a nikdy nie sú presné. Telo prirodzene spotrebúva energiu aj v pokoji — počúvajte svoje telo a oddýchnite si vždy, keď potrebujete.',
  'energy_card_title': 'Denný odhad energie',
  'energy_intake': 'Príjem',
  'energy_burned': 'Spálené',
  'energy_est_net': 'Odhad rozdielu',

  // Dashboard / Home
  'home_loading': 'Otváram denník...',
  'home_error_title': 'Denník sa nepodarilo načítať',
  'home_error_body': 'Nastala chyba pri čítaní lokálnej databázy: {error}',
  'home_water_added': 'Pridané {amount} do dnešného záznamu',
  'home_food_logged': 'Zapísané {name} (~{kcal} kcal)',
  'home_activity_logged': 'Zapísané: {type} ({duration})',
  'home_logged_today': 'Dnes zapísané',
  'home_no_entry_today': 'Dnes zatiaľ bez záznamu',
  'home_hero_underway': 'Dnešný záznam je rozpracovaný',
  'home_hero_check_in': 'Zaznamenajte svoj deň',
  'home_hero_empty_body':
      'Zapíšte si len to, čo dnes dáva zmysel — náladu, spánok, vodu, jedlo, pohyb alebo krátku poznámku.',
  'home_hero_sections_logged': 'Zatiaľ zapísané: {count} {label}',
  'home_hero_habits_progress': ' · {done}/{total} návykov',
  'home_open_today_journal': 'Otvoriť dnešný denník',
  'home_start_today_log': 'Začať dnešný záznam',
  'home_quick_food': '+ Jedlo',
  'home_quick_activity': '+ Pohyb',
  'home_highlights': 'Zaujímavosti',
  'home_highlights_sub': 'Z vašich uložených záznamov',
  'home_recent_entries': 'Posledné záznamy',
  'home_empty_title': 'Váš denník začína tu',
  'home_empty_body':
      'Zapisujte si spánok, náladu, vodu, jedlo, pohyb alebo poznámky vlastným tempom. Všetko ostáva súkromné vo vašom zariadení.',
  'home_create_first_entry': 'Vytvoriť prvý záznam',
  'home_bento_mood': 'Nálada',
  'home_bento_sleep': 'Spánok',
  'home_bento_water': 'Voda',
  'home_bento_energy': 'Odhad energie',
  'home_7day_rhythm': 'Posledných 7 dní',
  'home_7day_logged': '{logged}/7 zapísaných',
  'home_avg_sleep': 'Priem. spánok',
  'home_active_time': 'Aktívny čas',
  'home_total_entries': 'Všetky záznamy',
  'home_longest_sleep': 'Najdlhší spánok',
  'home_most_active_day': 'Najaktívnejší deň',
  'home_recent_mood': 'Posledná nálada',

  // Daily Journal
  'journal_title': 'Denný záznam',
  'journal_loading': 'Načítavam záznam...',
  'journal_tab_all': 'Všetko',
  'journal_tab_checkin': 'Základ',
  'journal_tab_food': 'Jedlo',
  'journal_tab_activity': 'Pohyb',
  'journal_tab_habits': 'Návyky a poznámky',
  'journal_chapter_checkin': 'Denný prehľad',
  'journal_chapter_food_move': 'Jedlo a pohyb',
  'journal_chapter_habits_notes': 'Návyky, telo a poznámky',
  'journal_section_mood': 'Nálada',
  'journal_section_sleep': 'Spánok',
  'journal_section_hydration': 'Pitný režim',
  'journal_section_food': 'Jedlo a snacky',
  'journal_section_activity': 'Fyzická aktivita',
  'journal_section_habits': 'Denné návyky',
  'journal_section_body': 'Telesné miery',
  'journal_section_notes': 'Osobné poznámky',
  'journal_save_entry': 'Uložiť záznam',
  'journal_saved': 'Záznam uložený',
  'journal_delete_entry': 'Zmazať záznam',
  'journal_delete_confirm_title': 'Zmazať záznam?',
  'journal_delete_confirm_body':
      'Naozaj odstrániť záznam pre {date}? Túto akciu nemožno vrátiť bez zálohy.',
  'journal_deleted': 'Záznam zmazaný',
  'journal_add_food': 'Pridať jedlo alebo snack',
  'journal_add_activity': 'Pridať aktivitu',
  'journal_add_habit': 'Pridať návyk',
  'journal_no_food': 'Zatiaľ nie je zapísané žiadne jedlo ani snack.',
  'journal_no_activity': 'Zatiaľ nie je zapísaná žiadna aktivita.',
  'journal_no_habits': 'Zatiaľ žiadne aktívne návyky.',
  'journal_notes_hint': 'Napíšte si krátku poznámku alebo postreh k dňu...',
  'journal_body_optional': 'Voliteľné a neutrálne',
  'journal_prev_day': 'Predchádzajúci deň',
  'journal_next_day': 'Nasledujúci deň',
  'journal_pick_date': 'Vybrať dátum',
  'journal_custom_water': 'Vlastné množstvo',
  'journal_sleep_duration': 'Dĺžka spánku',
  'journal_sleep_quality': 'Kvalita spánku',
  'journal_sleep_not_logged': 'Nezapísané',
  'journal_clear_sleep': 'Vymazať spánok',
  'journal_log_sleep': 'Zapísať spánok',
  'journal_last_height': 'Naposledy zapísané: {value} ({date})',
  'journal_unsaved_hint': 'Neuložené zmeny',
  'journal_sections_progress': 'Zapísaných {filled} zo 6 sekcií',

  // Food picker & Activity editor sheets
  'food_picker_title': 'Pridať jedlo alebo snack',
  'food_picker_search': 'Hľadať jedlá a snacky...',
  'food_picker_new_item': 'Nové jedlo',
  'food_picker_servings': 'Porcie',
  'food_picker_note_optional': 'Poznámka (voliteľná)',
  'food_picker_add_to_day': 'Pridať do dňa (~{kcal} kcal)',
  'food_picker_empty': 'Žiadne zodpovedajúce položky.',
  'food_dialog_add_title': 'Pridať vlastné jedlo alebo snack',
  'food_dialog_edit_title': 'Upraviť položku',
  'food_dialog_name': 'Názov',
  'food_dialog_name_hint': 'napr. Horká čokoláda',
  'food_dialog_serving': 'Popis porcie',
  'food_dialog_serving_hint': 'napr. 1 tyčinka (40 g)',
  'food_dialog_kcal': 'Orientačné kcal na porciu',
  'food_dialog_category': 'Kategória',
  'activity_editor_add_title': 'Pridať fyzickú aktivitu',
  'activity_editor_edit_title': 'Upraviť aktivitu',
  'activity_editor_type': 'Typ aktivity',
  'activity_editor_duration': 'Trvanie (minúty)',
  'activity_editor_effort': 'Záťaž (voliteľná)',
  'activity_editor_est_burn': 'Orientačný odhad spálenia (kcal)',
  'activity_editor_note': 'Poznámka (voliteľná)',
  'activity_editor_save': 'Uložiť aktivitu',

  // Activity Ideas
  'ideas_title': 'Nápady na pohyb',
  'ideas_mode_tooltip': 'Režim odporúčaní',
  'ideas_loading': 'Počítam návrhy na pohyb...',
  'ideas_error_title': 'Dnešný záznam sa nepodarilo načítať',
  'ideas_off_title': 'Nápady na pohyb sú vypnuté',
  'ideas_off_body':
      'Odporúčania pohybu ste vypli v Nastaveniach. Režim Vyrovnať alebo Do mínusu môžete kedykoľvek znova zapnúť.',
  'ideas_enable': 'Zapnúť nápady',
  'ideas_no_food_title': 'Dnes zatiaľ nie je zapísané jedlo',
  'ideas_no_food_body':
      'Najprv si zapíšte jedlo alebo snack a zobrazia sa orientačné tipy na šport, záťaž a dĺžku na vyrovnanie príjmu.',
  'ideas_log_food_btn': 'Zapísať jedlo alebo snack',
  'ideas_movement_options': 'Možnosti pohybu',
  'ideas_movement_sub':
      'Vyberte si záťaž alebo klepnite na Zapísať pri ľubovoľnej možnosti',
  'ideas_recommended_pace': 'Odporúčané tempo',
  'ideas_todays_inputs': 'Dnešné vstupy',
  'ideas_todays_inputs_sub': 'Z čoho vychádzajú tieto orientačné odhady',
  'ideas_already_logged': 'Už zapísané aktivity',
  'ideas_mode_badge_extra': 'Do mínusu (-{kcal} kcal)',
  'ideas_mode_badge_balance': 'Vyrovnať (~0 bilancia)',
  'ideas_log_food_hero': 'Zapíšte jedlo pre návrhy',
  'ideas_balanced_hero': 'Dnes orientačne vyrovnané',
  'ideas_left_to_offset': 'Ostáva vyrovnať ~{kcal} kcal',
  'ideas_counted_burn':
      'Započítaných už ~{kcal} kcal z dnešných zapísaných aktivít.',
  'ideas_based_on_food':
      'Na základe ~{kcal} kcal zapísaných dnes v jedle a snackoch.',
  'ideas_food_logged_box': 'Zapísané jedlo',
  'ideas_activity_logged_box': 'Zapísaný pohyb',
  'ideas_effort_label': '{effort} záťaž',
  'ideas_long_session':
      'Dlhší orientačný ekvivalent — pokojne ho rozdeľte na kratšie bloky alebo skombinujte viac aktivít.',
  'ideas_balanced_title': 'Dnešný zapísaný pohyb spĺňa zvolený režim',
  'ideas_balanced_body':
      'Zapísaných ~{burned} kcal pohybu oproti ~{intake} kcal v jedle a snackoch.',
  'ideas_log_food_short': 'Pridať jedlo',
  'ideas_open_journal': 'Otvoriť denník',
  'ideas_mode_sheet_title': 'Režim nápadov na pohyb',
  'ideas_mode_sheet_body':
      'Vyberte, ako sa majú orientačné návrhy porovnávať so zapísaným jedlom, alebo ich vypnite.',
  'ideas_logged_snack': 'Zapísané: {type} · {duration} (~{kcal} kcal)',

  // History
  'history_title': 'História',
  'history_loading': 'Načítavam históriu...',
  'history_error_title': 'Históriu sa nepodarilo načítať',
  'history_calendar': 'Kalendár',
  'history_all_entries': 'Všetky záznamy',
  'history_search_hint':
      'Hľadať v poznámkach, náladách, jedlách, aktivitách...',
  'history_no_entries_title': 'Zatiaľ žiadne záznamy',
  'history_no_entries_body':
      'Vaše denné záznamy sa tu zobrazia v kalendári aj v chronologickom prehľade.',
  'history_no_matches_title': 'Žiadne zhody',
  'history_no_matches_body': 'Skúste iné kľúčové slovo alebo vymažte hľadanie.',
  'history_no_entry_day': 'Pre tento deň nie je žiadny záznam',
  'history_add_entry_day': 'Pridať záznam pre tento deň',
  'history_edit_entry': 'Upraviť záznam',
  'history_jump_today': 'Dnes',
  'history_prev_month': 'Predchádzajúci mesiac',
  'history_next_month': 'Nasledujúci mesiac',

  // Analytics
  'analytics_title': 'Prehľad a grafy',
  'analytics_loading': 'Počítam trendy...',
  'analytics_error_title': 'Prehľad sa nepodarilo načítať',
  'analytics_range_week': 'Týždeň',
  'analytics_range_month': 'Mesiac',
  'analytics_range_90d': '90D',
  'analytics_range_year': 'Rok',
  'analytics_prev_period': 'Predchádzajúce obdobie',
  'analytics_next_period': 'Nasledujúce obdobie',
  'analytics_days_logged': 'Zapísaných {logged} z {total} dní',
  'analytics_no_trends_title': 'Zatiaľ žiadne trendy',
  'analytics_no_trends_body':
      'Grafy sa objavia automaticky po uložení prvých záznamov. Nezapísané dni sa nikdy nepočítajú ako nula.',
  'analytics_no_period_title': 'V tomto období nie sú záznamy',
  'analytics_no_period_body':
      'Prepnite rozsah alebo sa posuňte na iné obdobie.',
  'analytics_jump_current': 'Aktuálne obdobie',
  'analytics_cat_all': 'Všetko',
  'analytics_cat_sleep': 'Spánok',
  'analytics_cat_energy': 'Pohyb a energia',
  'analytics_cat_mood': 'Nálada',
  'analytics_cat_habits': 'Návyky a telo',
  'analytics_mood_overview': 'Prehľad nálady',
  'analytics_sleep_trend': 'Trend spánku',
  'analytics_activity_trend': 'Fyzická aktivita',
  'analytics_energy_estimates': 'Odhady energie (orient.)',
  'analytics_hydration_trend': 'Trend pitného režimu',
  'analytics_weight_log': 'Záznam hmotnosti',
  'analytics_habit_consistency': 'Pravidelnosť návykov',
  'analytics_recorded_only_note': 'Priemery rátajú iba zapísané dni',

  // Settings
  'settings_title': 'Nastavenia',
  'settings_offline_banner': 'Offline denník · uložené lokálne v zariadení',
  'settings_stats_banner': '{entries} · {size} · 100 % offline',
  'settings_section_appearance': 'Vzhľad a jazyk',
  'settings_language': 'Jazyk',
  'settings_language_sub': 'Vyberte jazyk rozhrania aplikácie',
  'settings_theme': 'Téma',
  'settings_dynamic_color': 'Dynamické farby',
  'settings_dynamic_color_sub':
      'Prispôsobiť farbám tapety na Androide 12 a novšom',
  'settings_section_units': 'Jednotky',
  'settings_section_journal': 'Denník',
  'settings_manage_habits': 'Správa denných návykov',
  'settings_manage_habits_sub':
      'Pridávajte, premenujte alebo archivujte návyky',
  'settings_food_db': 'Databáza jedál a snackov',
  'settings_food_db_sub': 'Pridajte vlastné jedlá alebo upravte odhad kcal',
  'settings_section_backup': 'Dáta a zálohy',
  'settings_section_backup_sub': 'Offline export, import a SQLite zálohy',
  'settings_export_json': 'Exportovať denník (JSON)',
  'settings_export_json_sub': 'Uložiť čitateľný JSON archív',
  'settings_share_json': 'Zdieľať JSON',
  'settings_import_json': 'Importovať denník (JSON)',
  'settings_import_json_sub': 'Zlúčiť alebo nahradiť z Daylog JSON súboru',
  'settings_backup_sqlite': 'Zálohovať SQLite databázu',
  'settings_backup_sqlite_sub': 'Vytvoriť kompletnú .sqlite zálohu',
  'settings_restore_sqlite': 'Obnoviť SQLite zálohu',
  'settings_restore_sqlite_sub': 'Nahradiť lokálnu databázu zo zálohy',
  'settings_section_privacy_info': 'Súkromie a aplikácia',
  'settings_setup_guide': 'Sprievodca prvým nastavením',
  'settings_setup_guide_sub':
      'Prejsť znova jazyk, tému, jednotky, Nápady na pohyb a návyky',
  'settings_privacy_info': 'Informácie o súkromí',
  'settings_privacy_info_sub': 'Offline-first, nulové sledovanie, lokálne dáta',
  'settings_about': 'O aplikácii Daylog',
  'settings_about_sub_fallback': 'Verzia {version} · Vytvoril Denis Varga',
  'settings_about_sub_stats': 'Verzia {version} · {entries} · {size}',
  'settings_import_mode_title': 'Importovať zálohu denníka',
  'settings_import_mode_body':
      'Vyberte, ako spojiť túto zálohu s vašimi lokálnymi záznamami.',
  'settings_import_merge': 'Zlúčiť (ponechať existujúce)',
  'settings_import_replace': 'Nahradiť všetky dáta',
  'settings_restore_confirm_title': 'Obnoviť SQLite zálohu?',
  'settings_restore_confirm_body':
      'Týmto sa nahradí aktuálna lokálna databáza Daylog vybraným súborom .sqlite.',
  'settings_db_restored': 'Databáza bola úspešne obnovená',
  'settings_restore_failed': 'Obnovenie zlyhalo: {error}',

  // Privacy screen
  'privacy_title': 'Súkromie a dáta',
  'privacy_hero_title': 'Váš denník ostáva vo vašom zariadení',
  'privacy_hero_body':
      'Daylog je postavený ako offline-first. Každý záznam, poznámka, návyk aj údaj sa ukladá výlučne do lokálnej SQLite databázy v súkromnom úložisku aplikácie.',
  'privacy_no_cloud_title': 'Žiadny cloud ani účty',
  'privacy_no_cloud_body':
      'Na používanie Daylogu sa nikdy nemusíte registrovať, prihlasovať ani pripájať na internet.',
  'privacy_no_tracking_title': 'Nulová telemetria a sledovanie',
  'privacy_no_tracking_body':
      'Daylog neobsahuje žiadne analytické SDK, crash reportéry, reklamy ani profilovanie.',
  'privacy_portability_title': 'Plná prenosnosť dát',
  'privacy_portability_body':
      'Svoj denník môžete kedykoľvek exportovať do štandardného JSON súboru alebo kompletnej SQLite zálohy a kedykoľvek obnoviť.',
  'privacy_neutral_title': 'Neutrálny osobný záznam',
  'privacy_neutral_body':
      'Daylog sa vyhýba cieľom ideálnej hmotnosti, kalorickým obmedzeniam aj porovnávaniu tela. Každé pole je voliteľné.',

  // About screen
  'about_title': 'O aplikácii',
  'about_version_pill': 'Verzia {version}',
  'about_tagline':
      'Pokojný, súkromný denný denník zdravia a životného štýlu vytvorený offline-first pre Android.',
  'about_section_creator': 'Autor',
  'about_made_by': 'Vytvoril Denis Varga',
  'about_design_dev': 'Dizajn a vývoj',
  'about_visit_website': 'Otvoriť webstránku',
  'about_copy_link': 'Kopírovať odkaz',
  'about_copied_url': 'Skopírované https://denisvarga.eu',
  'about_section_version': 'Verzia a diagnostika',
  'about_app_version': 'Verzia aplikácie',
  'about_copy_version': 'Kopírovať info o verzii',
  'about_copied_version': 'Info o verzii skopírované',
  'about_local_db': 'Lokálna databáza',
  'about_checking_db': 'Kontrolujem lokálne SQLite úložisko...',
  'about_db_fallback': 'SQLite uložené v zariadení',
  'about_offline_title': 'Offline-first architektúra',
  'about_section_legal': 'Právne a súkromie',
  'about_privacy_sub': 'Žiadne účty, žiadny cloud, nulové sledovanie',
  'about_licenses': 'Open-source licencie',

  // Weight-adjusted MET & App Lock (v1.8.0)
  'weight_adjusted_badge': 'Prispôsobené poslednej váhe ({weight})',
  'settings_weight_estimates': 'Odhad spálenia podľa hmotnosti',
  'settings_weight_estimates_sub':
      'Spresniť orientačný MET výpočet pohybu podľa poslednej zapísanej váhy',
  'settings_section_security': 'Zabezpečenie',
  'settings_section_security_sub':
      'Chráňte svoj lokálny denník PIN kódom alebo biometriou',
  'settings_app_lock': 'Zamknutie aplikácie (PIN)',
  'settings_app_lock_sub':
      'Vyžadovať 4- alebo 6-miestny PIN pri otvorení Daylogu',
  'settings_biometric_lock': 'Odomknutie biometriou',
  'settings_biometric_lock_sub':
      'Použiť odtlačok prsta alebo tvár spolu s PIN-om',
  'settings_biometric_unavailable':
      'Na tomto zariadení nie je dostupná alebo nastavená biometria',
  'settings_change_pin': 'Zmeniť PIN',
  'settings_change_pin_sub': 'Nastaviť nový 4- alebo 6-miestny PIN kód',
  'settings_app_lock_scope_title':
      'Zamknutie aplikácie vs. šifrovanie databázy',
  'settings_app_lock_scope_sub':
      'App Lock je lokálna bariéra vstupu (PBKDF2-HMAC-SHA256, 100 000 iterácií + biometria). Samostatne nešifruje SQLite súbor — šifrovanie úložiska zabezpečuje systémové šifrovanie Androidu.',
  'lock_cooldown_wait':
      'Príliš veľa nesprávnych pokusov. Počkajte {seconds} s.',
  'lock_screen_title': 'Daylog je zamknutý',
  'lock_enter_pin': 'Zadajte svoj 4-miestny PIN',
  'lock_enter_pin_n': 'Zadajte svoj {digits}-miestny PIN',
  'lock_wrong_pin': 'Nesprávny PIN. Skúste to znova.',
  'lock_use_biometrics': 'Odomknúť biometriou',
  'lock_biometric_reason': 'Odomknite svoj súkromný denník Daylog',
  'lock_create_pin_title': 'Nastavte 4-miestny PIN',
  'lock_create_pin_title_n': 'Nastavte {digits}-miestny PIN',
  'lock_create_pin_sub': 'PIN sa ukladá len lokálne cez PBKDF2-HMAC-SHA256',
  'lock_confirm_pin_title': 'Potvrďte svoj PIN',
  'lock_confirm_pin_sub': 'Zadajte rovnaký 4-miestny PIN ešte raz',
  'lock_confirm_pin_sub_n': 'Zadajte rovnaký {digits}-miestny PIN ešte raz',
  'lock_pin_length_4': '4 číslice',
  'lock_pin_length_6': '6 číslic (silnejší)',
  'lock_verify_current_pin': 'Overiť aktuálny PIN',
  'lock_pin_mismatch': 'PIN kódy sa nezhodujú. Skúste znova.',
  'lock_enabled_msg': 'Zamknutie aplikácie zapnuté',
  'lock_disabled_msg': 'Zamknutie aplikácie vypnuté',
  'lock_pin_changed_msg': 'PIN kód bol zmenený',

  // Android Home Screen Widget (v1.9.0)
  'widget_water': 'Voda',
  'widget_mood': 'Nálada',
  'widget_activity': 'Pohyb',
  'widget_habits': 'Zvyky',
  'widget_log_today': 'Zapísať deň',
  'widget_private': 'Súkromné',
  'settings_section_widget': 'Widget na plochu',
  'settings_section_widget_sub':
      'Dnešný prehľad a rýchle pridanie vody priamo z plochy Androidu',
  'settings_widget_pin': 'Pridať widget na plochu',
  'settings_widget_pin_sub':
      'Umiestniť Material 3 widget Daylogu na domácu obrazovku',
  'settings_widget_pinned_msg': 'Potvrďte pridanie Daylog widgetu na plochu',
  'settings_widget_manual_hint':
      'Podržte prst na ploche Androidu, otvorte Widgety a vyberte Daylog',
  'settings_widget_hide_details': 'Skryť údaje pri zapnutom zámku',
  'settings_widget_hide_details_sub':
      'Zamaskovať denné hodnoty na widgete, keď je zapnutý PIN zámok',

  // Custom Themes, AMOLED Dark & Quick UX (v1.10.0)
  'color_theme_forest': 'Les',
  'color_theme_ocean': 'Oceán',
  'color_theme_terracotta': 'Terakota',
  'color_theme_indigo': 'Indigo',
  'color_theme_sage': 'Šalvia',
  'color_theme_amber': 'Jantár',
  'settings_color_palette': 'Farebná téma',
  'settings_color_palette_sub': 'Vyberte si ladenú Material 3 paletu',
  'settings_color_palette_monet_hint':
      'Aktívne farby tapety — ťuknutím prepnete na vlastnú paletu',
  'settings_amoled_dark': 'Čisto čierny tmavý režim',
  'settings_amoled_dark_sub': 'Pravé #000000 AMOLED pozadie v tmavom režime',
  'theme_quick_title': 'Vzhľad a téma',
  'theme_quick_sub': 'Rýchlo prepnite režim, farbu alebo AMOLED čiernu',
  'home_quick_mood_prompt': 'Ako sa dnes cítite?',
  'home_mood_logged': 'Nálada zapísaná: {mood}',

  // v2.0.0 stability, unsaved guard & backup localization
  'common_new': 'Nový',
  'common_icon': 'Ikona',
  'food_how_much': 'Koľko?',
  'journal_unsaved_title': 'Zahodiť neuložené zmeny?',
  'journal_unsaved_body':
      'Pre tento deň máte neuložené úpravy. Chcete odísť bez uloženia?',
  'journal_keep_editing': 'Pokračovať v úpravách',
  'journal_discard': 'Zahodiť',
  'journal_load_error': 'Nepodarilo sa načítať záznam: {error}',
  'journal_fix_fields': 'Pred uložením opravte zvýraznené polia.',
  'journal_need_one_detail': 'Pred uložením zadajte aspoň jeden údaj.',
  'journal_save_error': 'Nepodarilo sa uložiť záznam: {error}',
  'journal_last_recorded': 'Naposledy zapísané: {value} ({date})',
  'backup_export_ok': 'JSON úspešne exportovaný',
  'backup_export_cancelled': 'Export zrušený',
  'backup_export_failed': 'Export zlyhal: {error}',
  'backup_import_title': 'Importovať dáta Daylogu',
  'backup_import_body':
      'Nájdené: {entries} a {habits}.\n\nZlúčiť pridá nové dni a aktualizuje zhodné dátumy bez straty ostatných dní. Nahradiť všetko najskôr vymaže aktuálne dáta.',
  'backup_replace_all': 'Nahradiť všetko',
  'backup_merge': 'Zlúčiť',
  'backup_imported_msg': 'Importované: {entries}',
  'backup_import_failed': 'Import zlyhal: {error}',
  'backup_sqlite_saved': 'Záloha databázy uložená',
  'backup_cancelled': 'Záloha zrušená',
  'backup_sqlite_failed': 'Záloha databázy zlyhala: {error}',
  'backup_restore_title': 'Obnoviť zálohu databázy?',
  'backup_restore_body':
      'Týmto nahradíte aktuálnu lokálnu databázu denníka vybraným SQLite súborom. Predtým si odporúčame spraviť zálohu.',
  'backup_restore_action': 'Obnoviť',
  'backup_restore_ok': 'Databáza bola úspešne obnovená',
  'backup_restore_failed': 'Obnovenie zlyhalo: {error}',

  // Expanded Android Widget Suite (v2.1.0)
  'widget_energy_title': 'Energia a zvyky',
  'widget_intake': 'Príjem',
  'widget_burn': 'Pohyb',
  'widget_est_only': 'Len odhad',
  'settings_widget_water_title': 'Pridať widget Voda (2×2)',
  'settings_widget_water_sub':
      'Rýchly stav vody s offline tlačidlami +250 ml a +500 ml',
  'settings_widget_mood_title': 'Pridať widget Nálada (4×1)',
  'settings_widget_mood_sub':
      'Zapíšte dnešnú náladu 1 ťuknutím priamo z plochy',
  'settings_widget_energy_title': 'Pridať widget Energia a zvyky (4×2)',
  'settings_widget_energy_sub':
      'Orientačný príjem, pohyb, zvyky a skratka na Nápady',

  // Book Reading Tracker (v2.3.0)
  'journal_tab_reading': 'Čítanie',
  'analytics_cat_reading': 'Čítanie',
  'reading_title': 'Čítanie kníh',
  'reading_subtitle_empty': 'Pridajte knihy a zapisujte dnešnú stranu',
  'reading_add_book': 'Nová kniha',
  'reading_add_first_book': 'Pridať prvú knihu',
  'reading_edit_book': 'Upraviť knihu',
  'reading_delete_book': 'Odstrániť knihu',
  'reading_delete_confirm_title': 'Odstrániť knihu?',
  'reading_delete_confirm_body':
      'Odstrániť „{title}“ a všetky jej záznamy čítania z Daylogu?',
  'reading_archive_book': 'Archivovať knihu',
  'reading_unarchive_book': 'Obnoviť knihu',
  'reading_book_title_label': 'Názov knihy',
  'reading_book_title_hint': 'napr. Atómové návyky',
  'reading_total_pages_label': 'Počet strán',
  'reading_total_pages_hint': 'napr. 320',
  'reading_current_page_label': 'Aktuálna strana',
  'reading_log_page': 'Zapísať stranu',
  'reading_update_page': 'Upraviť stranu',
  'reading_page_of_total': 'str. {page} / {total}',
  'reading_pages_left': 'Zostáva {n} str.',
  'reading_finished': 'Dočítané',
  'reading_last_logged': 'Naposledy: str. {page}',
  'reading_not_started': 'Zatiaľ nezačaté',
  'reading_delta_pages': '+{n} str.',
  'reading_clear_today_log': 'Zrušiť dnešný zápis',
  'reading_empty_title': 'Zatiaľ žiadne knihy',
  'reading_empty_body':
      'Pridajte názov knihy a počet strán, potom každý deň zapíšte, na ktorej strane ste, a sledujte svoj pokrok.',
  'reading_analytics_title': 'Pokrok v čítaní',
  'reading_analytics_pages_read': 'Prečítané strany',
  'reading_analytics_books_progress': 'Sledované knihy',
  'reading_analytics_all_books': 'Všetky knihy',
  'reading_analytics_daily_pages': 'Prečítané strany za deň',
  'reading_analytics_book_curve': 'Postup po stranách',
  'reading_analytics_no_books_title': 'Zatiaľ žiadne knihy',
  'reading_analytics_no_books_body':
      'Pridajte si knihu v Denníku a tu uvidíte progres čítania aj grafy po stranách.',
  'reading_analytics_no_logs_period':
      'V tomto období zatiaľ nie sú zapísané žiadne strany.',
  'reading_analytics_in_period': '+{n} str. za obdobie',
  'reading_analytics_finished_count': '{done}/{total} dočítané',
  'reading_home_card_title': 'Práve čítam',
  'reading_log_today_cta': 'Zapísať stranu',
  'reading_show_more_books': 'Zobraziť ďalšie knihy ({n})',
  'reading_show_less_books': 'Skryť ostatné knihy',

  // Personal Daily Targets & Progress Rings (v2.12.0)
  'targets_title': 'Denné krúžky',
  'targets_period_title': 'Priemerné krúžky za obdobie',
  'targets_period_sub': 'Priemer iba zo zaznamenaných dní',
  'targets_settings_title': 'Denné ciele a krúžky',
  'targets_settings_off': 'Skryté · Voliteľné orientačné ciele sú vypnuté',
  'targets_sheet_title': 'Vlastné denné ciele',
  'targets_sheet_toggle': 'Zobrazovať denné krúžky cieľov',
  'targets_sheet_toggle_sub':
      'Zobrazí sústredné krúžky na Domove a referenčné čiary v Analytike.',
  'targets_hydration_label': 'Cieľ pitného režimu',
  'targets_sleep_label': 'Cieľ spánku',
  'targets_activity_label': 'Cieľ pohybu',
  'targets_reset_defaults': 'Obnoviť predvolené',
  'targets_neutral_note':
      'Voliteľné orientačné ciele len pre teba — bez hodnotenia, tlaku a povinnosti.',
  'targets_rings_closed': '{closed}/3',
  'targets_rings_label': 'splnené',
  'targets_chart_line': 'Cieľ {value}',
  'targets_customize': 'Upraviť ciele',

  // Expanded Appearance & Organized More Hub & Setup Goals (v2.13.0)
  'color_theme_rose': 'Ružová',
  'color_theme_slate': 'Bridlica',
  'appearance_corner_style': 'Zaoblenie rohov',
  'appearance_corner_style_sub': 'Upraví tvar kariet, sekcií a vstupných polí',
  'appearance_corner_soft': 'Mäkké',
  'appearance_corner_balanced': 'Vyvážené',
  'appearance_corner_crisp': 'Ostré',
  'appearance_text_size': 'Veľkosť písma',
  'appearance_text_size_sub': 'Prispôsobí veľkosť textu v celej aplikácii',
  'appearance_text_small': 'Malé',
  'appearance_text_default': 'Stredné',
  'appearance_text_large': 'Väčšie',
  'appearance_text_xl': 'XL',
  'appearance_density': 'Hustota rozloženia',
  'appearance_density_sub': 'Vzdušnejšie rozostupy alebo kompaktnejšie zoznamy',
  'appearance_density_airy': 'Vzdušné',
  'appearance_density_compact': 'Kompaktné',
  'appearance_high_contrast': 'Výraznejšie orámovanie',
  'appearance_high_contrast_sub':
      'Zvýrazní jemné okraje okolo kariet a skupín pre lepšiu prehľadnosť',
  'more_quick_tools': 'Nástroje a sledovanie',
  'more_catalogs_section': 'Katalógy a sprievodca',
  'more_hero_offline_badge': '100 % offline',
  'more_hero_lock_on': 'PIN zámok zapnutý',
  'more_setup_replay_sub': 'Znova spustiť výber jazyka, témy, cieľov a návykov',
  'setup_goals_title': 'Nastav si denné krúžky',
  'setup_goals_body':
      'Voliteľné orientačné ciele pre vodu, spánok a pohyb. Kedykoľvek ich môžeš zmeniť alebo skryť.',

  // Expressive Sliders for Hydration & Body Measurements (v2.4.0)
  'journal_water_not_logged': 'Voda ešte nie je zapísaná',
  'journal_log_water': 'Zapísať vodu',
  'journal_tap_exact_value': 'Ťuknite na číslo pre presný zápis',
  'journal_body_last_summary': 'Naposledy: {summary}',
  'journal_body_previous_value': 'Z {date} ({value}) · potiahnite pre zápis',
  'journal_slider_hint_optional': 'Potiahnite alebo ťuknite pre zápis',
  'journal_use_value': 'Zapísať {value}',

  // Simplified 4-tab Navigation & More Menu (v2.7.0)
  'nav_more': 'Viac',
  'nav_add_journal': 'Pridať do denníka',
  'more_section_explore': 'Prehľad a návrhy',
  'more_section_manage': 'Katalógy a vzhľad',
  'more_section_app': 'Aplikácia a nastavenia',
  'more_history_sub': 'Kalendár a vyhľadávanie záznamov',
  'more_ideas_sub': 'Neutrálne nápady na pohyb dnes',
  'more_settings_sub': 'Jazyk, jednotky, zámok, widgety a záloha',

  // Optional Profile (Name & Gender) (v2.8.0)
  'setup_profile_title': 'O vás (voliteľné)',
  'setup_profile_sub':
      'Uložené iba vo vašom zariadení · kedykoľvek upraviteľné',
  'profile_name_label': 'Vaše meno',
  'profile_name_hint': 'Voliteľné · pre osobný pozdrav na Domove',
  'profile_gender_label': 'Pohlavie',
  'gender_prefer_not_to_say': 'Nechcem uviesť',
  'gender_female': 'Žena',
  'gender_male': 'Muž',
  'gender_other': 'Iné',
  'settings_profile': 'Profil (meno a pohlavie)',

  // Medications, Supplements & Offline Pre-Dose Reminders (v2.9.0)
  'more_med_sub': 'Rozvrh, dočasné kúry a offline pripomienky',
  'journal_tab_meds': 'Lieky',
  'med_title': 'Lieky a doplnky',
  'med_loading': 'Načítavam rozvrh...',
  'med_empty_title': 'Zatiaľ bez liekov či doplnkov',
  'med_empty_body':
      'Pridajte si denné vitamíny, pravidelné tabletky alebo dočasnú kúru (napr. antibiotiká na týždeň pri chorobe) s offline pripomienkou pred dávkou.',
  'med_add_title': 'Pridať liek alebo doplnok',
  'med_edit_title': 'Upraviť liek alebo doplnok',
  'med_delete_title': 'Odstrániť položku?',
  'med_delete_body':
      'Odstrániť „{name}“ a zrušiť jej offline pripomienky? Staršie záznamy v denníku ostanú zachované.',
  'med_name_label': 'Názov',
  'med_name_hint': 'napr. Vitamín D, Magnézium, Antibiotiká',
  'med_name_required': 'Zadajte názov',
  'med_dosage_label': 'Dávka (voliteľné)',
  'med_dosage_hint': 'napr. 500 mg · 1 tbl.',
  'med_note_label': 'Poznámka (voliteľné)',
  'med_note_hint': 'napr. Užiť s jedlom',
  'med_times_label': 'Časy počas dňa',
  'med_add_custom_time': 'Vlastný čas',
  'med_time_morning': 'Ráno',
  'med_time_noon': 'Na obed',
  'med_time_evening': 'Večer',
  'med_time_bedtime': 'Pred spaním',
  'med_days_label': 'Dni v týždni',
  'med_every_day': 'Každý deň',
  'med_temporary_title': 'Dočasné užívanie',
  'med_temporary_sub':
      'Krátkodobá kúra (napr. choroba alebo antibiotiká na týždeň) — po koncovom dátume sa sama ukončí',
  'med_duration_days': '{days} dní',
  'med_start_date': 'Od',
  'med_end_date': 'Do',
  'med_reminder_title': 'Offline pripomienka',
  'med_reminder_at_time': 'Upozorniť presne v čase dávky',
  'med_reminder_before': 'Upozorniť {min} min pred dávkou',
  'med_reminder_off_sub': 'Bez upozornenia — iba ručné odškrtnutie',
  'med_lead_exact': 'V čase',
  'med_lead_min_short': '-{min} min',
  'med_notif_channel_name': 'Lieky a doplnky',
  'med_notif_channel_desc':
      'Offline pripomienky pred naplánovanými liekmi a doplnkami',
  'med_notif_body_lead': 'O {min} min ({time})',
  'med_notif_body_now': 'Naplánované na {time}',
  'med_notif_perm_title': 'Povoľte upozornenia pre pripomienky',
  'med_notif_perm_body':
      'Povoľte notifikácie, aby vás Daylog vedel offline upozorniť pred každou dávkou.',
  'med_notif_perm_allow': 'Povoliť',
  'med_today_schedule': 'Dnešný rozvrh',
  'med_none_today': 'Na tento deň nie je nič naplánované',
  'med_today_progress': '{done}/{total} dnes užité',
  'med_section_temporary': 'Aktívne dočasné kúry',
  'med_section_regular': 'Pravidelný rozvrh',
  'med_section_completed': 'Ukončené kúry',
  'med_course_day_of': '{day}. deň z {total}',
  'med_ended_on': 'Ukončené {date}',
  'med_journal_empty_hint':
      'Na tento deň nemáte naplánované žiadne lieky ani doplnky. Ťuknite na Pridať pre vytvorenie rozvrhu alebo dočasnej kúry.',
  'med_disclaimer':
      'Iba osobný offline organizér — nie je to lekárska rada. Dávkovanie a čas užívania vždy dodržiavajte podľa pokynov lekára alebo lekárnika.',

  // BMI informational calculation (v2.10.0)
  'bmi_title': 'BMI (index telesnej hmotnosti)',
  'bmi_formula_label': 'Vypočítané z váhy a výšky',
  'bmi_analytics_sub': 'Posledný záznam: {weight} · {height}',
  'bmi_adults_only_badge': 'Iba pre dospelých · orientačne',
  'bmi_cat_underweight': 'Podváha',
  'bmi_cat_normal': 'Normálna hmotnosť',
  'bmi_cat_overweight': 'Nadváha',
  'bmi_cat_obesity_1': 'Obezita I. stupňa',
  'bmi_cat_obesity_2': 'Obezita II. stupňa',
  'bmi_cat_obesity_3': 'Obezita III. stupňa',
  'bmi_disclaimer':
      'Orientačná kategória platná iba pre dospelých — nie je presná a nie je to lekárska informácia ani rada. Neplatí pre deti/tínedžerov a nezohľadňuje svalovú hmotu, stavbu tela ani celkové zdravie.',

  // Steps (Hardware Pedometer)
  'steps_title': 'Kroky',
  'steps_unit': 'krokov',
  'steps_today_label': 'Dnešné kroky',
  'steps_sync_now': 'Synchronizovať kroky',
  'steps_synced_msg': 'Kroky uložené do dnešného dňa',
  'steps_more_sub': 'Automatický krokomer z mobilu',
  'steps_more_active_sub': '{steps} / {goal} dnes · Senzor mobilu',
  'steps_phone_only_title': 'Kroky sa počítajú iba s mobilom',
  'steps_phone_only_warning':
      'Kroky sa započítavajú len vtedy, keď máš telefón pri sebe. Kroky bez mobilu (napr. so smart hodinkami alebo keď mobil necháš na stole) sa nezapočítavajú.',
  'steps_auto_saved_note':
      'Automaticky sa ukladajú do záznamu každého dňa — 100 % offline v zariadení.',
  'steps_journal_auto_note': 'Automaticky z mobilu · Ťukni pre detaily',
  'steps_controls_section': 'Automatické počítanie',
  'steps_auto_toggle_title': 'Počítať kroky automaticky',
  'steps_auto_toggle_sub':
      'Využíva vstavaný krokomer telefónu a automaticky ukladá každý deň',
  'steps_grant_permission': 'Povoliť senzor pohybu',
  'steps_open_settings': 'Nastavenia appky',
  'steps_daily_goal_label': 'Denný cieľ krokov (voliteľný)',
  'steps_status_active': 'Aktívne',
  'steps_status_paused': 'Pozastavené',
  'steps_status_permission': 'Chýba povolenie',
  'steps_status_no_sensor': 'Bez senzora krokov',
  'steps_tracking_enabled_msg': 'Automatické počítanie krokov zapnuté',
  'steps_tracking_paused_msg': 'Automatické počítanie krokov pozastavené',
  'steps_permission_denied_msg':
      'Na počítanie krokov je potrebné povolenie rozpoznávania aktivity',
  'steps_sensor_unavailable_msg':
      'Toto zariadenie nemá hardvérový senzor krokomera',
  'steps_7d_avg_chip': '7d priemer: {avg}',
  'steps_last_7_days': 'Posledných 7 dní',
  'steps_chart_honest_note':
      'Zobrazujú sa len dni so zaznamenanými krokmi — chýbajúce dni sa nevymýšľajú.',
  'steps_history_section': 'História denných krokov',
  'steps_history_empty':
      'Zapni automatické počítanie krokov vyššie a prejdi sa s mobilom, aby sa začali ukladať denné záznamy.',

  // Screen Time (Offline Android UsageStatsManager)
  'st_title': 'Čas pred obrazovkou',
  'st_today_label': 'Dnešný čas na mobile',
  'st_ring_subtitle': 'dnes',
  'st_sync_now': 'Obnoviť čas pred obrazovkou',
  'st_synced_msg': 'Čas pred obrazovkou uložený do denníka',
  'st_more_sub': 'Offline používanie mobilu a top appky',
  'st_more_active_sub': '{dur} dnes · Prístup k používaniu',
  'st_info_title': '100 % offline dáta z telefónu',
  'st_info_body':
      'Číta lokálne systémové dáta Androidu (rovnaký zdroj ako Digitálna rovnováha) čisto v zariadení bez internetu. Hodnoty sa môžu o pár minút líšiť od Digitálnej rovnováhy.',
  'st_auto_saved_note':
      'Automaticky sa ukladá do záznamu každého dňa — nikam sa neodosiela.',
  'st_journal_auto_note': 'Automaticky zo systému Android · Ťukni pre detaily',
  'st_controls_section': 'Automatická synchronizácia a cieľ',
  'st_auto_toggle_title': 'Synchronizovať čas automaticky',
  'st_auto_toggle_sub':
      'Automaticky ukladá denný čas pred obrazovkou do tvojho denníka',
  'st_permission_guide':
      'Android vyžaduje ručné povolenie Prístup k údajom o používaní: ťukni nižšie, vyber Daylog a zapni prístup.',
  'st_open_usage_settings': 'Otvoriť nastavenia prístupu',
  'st_daily_ref_label': 'Denný orientačný limit (voliteľný)',
  'st_status_active': 'Aktívne',
  'st_status_paused': 'Pozastavené',
  'st_status_permission': 'Chýba prístup',
  'st_tracking_enabled_msg': 'Automatická synchronizácia času zapnutá',
  'st_tracking_paused_msg': 'Automatická synchronizácia času pozastavená',
  'st_permission_needed_msg':
      'Povoľ Daylogu Prístup k údajom o používaní v nastaveniach',
  'st_wakeups_chip': '{count} prebudení',
  'st_night_chip': 'Noc (22–05): {dur}',
  'st_7d_avg_chip': '7d priemer: {avg}',
  'st_top_apps_section': 'Najpoužívanejšie appky dnes',
  'st_last_7_days': 'Posledných 7 dní',
  'st_chart_honest_note':
      'Zobrazujú sa len dni so zaznamenaným časom — chýbajúce dni sa nevymýšľajú.',
  'st_history_section': 'História času pred obrazovkou',
  'st_history_empty':
      'Zapni synchronizáciu vyššie a povoľ Prístup k údajom o používaní v nastaveniach Androidu.',

  // Setup Step 7: Permissions Hub
  'setup_permissions_title': 'Voliteľné povolenia',
  'setup_permissions_sub': 'Aby fungovali pripomienky, kroky aj čas na mobile',
  'setup_permissions_offline_note':
      'Všetko ostáva 100 % offline v telefóne (Daylog nemá žiadne povolenie na internet). Ktorékoľvek povolenie môžeš preskočiť a zapnúť neskôr.',
  'setup_permissions_allow_all': 'Povoliť všetko naraz',
  'setup_perm_notif_title': 'Upozornenia',
  'setup_perm_notif_sub': 'Na offline pripomienky liekov a doplnkov',
  'setup_perm_steps_title': 'Senzor pohybu (kroky)',
  'setup_perm_steps_sub': 'Automaticky počíta denné kroky s mobilom',
  'setup_perm_st_title': 'Prístup k používaniu (Screen Time)',
  'setup_perm_st_sub': 'Lokálne číta denný čas pred obrazovkou a top appky',
  'setup_perm_allow': 'Povoliť',
  'setup_perm_open_settings': 'Nastavenia',
  'setup_perm_granted': 'Povolené',
  'setup_permissions_optional_footer':
      'Všetky povolenia sú dobrovoľné — kedykoľvek môžeš kliknúť na Začať používať Daylog.',

  // Android Quick Settings Tiles (Control Center)
  'settings_section_qs': 'Rýchle dlaždice (Control Center)',
  'settings_section_qs_sub':
      'Pridaj si tlačidlá Daylog priamo do hornej lišty vedľa Wi-Fi a Bluetooth',
  'settings_qs_add_water': 'Dlaždica + Voda',
  'settings_qs_add_water_sub':
      'Okamžite pripočíta +250 ml offline bez otvorenia appky',
  'settings_qs_less_water': 'Dlaždica − Voda',
  'settings_qs_less_water_sub':
      'Okamžite odpočíta −250 ml offline bez otvorenia appky',
  'settings_qs_add_sleep': 'Dlaždica Pridať spánok',
  'settings_qs_add_sleep_sub': 'Ukáže dnešný spánok a otvorí rýchly zápis',
  'settings_qs_quick_log': 'Dlaždica Denník dňa',
  'settings_qs_quick_log_sub': 'Otvorí dnešný denník jedným ťuknutím z lišty',
  'settings_qs_steps': 'Dlaždica Kroky',
  'settings_qs_steps_sub': 'Ukáže dnešné kroky a otvorí stránku Kroky',
  'settings_qs_added_msg': 'Dlaždica bola pridaná do rýchlych nastavení',
  'settings_qs_manual_hint':
      'Stiahni hornú lištu Androidu, ťukni na Upraviť (ceruzka) a pretiahni dlaždice Daylog nahor.',

  // Customizable Dashboard
  'common_reset': 'Obnoviť',
  'targets_goal_prefix': 'Cieľ',
  'dashboard_customize_title': 'Prispôsobiť prehľad',
  'dashboard_customize_subtitle':
      'Vyber si, ktoré štatistiky a sekcie chceš vidieť na úvode, a presuň ich do vlastného poradia.',
  'dashboard_customize_action': 'Prispôsobiť prehľad',
  'dashboard_customize_settings_sub':
      '{sections} z {total} sekcií · {stats} štatistík',
  'dashboard_presets_title': 'Rýchle rozloženia',
  'dashboard_preset_balanced': 'Všetko',
  'dashboard_preset_minimal': 'Minimalistický',
  'dashboard_preset_active': 'Pohyb',
  'dashboard_preset_wellness': 'Pohoda',
  'dashboard_stats_picker_title': 'Dnešné štatistiky',
  'dashboard_stats_picker_sub':
      'Vyber si metriky, ktoré sa zobrazia v mriežke dnešných štatistík.',
  'dashboard_stats_hidden_hint':
      'Zapni sekciu „Dnešné štatistiky“ nižšie, aby sa tieto dlaždice zobrazili na úvode.',
  'dashboard_sections_title': 'Sekcie na úvode a poradie',
  'dashboard_sections_sub':
      'Zapínaj alebo vypínaj sekcie a ťahaním úchytu zmeň ich poradie.',
  'dashboard_all_hidden_title': 'Úvodná obrazovka je čistá',
  'dashboard_all_hidden_body':
      'Všetky sekcie prehľadu sú momentálne skryté. Kedykoľvek si zapni tie, ktoré chceš vidieť.',
  'dashboard_stat_mood': 'Nálada',
  'dashboard_stat_sleep': 'Spánok',
  'dashboard_stat_water': 'Voda',
  'dashboard_stat_energy': 'Energia',
  'dashboard_stat_activity': 'Aktivita',
  'dashboard_stat_habits': 'Návyky',
  'dashboard_stat_weight': 'Hmotnosť',
  'dashboard_stat_steps': 'Kroky',
  'dashboard_stat_screen_time': 'Čas obrazovky',
  'dashboard_sec_today_summary': 'Dnešný prehľad',
  'dashboard_sec_today_summary_sub':
      'Pokrok dnešného dňa a tlačidlo na otvorenie denníka',
  'dashboard_sec_quick_actions': 'Rýchle akcie',
  'dashboard_sec_quick_actions_sub':
      'Jedným ťuknutím + voda, + jedlo a + aktivita',
  'dashboard_sec_daily_rings': 'Denné kruhy cieľov',
  'dashboard_sec_daily_rings_sub':
      'Sústredné kruhy pre vodu, spánok a aktivitu',
  'dashboard_sec_quick_mood': 'Rýchly zápis nálady',
  'dashboard_sec_quick_mood_sub':
      '5 ikon na rýchly zápis nálady, ak dnes ešte chýba',
  'dashboard_sec_today_stats': 'Dnešné štatistiky',
  'dashboard_sec_today_stats_sub': 'Mriežka tvojich vybraných dnešných metrík',
  'dashboard_sec_steps': 'Pásik krokov',
  'dashboard_sec_steps_sub': 'Živý počet dnešných krokov a plnenie cieľa',
  'dashboard_sec_screen_time': 'Čas pred obrazovkou',
  'dashboard_sec_screen_time_sub':
      'Lokálny čas používania mobilu oproti dennému cieľu',
  'dashboard_sec_medications': 'Dnešné lieky',
  'dashboard_sec_medications_sub':
      'Naplánované dávky s odškrtnutím jedným ťuknutím',
  'dashboard_sec_reading': 'Práve čítam',
  'dashboard_sec_reading_sub': 'Aktívne knihy a ukazovatele pokroku čítania',
  'dashboard_sec_weekly_rhythm': '7-dňový rytmus',
  'dashboard_sec_weekly_rhythm_sub':
      'Týždenný pásik s priemerným spánkom a pohybom',
  'dashboard_sec_highlights': 'Zaujímavosti (30 dní)',
  'dashboard_sec_highlights_sub':
      'Najdlhší spánok, najčastejšia nálada a počet záznamov',
  'dashboard_sec_recent_entries': 'Posledné záznamy',
  'dashboard_sec_recent_entries_sub': 'Rýchly zoznam posledných dní v denníku',
  'dashboard_reset_done': 'Rozloženie prehľadu bolo obnovené na predvolené',
  'dashboard_stat_last_recorded': 'Naposledy ({date})',
  'dashboard_stat_caffeine': 'Kofeín',

  // Caffeine & Day Tags
  'caff_section_title': 'Kofeín',
  'caff_section_empty': 'Voliteľné · ťuknutím zapíšeš nápoj aj s časom',
  'caff_summary_sub': '~{mg} mg · {count}× · posledný {time}',
  'caff_custom_btn': 'Vlastný',
  'caff_late_note':
      'Obsahuje kofeín o 14:00 alebo neskôr — neutrálne porovnané so spánkom v Analytike.',
  'caff_estimate_note':
      'Hodnoty kofeínu v mg sú orientačné odhady, nejde o medicínske poradenstvo.',
  'caff_editor_add_title': 'Zapísať kofeínový nápoj',
  'caff_editor_edit_title': 'Upraviť kofeínový nápoj',
  'caff_mg_label': 'Orientačne kofeín',
  'caff_note_label': 'Poznámka (voliteľná)',
  'caff_drink_espresso': 'Espresso',
  'caff_drink_coffee': 'Káva',
  'caff_drink_latte': 'Latte',
  'caff_drink_tea': 'Čaj',
  'caff_drink_matcha': 'Matcha',
  'caff_drink_energy': 'Energeťák',
  'caff_drink_cola': 'Cola',
  'caff_drink_custom': 'Vlastný',
  'tags_section_title': 'Pocity a štítky dňa',
  'tags_section_empty': 'Voliteľné · príznaky, energia alebo kontext dňa',
  'tags_selected_count': 'Vybrané: {count}',
  'tags_custom_btn': 'Vlastný',
  'tags_add_custom_title': 'Pridať vlastný štítok',
  'tags_add_custom_hint': 'napr. Alergia, Skúška, Hlboká práca',
  'tag_headache': 'Bolesť hlavy',
  'tag_fatigue': 'Únava',
  'tag_soreness': 'Svalovka',
  'tag_illness': 'Prechladnutie',
  'tag_digestion': 'Trávenie',
  'tag_stressed': 'Stres',
  'tag_focused': 'Skvelý fokus',
  'tag_energized': 'Veľa energie',
  'tag_calm': 'Pokoj',
  'tag_social': 'Spoločnosť',
  'tag_travel': 'Cestovanie',
  'tag_outdoors': 'Vonku',
  'analytics_caff_tags_title': 'Kofeín a štítky dňa',
  'analytics_caff_avg': 'Priemer v zapísané dni',
  'analytics_caff_late_days': 'Dni s neskorým kofeínom',
  'analytics_caff_sleep_compare': 'Priemerný spánok vs. kofeín po 14:00',
  'analytics_caff_sleep_late': 'S neskorým kofeínom',
  'analytics_caff_sleep_other': 'Ostatné dni',
  'analytics_tags_top_title': 'Najčastejšie štítky dňa',

  // Smart Log (Offline Natural-Language Quick Log)
  'smart_log_title': 'Smart Log',
  'smart_log_offline_badge': '100 % offline',
  'smart_log_subtitle':
      'Napíš alebo nadiktuj vetu — spracuje sa lokálne v mobile',
  'smart_log_home_prompt': 'Napíš, čo si dnes robil… (voda, spánok, káva)',
  'smart_log_hint':
      'napr. Spal som 7,5h, vypil 2l vody, 2 espressa o 9:00 a 14:30, behal 30 min, skvelá nálada',
  'smart_log_examples_label': 'Vyskúšaj rýchly príklad:',
  'smart_log_example_1':
      'Spal som 7,5h, vypil 2l vody, espresso o 9:00, dobrá nálada',
  'smart_log_example_2':
      'Behal som 35 min, zjedol 2 jablká, 10500 krokov, skvelý fokus, vonku',
  'smart_log_example_3':
      '2 poháre vody, matcha o 14:30, váha 78,4 kg, bolí ma hlava',
  'smart_log_nothing_detected':
      'Píš ďalej — spomeň vodu, spánok, kávu, pohyb s časom, jedlo, náladu, váhu, kroky alebo pocity.',
  'smart_log_detected_header': 'Rozpoznané ({count})',
  'smart_log_tap_toggle_hint': 'Ťuknutím položku odškrtneš',
  'smart_log_attach_note': 'Priložiť tento text aj do poznámok dňa',
  'smart_log_apply_btn': 'Zapísať do dňa',
  'smart_log_apply_count': 'Zapísať ({count})',
  'smart_log_saved_msg': 'Smart Log bol zapísaný do denníka',
  'smart_log_settings_title': 'Smart Log (rýchly zápis vetou)',
  'smart_log_settings_sub':
      'Voliteľný offline zápis vetou na Úvode a v Denníku',

  // Optical Camera Pulse Check (PPG)
  'pulse_title': 'Meranie pulzu',
  'pulse_more_sub': 'Offline optický odhad tepu cez kameru',
  'pulse_non_medical_note':
      'Orientačné 100 % offline optické meranie cez zadnú kameru a blesk. Nie je to medicínsky prístroj ani náhrada pulzného oxymetra — žiadne fotky sa neukladajú ani nikam neposielajú.',
  'pulse_status_ready': 'Pripravené — ťukni Štart a prilož prst na kameru',
  'pulse_status_place_finger':
      'Jemne zakry zadnú kameru aj blesk bruškom prsta',
  'pulse_status_calibrating': 'Kalibrujem svetlo kamery…',
  'pulse_status_good_signal': 'Stabilný pulz — drž prst pokojne',
  'pulse_status_hold_still': 'Čítam signál — nechaj prst uvoľnený',
  'pulse_status_complete': 'Meranie dokončené',
  'pulse_start_btn': 'Spustiť 15s meranie pulzu',
  'pulse_stop_btn': 'Zastaviť meranie',
  'pulse_measure_again': 'Zmerať znova',
  'pulse_save_today_btn': 'Uložiť {bpm} BPM na dnes',
  'pulse_saved_btn': 'Uložené do dnešného záznamu',
  'pulse_saved_msg': 'Uložených {bpm} BPM do dnešného záznamu',
  'pulse_manual_btn': 'Zadať BPM ručne',
  'pulse_manual_title': 'Ručné zadanie pulzu',
  'pulse_manual_sub':
      'Voliteľný orientačný pokojový pulz (napr. z hodiniek alebo tlakomera).',
  'pulse_bpm_label': 'Tepová frekvencia',
  'pulse_invalid_range': 'Zadaj celé číslo medzi 35 a 220 BPM',
  'pulse_no_camera':
      'Na zariadení sa nenašla zadná kamera. Pulz môžeš zadať aj ručne.',
  'pulse_perm_denied':
      'Povolenie kamery slúži len na čítanie lokálnych zmien svetla na prste (žiadne fotky sa neukladajú).',
  'pulse_camera_error':
      'Nepodarilo sa spustiť kameru. Skontroluj, či ju nepoužíva iná aplikácia, a skús to znova.',
  'pulse_timeout':
      'Meranie sa automaticky vyplo kvôli ochrane blesku. Skús to znova s pokojným prstom.',
  'pulse_no_flash_hint':
      'Zariadenie nehlási zadný blesk — prilož prst na dobrom svetle alebo zadaj BPM ručne.',
  'pulse_tips_title': 'Tipy pre presnejšie meranie',
  'pulse_tip_1':
      'Pred meraním pokojového tepu si na chvíľu sadni a ~1 minútu oddýchni.',
  'pulse_tip_2':
      'Jemne polož bruško prsta na zadný objektív aj LED blesk — príliš silný tlak brzdí prietok krvi.',
  'pulse_tip_3':
      'Drž ruku 15 sekúnd v pokoji, kým Daylog lokálne vyfiltruje živú PPG krivku.',
  'pulse_recent_title': 'Posledné zapísané merania',
  'pulse_recent_empty':
      'Zatiaľ nemáš uložený žiadny pulz. Zmeraj ho vyššie cez kameru alebo zadaj hodnotu ručne.',
  'pulse_mode_camera': 'Kamera PPG',
  'pulse_mode_bluetooth': 'Bluetooth HR',
  'pulse_ble_note':
      'Pripoj sa priamo offline na hodinky alebo hrudný pás so štandardným Bluetooth LE Heart Rate (0x180D) — napr. Huawei hodinky („Zdieľať srdcový tep“), Garmin, Polar či Wahoo. Nulový internet.',
  'pulse_ble_ready': 'Pripravené — zapni na hodinkách zdieľanie tepu a hľadaj',
  'pulse_ble_scanning': 'Hľadám Bluetooth HR zariadenia…',
  'pulse_ble_connecting': 'Pripájam sa na hodinky…',
  'pulse_ble_connected_to': 'Naživo z {device}',
  'pulse_ble_scan_btn': 'Hľadať HR zariadenia',
  'pulse_ble_stop_scan': 'Zastaviť hľadanie',
  'pulse_ble_connect_btn': 'Pripojiť',
  'pulse_ble_disconnect': 'Odpojiť hodinky',
  'pulse_ble_devices_title': 'Blízke a spárované zariadenia',
  'pulse_ble_hr_badge': 'Vysiela srdcový tep (0x180D)',
  'pulse_ble_paired_badge': 'Spárované Bluetooth zariadenie',
  'pulse_ble_no_contact': 'Skontroluj upevnenie hodiniek (slabý kontakt)',
  'pulse_ble_min': 'Min',
  'pulse_ble_avg': 'Priemer',
  'pulse_ble_max': 'Max',
  'pulse_ble_open_bt': 'Otvoriť nastavenia Bluetooth',
  'pulse_ble_unsupported':
      'Bluetooth Low Energy nie je na tomto zariadení podporované.',
  'pulse_ble_bt_off':
      'Bluetooth je vypnutý. Zapni ho, aby si mohol pripojiť hodinky alebo pás.',
  'pulse_ble_perm_denied':
      'Na vyhľadanie a pripojenie hodiniek je potrebné povolenie Bluetooth (bez polohy na Androide 12+).',
  'pulse_ble_no_hr_service':
      'Toto zariadenie momentálne nevysiela BLE tep (0x180D). Zapni na hodinkách „Zdieľať srdcový tep“ (Heart Rate Broadcast) a skús to znova.',
  'pulse_ble_connect_error':
      'Nepodarilo sa pripojiť k Bluetooth zariadeniu. Maj hodinky blízko a skús to znova.',
  'pulse_ble_tips_title': 'Ako pripojiť Huawei / Garmin / Polar',
  'pulse_ble_tip_1':
      'Na Huawei hodinkách zapni Zdieľanie srdcového tepu pre aplikácie tretích strán (Heart Rate Broadcast).',
  'pulse_ble_tip_2':
      'Ťukni na „Hľadať HR zariadenia“ — hodinky vysielajúce 0x180D sa zobrazia hore spolu so spárovanými hodinkami.',
  'pulse_ble_tip_3':
      'Ťukni Pripojiť — tep uvidíš naživo každú sekundu a jedným ťuknutím ho uložíš do dnešného dňa.',
  'journal_auto_badge': 'Auto',
  'journal_steps_tap_add': 'Ťukni pre ručné zadanie krokov',
  'journal_steps_edit_title': 'Denné kroky',
  'journal_pulse_tap_add':
      'Ťukni pre zadanie BPM alebo zmeraj kamerou / hodinkami',
  'journal_pulse_measure_short': 'Zmerať',
  'journal_st_tap_add': 'Ťukni pre ručné zadanie času pred obrazovkou',
  'journal_st_edit_title': 'Čas pred obrazovkou',
  'journal_hours_label': 'Hodiny',
  'journal_minutes_label': 'Minúty',

  // Weight & BMI trend goal (optional, neutral, offline)
  'weight_goal_notif_channel_name': 'Súhrn trendu váhy a BMI',
  'weight_goal_notif_channel_desc':
      'Voliteľný offline denný súhrn tvojho osobného cieľa váhy alebo BMI',
  'weight_goal_notif_title': 'Daylog súhrn trendu',
  'weight_goal_missing_height':
      'Pridaj meranie výšky, aby sa dala vypočítať cieľová váha pre tvoje BMI.',
  'weight_goal_no_weight_data':
      'Zadaj váhu v Dennom zápise a zobrazí sa ti odhad tvojho trendu.',
  'weight_goal_reached_summary':
      'Tvoja posledná zapísaná váha je už priamo v okolí tvojho cieľa {target}.',
  'weight_goal_insufficient_summary':
      'Na odhad tempa treba aspoň {required} zapísané váženia za posledných 30 dní (zapísané {count}/{required}).',
  'weight_goal_on_track_summary':
      'Pri tvojom nedávnom tempe sa k cieľu {target} dostaneš cca o {days} dní (~{date}).',
  'weight_goal_not_trending_summary':
      'Nedávny trend stagnuje alebo ide iným smerom než cieľ {target}, preto sa teraz nedá odhadnúť termín dosiahnutia.',
  'weight_goal_notif_unlogged':
      'Zadaj dnešnú váhu v Daylogu a pozri si aktualizovaný súhrn trendu.',
  'weight_goal_notif_unlogged_height':
      'Zadaj váhu a výšku v Daylogu pre zobrazenie súhrnu BMI trendu.',
  'weight_goal_journal_title': 'Súhrn trendu',
  'weight_goal_card_title': 'Cieľ váhy / BMI',
  'weight_goal_target_chip': 'Cieľ: {target}',
  'weight_goal_edit_action': 'Upraviť cieľ',
  'weight_goal_remaining_pill': 'Rozdiel {delta}',
  'weight_goal_pace_pill': '{pace} / týž.',
  'weight_goal_eta_pill': '~{date}',
  'weight_goal_height_used': 'Výška {height}',
  'weight_goal_disclaimer':
      'Orientačný matematický trend len z tvojich zapísaných dní — nejde o lekársku radu.',
  'weight_goal_notify_badge': 'Súhrn o {time}',
  'weight_goal_prompt_title': 'Osobný cieľ váhy alebo BMI',
  'weight_goal_prompt_sub':
      'Zobrazí prerušovanú cieľovú čiaru v grafe a orientačný odhad tempa.',
  'weight_goal_set_action': 'Nastaviť',
  'weight_goal_sheet_title': 'Cieľ váhy / BMI',
  'weight_goal_sheet_sub':
      '100 % voliteľné a offline. Počíta orientačné tempo z tvojich reálnych vážení.',
  'weight_goal_enable_label': 'Zapnúť osobný cieľ',
  'weight_goal_enable_sub':
      'Zobraziť prerušovanú čiaru v Analytike a súhrn po zadaní váhy',
  'weight_goal_mode_weight': 'Cieľová váha',
  'weight_goal_mode_bmi': 'Cieľové BMI',
  'weight_goal_weight_input_label': 'Cieľová váha ({unit})',
  'weight_goal_bmi_input_label': 'Cieľové BMI (dospelí)',
  'weight_goal_bmi_preview': 'Zodpovedá cca {weight} pri výške {height}',
  'weight_goal_bmi_range_hint': 'Orientačný rozsah pre dospelých: 18,5 – 40,0',
  'weight_goal_invalid_weight':
      'Zadaj platnú váhu medzi 30 kg a 250 kg (66 – 551 lb).',
  'weight_goal_invalid_bmi': 'Zadaj BMI pre dospelých medzi 18,5 a 40,0.',
  'weight_goal_notify_title': 'Denná offline notifikácia súhrnu',
  'weight_goal_notify_sub':
      'V zvolenom čase pošle aktuálny odhad trendu (alebo pokojné pripomenutie zapísať váhu)',
  'weight_goal_notify_time_label': 'Čas notifikácie',
  'weight_goal_notif_permission_denied':
      'Povolenie pre notifikácie nebolo udelené. Môžeš ho zapnúť v nastaveniach Androidu.',
  'weight_goal_saved_msg': 'Cieľ váhy / BMI bol uložený',
  'weight_goal_settings_title': 'Cieľ váhy / BMI',
  'weight_goal_settings_off': 'Vypnuté (voliteľné)',

  // Offline .dlmod Modules
  'modules_title': 'Moduly (.dlmod)',
  'modules_more_sub': 'Rozšír jedlá, športy, návyky, kofeín a tagy offline',
  'modules_more_active_sub': 'Aktívne offline balíčky: {count}',
  'modules_settings_sub': 'Importuj, prepínaj alebo exportuj .dlmod balíčky',
  'modules_sports_section': 'Športy z modulov',
  'modules_hero_title': 'Offline rozširujúce balíčky',
  'modules_hero_sub':
      'Rozšír Daylog o dátové .dlmod balíčky s jedlami, športmi, návykmi, kofeínovými nápojmi a tagmi — bez internetu.',
  'modules_import_action': 'Importovať .dlmod',
  'modules_export_action': 'Exportovať .dlmod',
  'modules_official_library_btn': 'Otvoriť oficiálnu .dlmod knižnicu (Web)',
  'modules_offline_note':
      'Stiahni .dlmod súbor v prehliadači a ťukni naň (alebo použi Import) pre bezpečný náhľad a inštaláciu offline.',
  'modules_library_url_copied': 'Odkaz na oficiálnu knižnicu bol skopírovaný',
  'modules_installed_section': 'Nainštalované moduly',
  'modules_empty_title': 'Zatiaľ žiadne moduly',
  'modules_empty_body':
      'Importuj oficiálny alebo komunitný súbor .dlmod a rozšír svoju offline databázu jedál, športov, návykov, kofeínu a tagov.',
  'modules_count_foods': '{n} jedál',
  'modules_count_sports': '{n} športov',
  'modules_count_habits': '{n} návykov',
  'modules_count_caffeine': '{n} nápojov',
  'modules_count_tags': '{n} tagov',
  'modules_inspect_action': 'Obsah',
  'modules_uninstall_action': 'Odinštalovať',
  'modules_uninstall_title': 'Odinštalovať modul?',
  'modules_uninstall_body':
      'Odstrániť „{name}“ z nainštalovaných modulov? Tvoje staršie záznamy v denníku zostanú úplne nedotknuté.',
  'modules_uninstalled_msg': 'Modul „{name}“ bol odstránený',
  'modules_preview_install_title': 'Nainštalovať .dlmod modul',
  'modules_preview_update_title': 'Aktualizovať .dlmod modul',
  'modules_import_habits_toggle': 'Pridať návyky z modulu do môjho zoznamu',
  'modules_import_habits_sub':
      'Pridá nové návyky bez vytvárania duplikátov k existujúcim',
  'modules_safety_note':
      'Čistý dátový JSON balíček: neobsahuje žiadny spustiteľný kód a funguje 100 % offline. Kedykoľvek ho môžeš vypnúť alebo odstrániť.',
  'modules_install_btn': 'Nainštalovať',
  'modules_update_btn': 'Aktualizovať',
  'modules_installed_msg': 'Modul „{name}“ bol nainštalovaný',
  'modules_updated_msg': 'Modul „{name}“ bol aktualizovaný',
  'modules_import_error': 'Nepodarilo sa importovať modul: {error}',
  'modules_export_dialog_title': 'Exportovať vlastný .dlmod balíček',
  'modules_export_name_label': 'Názov modulu',
  'modules_export_name_required': 'Zadaj názov modulu.',
  'modules_export_author_label': 'Autor',
  'modules_export_desc_label': 'Krátky popis (voliteľné)',
  'modules_export_opt_foods': 'Zahrnúť moje vlastné jedlá',
  'modules_export_opt_habits': 'Zahrnúť moje aktívne návyky',
  'modules_export_opt_extras':
      'Zahrnúť športy, nápoje a tagy z aktívnych modulov',
  'modules_export_empty':
      'Nie je čo exportovať. Pridaj vlastné jedlá/návyky alebo zapni nejaký modul.',
  'modules_export_saved': 'Exportované: {file}',
  'modules_export_error': 'Export zlyhal: {error}',

  // Plural helpers
  'entry_one': '{n} záznam',
  'entry_many': '{n} záznamov',
  'habit_one': '{n} návyk',
  'habit_many': '{n} návykov',
  'section_one': 'sekcia',
  'section_many': 'sekcií',
  'day_one': '{n} deň',
  'day_many': '{n} dní',
  'reading_book_one': '{n} kniha',
  'reading_book_many': '{n} kníh',
  'reading_page_one': '{n} strana',
  'reading_page_many': '{n} strán',
};
