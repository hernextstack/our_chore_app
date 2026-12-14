# Our Chore App

**A free, open-source chore chart for families.** Parents and kids each get their own list, tap a chore to check it off, and see who's been pitching in. No subscription, no ads. Run it yourself.

> *You bring the curiosity. I'll bring the technical knowledge. Together, we'll figure it out.*
> A [HerNextStack](https://github.com/hernextstack) project.

![The chore board, as a kid sees it](docs/screenshots/chores-kid.png)

## Why

Chore apps often cost $5–10 a month. This one is free, and the code is yours to copy, change and run for your own family.

## What it does

**The chore board**
- **Today / This week / This month** tabs, each with a progress bar
- A **Parent list** and a **Kid list**. Kids see only the Kid list, parents only the Parent list
- Pick **who's here**, then tap a chore to check it off ("Done by Maya") and tap again to undo
- Kids can't undo someone else's chore. Parents can undo anything
- **Start fresh** (parents only) unchecks a section for the next day, week or month, and keeps the history

**Your family**
- A **welcome screen** walks you through setup the first time: add yourself and your family, then **pick your chores** from a library of about 130, grouped by category, including life skills like cooking and budgeting (or type your own)
- Each person has a **name, role (parent or kid), color and avatar**
- **Archive** someone to hide them but keep their history, or **delete** them for good

![The family page](docs/screenshots/family.png)

**History and dashboard**
- Every completed chore is saved: who did it, and when
- **All chores** lists every chore and everyone who has done it
- The **Chore library** shows every chore that comes with the app. Filter by list, schedule and category, and add or remove chores with one tap
- Parents can **add, edit and delete chores**. Each chore is either **Library** (straight from the library) or **Personal** (your own). Editing a library chore makes it your own
- The **Dashboard** graphs chores per month, the most-done chores, and who's doing the most

![The dashboard](docs/screenshots/dashboard.png)

It also works on phones and tablets (great on a fridge tablet), and comes with **Girly (the default), Light and Dark themes**. Pick one at the top of any page.

## Run it on your computer

You'll need:
- **Ruby 3.2.4**. A version manager such as [rbenv](https://github.com/rbenv/rbenv) makes installing it easy.

Then, in Terminal:

```sh
git clone https://github.com/hernextstack/our_chore_app.git
cd our_chore_app
bin/setup    # installs everything and creates the database
bin/dev      # starts the app
```

Open **http://localhost:3000** and the welcome screen will guide you from there.

<img src="docs/screenshots/welcome.png" alt="The welcome screen" width="600">

The chore ideas offered during setup live in `config/chore_catalog.yml`. Edit that file to change them.

No database to install: the app keeps everything in a single SQLite file in `storage/`.

> **Coming soon:** a one-command setup script so anyone can launch their own copy online for free (on Fly.io's free plan), no coding needed.

## Make it yours

| To change… | Look in… |
|---|---|
| Colors, fonts and the overall look | `app/assets/stylesheets/chores.css`: each theme is one block of colors at the top |
| The default theme | `DEFAULT_THEME` in `app/controllers/themes_controller.rb` |
| Add a new theme | Copy a theme block in `chores.css`, then add its name to `THEMES` in `app/controllers/themes_controller.rb` |
| The avatar choices | `AVATARS` in `app/models/user.rb` |
| The chore ideas offered during setup | `config/chore_catalog.yml` |
| Your time zone (for "today" and dates) | `config.time_zone` in `config/application.rb` |

## How it's built

- **[Ruby on Rails](https://rubyonrails.org) 7.1** with **SQLite**: the whole database is one file in `storage/`, so there's no database server to install, run or pay for
- **[Turbo](https://turbo.hotwired.dev)**, so checking off a chore updates the page instantly without a reload
- Plain CSS: no CSS framework and no charting library. The dashboard graphs are HTML and CSS

The main pieces:
- `User`: a person, with a role (`parent` or `child`), color, avatar, and optional archive date
- `Chore`: a chore, with a schedule (`daily` / `weekly` / `monthly`) and which list it's on
- `ChoreCompletion`: one row each time someone finishes a chore. This is the history

## License

[MIT](LICENSE). Free to use, copy, change and share.

Made with care by [HerNextStack](https://github.com/hernextstack).
