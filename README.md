# Power Tools Nautas

**ENGLISH** | [ESPAÑOL](README.es.md)

Maintained by Criptonautas. Not affiliated with or endorsed by Discourse (Civilized Discourse Construction Kit, Inc.).

The Discourse plugin behind [Criptonautas](https://criptonautas.co): moderator tools, privacy features and a lightweight phone client, in one install. Every feature has its own switch, so you only run what you need.

## What's inside

**For moderators**

- **[Moderator tools](docs/features/moderator-tools.md).** Private replies to chosen people inside a topic, private team notes, alerts when another moderator acts, checklists before posting, and topic tools such as footer messages and reply approval.
- **[Mini-mod](docs/features/mini-mod.md).** Extra rights for people who moderate a single category: managing it, moving topics, tags. Never past what they can see.
- **[Dislike](docs/features/dislike.md).** In the categories you choose, likes stop counting: no notifications, no history, no totals.

**For members**

- **[Dumbcourse](docs/features/dumbcourse.md).** The forum at `/dumb`, light enough for basic phones and old browsers, with an optional leaderboard. On forums that sign in through an SSO, it uses the forum's own sign-in.
- **[Smart search](docs/features/smart-search.md).** When a search finds too little, it tries again with synonyms, in the searcher's language (English or Spanish).
- **[Dual login](docs/features/dual-login.md).** An admin links accounts two at a time, and whoever holds linked accounts stays signed in to them in one browser and switches from the user menu. Off by default.
- **Summary email.** The forum's summary email becomes one list of the top topics, each with its one-line Discourse AI summary. Off by default.
- **[Desktop pop-ups](docs/features/popups.md).** A small card in the corner when a notification arrives.
- **[REQ-PM](docs/features/reqpm.md).** Members ask each other for contact details and choose exactly what to share. Off by default.

**Behind the scenes**

- **[Disteleplus](docs/features/disteleplus.md).** A team chat room mirrored both ways with a Telegram group, with the review queue in Telegram too.
- **[Another SMTP](docs/features/another-smtp.md).** Send forum email through a different mail server.
- **[Translator tweaks](docs/features/translator-tweaks.md).** A proxy for the Translator plugin's Google requests.
- **[Ghost embeds](docs/features/ghost-embeds.md).** Blog posts imported from Ghost keep their images, callouts and link cards.

It also works alongside [discourse-category-lockdown-nautas](https://github.com/criptonautas/discourse-category-lockdown-nautas): private replies stay visible to their audience inside lockdown topics.

The interface is available in English and Spanish.

## Installing

Add the plugin to your `app.yml` and rebuild:

```yaml
hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone https://github.com/criptonautas/discourse-power-tools-nautas.git jtech-tools
```

```bash
cd /var/discourse
./launcher rebuild app
```

Clone it into a folder named `jtech-tools`, the plugin's internal name; Discourse warns when the folder and the plugin name differ, and builds the plugin's stylesheet address from the folder.

## Turning things on

Everything is under **Admin → Plugins → Power Tools Nautas**, one tab per feature. `jtech_enabled` is the master switch: off stops everything at once, including permission changes and background jobs. Switching private replies off never makes an existing one public.

## Working on it

Read the [repository rules](AGENTS.md), [CONTRIBUTING.md](CONTRIBUTING.md) and [EDITION.md](EDITION.md), which explains how this repo syncs with the code it builds on. Developer docs are in [docs/](docs/README.md). Security problems: see [SECURITY.md](SECURITY.md).

## License

[GPL-3.0](LICENSE), inherited from [JtechTools](https://github.com/TripleU613/JtechTools). Original authors: TripleU, Shalom Karr and Ars18. Modified by Criptonautas since 2026, with every change in the git history.

Our additions to this README are under [CC BY-NC-SA 4.0](CC-BY-NC-SA-4.0.txt); text from the original project keeps its license.
