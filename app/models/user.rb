class User < ApplicationRecord
  ROLES = {
    "parent" => "Parent",
    "child"  => "Kid"
  }.freeze

  # Colors a person can pick. Each one is defined in chores.css as `.tone--<name>`.
  COLORS = %w[coral rose honey sage teal sky lavender plum].freeze

  # Built-in avatars a person can pick. Blank means "use the first letter of
  # their name". Want different ones? Add or swap emoji here.
  AVATARS = %w[🦊 🐻 🐰 🦉 🐢 🦄 🐱 🐶 🐼 🦁 🐸 🐧 🐨 🐯 🐙 🦋 🌻 🌈 ⭐ 🚀 🎸 ⚽ 🎨 🍓].freeze

  # Every chore this person has ever finished, with dates.
  # - Archiving a person keeps all of these.
  # - Deleting a person deletes all of these too: `dependent: :destroy` here,
  #   backed up by ON DELETE CASCADE on chore_completions.user_id in Postgres.
  has_many :chore_completions, dependent: :destroy
  has_many :completed_chores, through: :chore_completions, source: :chore

  before_validation { self.name = name.to_s.squish }

  validates :name, presence: true, length: { maximum: 40 },
                   uniqueness: { case_sensitive: false, message: "is already in your family" }
  validates :role, inclusion: { in: ROLES.keys }
  validates :color, inclusion: { in: COLORS, message: "must be one of the choices" }
  validates :avatar, inclusion: { in: AVATARS, message: "must be one of the choices" }, allow_blank: true
  validate :family_keeps_a_parent, on: :update

  default_scope { order(:position, :id) }

  # Active people show on the chore board; archived people are hidden but
  # their history is kept.
  scope :active,   -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  # The first color nobody is using yet (handy default for a new person).
  def self.next_color
    (COLORS - unscoped.active.pluck(:color)).first || COLORS.first
  end

  def self.next_position
    (unscoped.maximum(:position) || -1) + 1
  end

  def parent?
    role == "parent"
  end

  def archived?
    archived_at.present?
  end

  def archive!
    update!(archived_at: Time.current)
  end

  def restore!
    update!(archived_at: nil)
  end

  # True when this is the family's one and only active parent.
  def only_parent?
    !archived? && parent? && !other_active_parents?
  end

  def role_label
    ROLES[role]
  end

  def initial
    name.first.to_s.upcase
  end

  # Parents can check off anything; kids can only check off the Kid list.
  def can_complete?(chore)
    parent? || chore.role == role
  end

  # Only the person who did it (or a parent) can un-check a finished chore.
  def can_undo?(chore)
    parent? || chore.completed_by == self
  end

  private

  def other_active_parents?
    User.active.where(role: "parent").where.not(id: id).exists?
  end

  # Every family needs at least one active parent who can manage it, so the
  # last parent can't be switched to Kid or archived.
  def family_keeps_a_parent
    return unless archived_at_was.nil? && role_was == "parent"
    return if other_active_parents?

    if role_changed?
      errors.add(:role, "can't be Kid: every family needs at least one parent")
    elsif archived_at_changed? && archived?
      errors.add(:base, "#{name} is the only parent and can't be archived")
    end
  end
end
