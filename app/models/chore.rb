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

  # Every time this chore has ever been done (kept forever).
  has_many :completions, class_name: "ChoreCompletion", dependent: :delete_all
  has_many :completers, through: :completions, source: :user

  # The completion that counts right now, i.e. the chore shows as done.
  belongs_to :current_completion, class_name: "ChoreCompletion", optional: true

  validates :name, presence: true
  validates :frequency, inclusion: { in: FREQUENCIES.keys }
  validates :role, inclusion: { in: LISTS.keys }

  default_scope { order(:display_order, :id) }

  # "Start fresh": uncheck the board but keep every completion in the history.
  def self.reset!(frequency)
    where(frequency: frequency).update_all(current_completion_id: nil)
  end

  def done?
    current_completion_id.present?
  end

  def completed_by
    current_completion&.user
  end

  def complete!(user)
    with_lock do
      next if done?
      update!(current_completion: completions.create!(user: user, completed_at: Time.current))
    end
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
