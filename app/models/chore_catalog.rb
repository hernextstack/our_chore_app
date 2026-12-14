# The chore library offered on the welcome screen, read from
# config/chore_catalog.yml (schedule -> category -> chores).
#
#   ChoreCatalog.sections
#   # => { "daily" => {
#   #        "parent" => [{ category: "Kitchen", items: [{ name: "Wash dishes", checked: true }, ...] }, ...],
#   #        "child"  => [...] },
#   #      "weekly" => ..., "monthly" => ... }
class ChoreCatalog
  FILE = Rails.root.join("config/chore_catalog.yml")
  WHO = { "parent" => ["parent"], "child" => ["child"], "both" => %w[parent child] }.freeze

  def self.sections
    data = YAML.safe_load_file(FILE)
    Chore::FREQUENCIES.keys.index_with do |frequency|
      categories = data[frequency] || {}
      Chore::LISTS.keys.index_with do |role|
        categories.filter_map do |category, chores|
          items = Array(chores).filter_map do |chore|
            next unless WHO.fetch(chore["for"].to_s, []).include?(role)
            { name: chore["name"].to_s, checked: WHO.fetch(chore["selected"].to_s, []).include?(role) }
          end
          { category: category.to_s, items: items } if items.any?
        end
      end
    end
  end
end
