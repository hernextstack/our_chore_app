# One row every time someone checks a chore off. This is the permanent
# history: "Start fresh" leaves these alone; only an "undo" deletes one.
class ChoreCompletion < ApplicationRecord
  belongs_to :chore
  belongs_to :user

  validates :completed_at, presence: true
end
