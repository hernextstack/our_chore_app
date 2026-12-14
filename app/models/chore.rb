class Chore < ApplicationRecord
  # The sections shown on the board, in order, with their friendly headings.
  FREQUENCIES = {
    "daily"   => "Today",
    "weekly"  => "This week",
    "monthly" => "This month"
  }.freeze

  # Which list a chore lives on. Matches User::ROLES.
  LISTS = {
    "parent" => "Parent list",
    "child"  => "Kid list"
  }.freeze

  # Where a chore came from. Editing a library chore makes it personal.
  SOURCES = {
    "library"  => "Library",   # from the chore library, unchanged
    "personal" => "Personal"   # the family's own (typed in, or edited)
  }.freeze

  # Changing any of these on a library chore turns it into a personal one.
  # (Changing only a weekly chore's day doesn't.)
  DEFINING_FIELDS = %w[name role frequency category].freeze

  # Days a weekly chore can be due on: 0 = Sunday ... 6 = Saturday.
  # A weekly chore with no day can be done any day that week.
  WEEKDAYS = Date::DAYNAMES.each_with_index.to_h { |name, i| [i, name] }.freeze

  # Every time this chore has ever been done (kept forever).
  has_many :completions, class_name: "ChoreCompletion", dependent: :delete_all
  has_many :completers, through: :completions, source: :user

  # Who starred this chore.
  has_many :favorites, dependent: :delete_all

  # The completion that counts right now, i.e. the chore shows as done.
  belongs_to :current_completion, class_name: "ChoreCompletion", optional: true

  before_validation { self.name = name.to_s.squish }
  before_validation { self.category = category.to_s.squish.presence }

  validates :name, presence: true, length: { maximum: 60 }
  validates :source, inclusion: { in: SOURCES.keys }
  validate :name_unique_in_list
  validates :frequency, inclusion: { in: FREQUENCIES.keys }
  validates :role, inclusion: { in: LISTS.keys }
  validates :weekday, inclusion: { in: WEEKDAYS.keys }, allow_nil: true
  validates :category, length: { maximum: 40 }
  validates :points, :default_points,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 999 }, allow_nil: true

  # Only weekly chores have a day.
  before_validation { self.weekday = nil unless frequency == "weekly" }

  default_scope { order(:display_order, :id) }

  # "Start fresh": uncheck the board but keep every completion in the history.
  def self.reset!(frequency)
    where(frequency: frequency).update_all(current_completion_id: nil)
  end

  def library?
    source == "library"
  end

  def source_label
    SOURCES[source]
  end

  def done?
    current_completion_id.present?
  end

  # ---- Points ----
  # A chosen value (points) always wins. Otherwise the family setting decides:
  # each chore's own library value, or one value per schedule.
  def points_default(settings = FamilySetting.current)
    return settings.points_for(frequency) if settings.by_schedule?
    default_points || settings.points_for(frequency)
  end

  def effective_points(settings = FamilySetting.current)
    points || points_default(settings)
  end

  def custom_points?
    points.present?
  end

  # "Saturday", or nil for any day.
  def day_name
    WEEKDAYS[weekday] if weekday
  end

  def due_today?
    frequency == "weekly" && weekday == Date.current.wday
  end

  def completed_by
    current_completion&.user
  end

  def complete!(user)
    with_lock do
      next if done?
      update!(current_completion: completions.create!(user: user, completed_at: Time.current, points: effective_points))
    end
  end

  # One "Make bed" per list and schedule (capital letters don't matter).
  def name_unique_in_list
    return if name.blank?
    clash = Chore.unscoped.where(role: role, frequency: frequency)
                 .where("lower(name) = ?", name.downcase).where.not(id: id)
    errors.add(:name, "is already on the #{LISTS[role]} for that schedule") if clash.exists?
  end

  # Undo a mistake: un-check it and remove that one entry from the history.
  def undo!
    with_lock do
      completion = current_completion
      next unless completion
      update!(current_completion: nil)
      completion.destroy!
    end
  end
end
