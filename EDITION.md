# Power Tools Nautas edition

Criptonautas' edition of [JtechTools](https://github.com/TripleU613/JtechTools).
It tracks upstream `main` and adds a thin layer of changes on top, kept small so
upstream merges stay easy.

## What this edition changes

- **Name.** Shows as "Power Tools Nautas" in the admin (plugin list, settings
  categories). The internal plugin id stays `jtech-tools`, so admin URLs are
  `/admin/plugins/jtech-tools/…`.
- **Spanish.** `config/locales/*.es.yml` in the community voice: historia,
  respuesta, respuesta privada, team, reto; impersonal, voseo only in direct
  notices.
- **Smart search in Spanish.** Spanish searchers get Spanish synonyms from the
  [Open Multilingual Wordnet](https://github.com/omwn) (MCR 3.0, CC BY 3.0),
  in `config/dictionaries/smart_search_synonyms_es.txt`; everyone else gets
  WordNet. Spanish stop words are never expanded.
- **category-lockdown.** Mod whispers stay visible to their audience inside
  lockdown topics (`sub_plugins/nautas.rb`).
- **Dumbcourse.**
  - Optional discourse-gamification leaderboard (`dumbcourse_leaderboard_id`).
  - On forums that sign in elsewhere (DiscourseConnect, or no local logins,
    e.g. an OIDC SSO), `/dumb` sends sign-in to the full site and comes back
    to `/dumb` afterwards.
  - Monero Tips button on posts and profiles, for members with an address in
    discourse-monero-tips (`dumbcourse/src/ui/monero-tip.ts`).
- **README** is our own; on upstream merges keep ours
  (`git checkout --ours README.md`).
- **First-post checklist** is edited from the Mod tab (admins), not from a
  sidebar link.
- **Category checklist.** A checklist set in a category's settings that each
  person accepts once before posting there (topics and replies), also
  enforced on the server (`lib/nautas/category_checklist.rb`,
  `app/controllers/nautas/`). It hooks into upstream in two places: the
  composer gate in `initializers/precheck-prompt.ts` and the checklist
  accept endpoint (prepended in `sub_plugins/nautas.rb`).
- **Event sign-up links.** `/?vivo=POST_ID` marks whoever opens it as going and
  opens the event, for the events in `nautas_event_signup_post_ids`
  (`initializers/nautas-event-signup.ts`).
- **Suggested edits.** With `nautas_rebase_suggested_edits` on (off by default),
  applying one suggestion keeps the post's others pending when they change
  other lines (`lib/nautas/suggested_edits.rb`). It overrides a private method
  of core's suggested-edits; drop it if core takes the change.
- **REQ-PM** is off by default and assumes no country code.
- **Upstream's JTech theme, app icon and row click** are off by default
  (`jtech_theme_install`, `jtech_app_icon`, `jtech_row_click_theme_ids`).
- **Upstream's badge thresholds and participation badges** are off
  (`jtech_badge_thresholds`, and `jtech_badges_enabled` gating the badges in
  `sub_plugins/nautas.rb`). Mod elections stay off (upstream default).
- **"Open forum links here"** in Dumbcourse is off
  (`dumbcourse_open_links_here`): the Android app (comunidad-criptonautas-app)
  decides where forum links open.
- **Migrations.** Disteleplus listen rows cascade with their message
  (`db/post_migrate`), and the Aug 30 migration only resets the module's
  master toggle.

## Install

```yaml
- git clone https://github.com/criptonautas/discourse-power-tools-nautas.git jtech-tools
```

## Sync with upstream

```bash
git remote add upstream https://github.com/TripleU613/JtechTools  # once
git fetch upstream
git merge upstream/main
```

After a merge:

- Add Spanish for any new English strings, except mod elections and the
  participation badges (both off here; they fall back to English).
- Rebuild Dumbcourse if `dumbcourse/` changed:
  ```bash
  pnpm dumbcourse:build
  ```
