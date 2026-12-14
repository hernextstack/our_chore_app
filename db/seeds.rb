# Starter data. Safe to run more than once: nothing is added twice.
#   bin/rails db:seed

puts "Seeding family"
[
  { name: "Mom",    role: "parent", color: "coral" },
  { name: "Aurora", role: "child",  color: "sage" },
  { name: "Bear",   role: "child",  color: "lavender" }
].each_with_index do |attrs, position|
  User.find_or_create_by!(name: attrs[:name]) do |user|
    user.role = attrs[:role]
    user.color = attrs[:color]
    user.position = position
  end
end

puts "Seeding chores"
{
  "parent" => {
    "daily"   => ["Make bed", "Laundry", "Dishes", "Workout", "Drink Smoothie",
                  "Drink Collagen", "Breathe", "Wet noddle"],
    "weekly"  => ["Clean car", "Clean sofa covers", "Towels", "Clean Bedding"],
    "monthly" => ["Clean pantry"]
  },
  "child" => {
    "daily"   => ["Upstairs bathroom", "Pickup room", "Downstairs bathroom"],
    "weekly"  => ["Dust", "Vacuum downstairs", "Bathroom", "Vacuum upstairs"],
    "monthly" => ["Baseboards", "Clean out room"]
  }
}.each do |role, by_frequency|
  by_frequency.each do |frequency, names|
    names.each_with_index do |name, index|
      Chore.find_or_create_by!(name: name, role: role, frequency: frequency) do |chore|
        chore.display_order = index + 1
      end
    end
  end
end
