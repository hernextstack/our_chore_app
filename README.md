# Our Chore App

**A free, open-source chore chart for families.** Parents and kids each get their own list, tap a chore to check it off, earn points toward their goals, and see who's been pitching in. No subscription, no ads. Run it yourself.

> *You bring the curiosity. I'll bring the technical knowledge. Together, we'll figure it out.*
> A [HerNextStack](https://github.com/hernextstack) project.

![The chore board, as a kid sees it](docs/screenshots/chores-kid.png)

## Why

Chore apps often cost $5–10 a month. This one is free, and the code is yours to copy, change and run for your own family.

## What it does

### The chore board
- **Today / This week / This month** tabs, each with a progress bar
- A **Parent list** and a **Kid list**. Kids see only the Kid list, parents only the Parent list
- Pick **who's here**, then tap a chore to check it off ("Done by Maya on Sun, Dec 13"). Tap again to undo
- Kids can't undo someone else's chore. Parents can undo anything
- Unchecked chores show when they were last done ("Last done by Leo on Sat, Dec 12")
- **Weekly chores can have a day** (say, Saturdays). On that day they're marked **Due today**
- **Start fresh** (parents only) unchecks a section for the next day, week or month, and keeps the history
- Each chore shows its points (**+5**), and **"Who's here?"** shows everyone's total
- **☆ Favorites:** anyone can star the chores they care about. Each person has their own stars, and a **★ Favorites** button on the chore board, All chores, Library and Dashboard shows just those

### Points and goals
Everyone, kids and parents, earns points for each chore they check off.

- **Each chore is worth its own points.** Library chores come with a value based on the chore itself: 2 for tiny habits (Brush teeth), 5 for quick jobs (Make bed), 10–15 for moderate ones, up to 30 for deep cleans (Clean the oven)
- **Or by schedule:** on the Family page, parents can switch to one value per schedule instead (say, daily 5, weekly 15, monthly 30)
- **Any chore can have its own number.** Type it in the chore's **Points** box to override the default, or clear it to go back
- Points are saved when a chore is done, so changing a chore's points later never changes the past
- **Goals:** a family goal for each week, month and year (20, 80 and 1,000 to start). Each person can have their own goals instead, or none
- Whoever is picked sees their **progress toward each goal** on the chore board, and a 🎉 when they reach it

![Goal progress on the chore board](docs/screenshots/goals.png)

### Parent PIN
Kids share the tablet, so parents can lock their account with a **4-digit PIN**.

- Turn it on per parent, or **use one PIN for all parents**
- Tapping a locked parent asks for the PIN. After 5 wrong tries, it waits a minute
- Once unlocked, a parent stays unlocked (even while a kid is picked) until someone taps **End session**
- The PIN protects everything parents can do: the Library, the Family page, and adding, editing or deleting chores
- PINs are stored scrambled (bcrypt), never as the digits

![Entering a parent's PIN](docs/screenshots/pin.png)

### Your family
- A **welcome screen** sets everything up the first time:
  1. **Your family:** add yourself (you're automatically a parent), then **+ Add a kid** or **+ Add a parent** for everyone else
  2. **Pick your chores** from a library of about 130, grouped by category, including life skills like cooking and budgeting. The most common ones are already picked, and you can type your own
- Each person has a **name, role (parent or kid), color and avatar**
- **Archive** someone to hide them but keep their history, or **delete** them for good
- The Family page also shows each person's chores and points so far, and holds the **Points and goals** settings

<img src="docs/screenshots/welcome.png" alt="The welcome screen" width="600">

![Picking chores during setup](docs/screenshots/pick-chores.png)

![The family page](docs/screenshots/family.png)

### Chores and the Library
- Every chore is either 📖 **Library** (straight from the chore library) or 👤 **Personal** (your own)
- Parents can **add, edit and delete chores**. Editing happens in a pop-up, so you never lose your place
  - Editing a **Personal** chore just updates it
  - Editing a **Library** chore's name, list, schedule or category saves a **new Personal chore** with your changes. The library chore stays as it is
- The **Chore library** (parents only) lists every chore that comes with the app plus your personal ones:
  - Filter by type, list, schedule and category, or search by name
  - Sort by chore, type, list, or whether it's already in your chores
  - Each chore shows how many points it's worth
  - **+** adds a chore to your board, the pencil edits it (or makes your own copy), the trash can takes it off, and ☆ stars it as a favorite

![The chore library](docs/screenshots/library.png)

![Editing a chore in a pop-up](docs/screenshots/edit-chore.png)

### History and dashboard
- Every completed chore is saved: who did it, and when. "Start fresh" never erases it
- **All chores** shows every chore, its points, and everyone who has done it. Sort by board order, name, or Library/Personal
- The **Dashboard** starts with a **Leaderboard**: everyone ranked by points this week, month or year, with 🥇🥈🥉 and each person's progress toward their goal
- Below it, graphs of chores done over time, the most-done chores (by schedule), who's doing the most, and points earned
  - Show them as **Bars** or **Pie**
  - Pick a **time range**: all time, today, this week, this month, this year, last year, or your own dates
  - **★ Favorites** counts just the picked person's starred chores

![The leaderboard](docs/screenshots/leaderboard.png)

![The dashboard](docs/screenshots/dashboard.png)

### Looks
- **Girly** (the default), **Light** and **Dark** themes. Pick one at the top of any page; each device remembers its own
- Works on phones and tablets (great on a fridge tablet)
- Dropdown menus match the theme in Chrome and Edge. Other browsers show their usual menu

## Run it on your computer

You'll need **Ruby 3.2.4**. A version manager such as [rbenv](https://github.com/rbenv/rbenv) makes installing it easy. There's no database to install: the app keeps everything in a single SQLite file in `storage/`.

Then, in Terminal:

```sh
git clone https://github.com/hernextstack/our_chore_app.git
cd our_chore_app
bin/setup    # installs everything and creates the database
bin/dev      # starts the app
```

Open **http://localhost:3000** and the welcome screen will guide you from there.

## Put it online for free (Fly.io)

The app is set up for [Fly.io](https://fly.io). At the time of writing, Fly's **Free plan** includes $5 of usage a month (a credit card is required), and this app fits inside it: one small machine plus a 1 GB disk for the database. Check [Fly's pricing](https://fly.io/pricing) for the current details.

1. Install the [Fly command-line tool](https://fly.io/docs/flyctl/install/) and sign up: `fly auth signup`
2. In `fly.toml`, change `app` to a name of your own (and `primary_region` if you like)
3. Create the app and its disk, then deploy:

   ```sh
   fly apps create your-app-name
   fly volumes create data --region dfw --size 1    # the saved disk that holds the database
   fly secrets set RAILS_MASTER_KEY=$(cat config/master.key)
   fly deploy
   ```

4. Open it with `fly open`. The welcome screen will guide you from there

Your family's data lives in one file on that disk (`/rails/storage/production.sqlite3`). To keep a copy on your computer:

```sh
fly ssh sftp get /rails/storage/production.sqlite3 chores-backup.sqlite3
```

> **Coming soon:** a one-command setup script, so anyone can launch their own copy without typing these steps.

## Make it yours

| To change… | Look in… |
|---|---|
| Colors, fonts and the overall look | `app/assets/stylesheets/chores.css`: each theme is one block of colors at the top |
| The default theme | `DEFAULT_THEME` in `app/controllers/themes_controller.rb` |
| Add a new theme | Copy a theme block in `chores.css`, then add its name to `THEMES` in `app/controllers/themes_controller.rb` |
| The chore library (ideas offered during setup) | `config/chore_catalog.yml`, one readable line per chore |
| How many points each library chore is worth | The `points:` on each line of `config/chore_catalog.yml` |
| Points per schedule and family goals | The **Points and goals** box on the Family page (no code needed) |
| The avatar choices | `AVATARS` in `app/models/user.rb` |
| Your time zone (for "today" and dates) | `config.time_zone` in `config/application.rb` |

## How it's built

- **[Ruby on Rails](https://rubyonrails.org) 7.1** with **SQLite**: the whole database is one file in `storage/`, so there's no database server to install, run or pay for
- **[Turbo](https://turbo.hotwired.dev)**, so checking off a chore, adding from the Library and the edit pop-ups all update without reloading the page
- Plain CSS: no CSS framework and no charting library. The dashboard graphs are HTML and CSS

The main pieces:
- `User`: a person, with a role (`parent` or `child`), color, avatar, optional archive date, and (for parents) an optional PIN lock
- `User` also has optional personal goals (`weekly_goal`, `monthly_goal`, `yearly_goal`)
- `Chore`: a chore, with a schedule (`daily` / `weekly` / `monthly`, plus an optional day for weekly ones), which list it's on, a category, its type (`library` or `personal`), and its points (`default_points` from the library, `points` if you chose your own)
- `ChoreCompletion`: one row each time someone finishes a chore, with the points earned. This is the history
- `Favorite`: a chore someone starred
- `FamilySetting`: the family's points mode, points per schedule, and default goals
- `ChoreCatalog`: reads the chore library from `config/chore_catalog.yml`

## License

[MIT](LICENSE). Free to use, copy, change and share.

Made with care by [HerNextStack](https://github.com/hernextstack).
