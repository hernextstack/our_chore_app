# The motivational quote of the day, from config/quotes.yml.
#   Quote.of_the_day  # => #<Quote text="Teamwork makes the house work." by=nil>
# Everyone in the family sees the same quote all day; it changes at midnight.
# The list is shuffled once (always the same way), so quotes that sit next to
# each other in the file don't show on back-to-back days.
Quote = Struct.new(:text, :by, keyword_init: true) do
  FILE = Rails.root.join("config/quotes.yml")

  def self.all
    Array(YAML.safe_load_file(FILE)).filter_map do |entry|
      quote = entry.is_a?(Hash) ? new(text: entry["text"].to_s, by: entry["by"].presence&.to_s) : new(text: entry.to_s)
      quote if quote.text.present?
    end
  rescue Errno::ENOENT, Psych::SyntaxError
    []
  end

  def self.of_the_day(date = Date.current)
    quotes = all.shuffle(random: Random.new(2027))
    quotes[date.jd % quotes.size] if quotes.any?
  end
end
