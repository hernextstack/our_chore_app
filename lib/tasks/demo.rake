# Demo data: a made-up family (Jordan, Sam, Maya and Leo) with chore history
# from January 1 of last year through today, points, goals and favorites.
#
#   bin/demo                    # builds it (first time) and starts the demo
#   bin/rails demo:load         # builds it into whatever database is in use
#
# It refuses to touch a database that already has people in it, unless
# FORCE=1 is set, so your real family's data is safe.
namespace :demo do
  desc "Fill the database with a demo family and two years of chore history"
  task load: :environment do
    if User.exists? && ENV["FORCE"] != "1"
      abort "This database already has people in it. demo:load only fills an empty one " \
            "(use bin/demo, which keeps the demo separate). FORCE=1 replaces everything."
    end

    rng = Random.new(2027) # same demo every time
    ActiveRecord::Base.transaction do
      [Favorite, ChoreCompletion].each(&:delete_all)
      Chore.update_all(current_completion_id: nil)
      [Chore, User, FamilySetting].each(&:delete_all)

      FamilySetting.create!(points_mode: "chore", weekly_goal: 250, monthly_goal: 1100, yearly_goal: 13000)
      jordan = User.create!(name: "Jordan", role: "parent", color: "coral", avatar: "🦉", position: 0)
      sam    = User.create!(name: "Sam", role: "parent", color: "teal", avatar: "🐻", position: 1)
      maya   = User.create!(name: "Maya", role: "child", color: "lavender", avatar: "🦄", position: 2,
                            weekly_goal: 200, monthly_goal: 900, yearly_goal: 11000)
      leo    = User.create!(name: "Leo", role: "child", color: "sky", avatar: "🦊", position: 3,
                            weekly_goal: 150, monthly_goal: 700, yearly_goal: 9000)

      # The chores that start out picked in the library, plus a few extras
      picks = ChoreCatalog.rows.select { _1[:popular] }
      extras = ["Walk the dog", "Read for 20 minutes", "Practice an instrument", "Exercise",
                "Feed the pets", "Mow the lawn", "Cook a simple meal", "Review the budget"]
      picks += ChoreCatalog.rows.select { extras.include?(_1[:name]) }
      order = Hash.new(0)
      chores = picks.uniq { [_1[:name], _1[:role], _1[:frequency]] }.map do |r|
        Chore.create!(name: r[:name], role: r[:role], frequency: r[:frequency], category: r[:category],
                      source: "library", default_points: r[:points],
                      display_order: order[[r[:frequency], r[:role]]] += 1)
      end
      chores << Chore.create!(name: "Water the garden", role: "child", frequency: "weekly", weekday: 6,
                              category: "Outdoors", source: "personal", points: 12, display_order: 99)
      chores << Chore.create!(name: "Meal prep for the week", role: "parent", frequency: "weekly", weekday: 0,
                              category: "Food", source: "personal", points: 25, display_order: 99)
      chores << Chore.create!(name: "Call Grandma", role: "child", frequency: "weekly",
                              category: "Kindness & community", source: "personal", display_order: 100)
      Chore.find_by(name: "Set the table", role: "child")&.update!(points: 8) # a chosen value

      parents, kids = [jordan, sam], [maya, leo]
      who = ->(chore) do
        if chore.role == "parent" then rng.rand < 0.55 ? jordan : sam
        else rng.rand < 0.56 ? maya : leo
        end
      end
      at = ->(date) do
        if date == Date.current # today: sometime between midnight and now
          start = date.beginning_of_day
          start + rng.rand * (Time.current - start)
        else
          date.in_time_zone.change(hour: rng.rand(7..20), min: rng.rand(60))
        end
      end

      first_day = Date.current.prev_year.beginning_of_year
      today = Date.current
      rows = []
      now = Time.current
      add = ->(chore, user, time) { rows << { chore_id: chore.id, user_id: user.id, completed_at: time, points: chore.effective_points, created_at: now, updated_at: now } }

      (first_day..today).each do |day|
        busy = day.saturday? || day.sunday? ? 0.92 : 0.74           # weekends get more done
        busy -= 0.25 if day.month == 7 && day.day.between?(10, 20)  # summer trip
        busy += 0.05 if day.year == today.year                       # better habits this year
        busy = 0.5 if day == today                                   # today: about half done so far
        chores.select { _1.frequency == "daily" }.each do |c|
          add.(c, who.(c), at.(day)) if rng.rand < busy
        end
      end
      (first_day.beginning_of_week..today).step(7).each do |week|
        chores.select { _1.frequency == "weekly" }.each do |c|
          next if rng.rand > 0.85
          day = c.weekday ? week + ((c.weekday - 1) % 7) : week + rng.rand(7)
          day = today if day > today && week == today.beginning_of_week && rng.rand < 0.4 # some of this week's already done
          add.(c, who.(c), at.(day)) if day.between?(first_day, today)
        end
      end
      month = first_day
      while month <= today
        chores.select { _1.frequency == "monthly" }.each do |c|
          next if rng.rand > 0.8
          day = month + rng.rand(month.end_of_month.day)
          add.(c, who.(c), at.(day)) if day <= today
        end
        month = month.next_month
      end
      rows.reject! { _1[:completed_at] > now }
      ChoreCompletion.insert_all!(rows)

      # Check off what was done in the current day / week / month on the board
      since = { "daily" => today.beginning_of_day, "weekly" => today.beginning_of_week.beginning_of_day,
                "monthly" => today.beginning_of_month.beginning_of_day }
      chores.each do |c|
        latest = c.completions.where(completed_at: since[c.frequency]..).order(:completed_at).last
        c.update_columns(current_completion_id: latest&.id)
      end

      # Favorites: everyone has a few
      fav = ->(user, names) { names.each { |n| c = Chore.find_by(name: n, role: user.role) and Favorite.find_or_create_by!(user: user, chore: c) } }
      fav.(jordan, ["Cook dinner", "Grocery shopping", "Wash dishes", "Mow the lawn"])
      fav.(sam, ["Do a load of laundry", "Meal prep for the week", "Clean bathrooms", "Exercise"])
      fav.(maya, ["Make bed", "Read for 20 minutes", "Water the garden", "Practice an instrument", "Tidy bedroom"])
      fav.(leo, ["Walk the dog", "Feed the pets", "Brush teeth", "Call Grandma"])
    end

    puts "Demo family ready: #{User.count} people, #{Chore.count} chores, " \
         "#{ChoreCompletion.count} chores done since #{ChoreCompletion.minimum(:completed_at).to_date}, " \
         "#{Favorite.count} favorites."
  end
end
