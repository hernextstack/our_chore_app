# An optional 4-digit PIN for parents.
#   pin_locked - the parent chose "Lock with a PIN"
#   pin_digest - the PIN, scrambled with bcrypt (never stored as digits)
# Both live on the user, so the PIN is deleted along with the parent.
class AddPinToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :pin_locked, :boolean, null: false, default: false
    add_column :users, :pin_digest, :string
  end
end
