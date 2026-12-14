# A chore someone starred. Each person has their own favorites.
class Favorite < ApplicationRecord
  belongs_to :user
  belongs_to :chore

  validates :chore_id, uniqueness: { scope: :user_id }
end
