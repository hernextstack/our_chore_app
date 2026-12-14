# Starter chores for a brand-new app. Safe to run more than once: nothing is
# added twice. People are NOT created here: the first visit to the app opens
# a welcome screen where you add your own family.
#
#   bin/rails db:seed
#
# Change these to suit your household.

puts "Adding starter chores"
{
  "parent" => {
    "daily"   => ["Make bed", "Dishes", "Laundry", "Cook dinner"],
    "weekly"  => ["Grocery shopping", "Clean bathrooms", "Change bed sheets", "Take out trash"],
    "monthly" => ["Clean the fridge", "Wipe baseboards"]
  },
  "child" => {
    "daily"   => ["Make bed", "Tidy room", "Set the table"],
    "weekly"  => ["Vacuum room", "Take out recycling", "Dust"],
    "monthly" => ["Clean out closet", "Sort toys and books"]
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
