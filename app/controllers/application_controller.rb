class ApplicationController < ActionController::Base
  helper_method :current_user, :can_manage_family?

  private

  # Whoever picked themselves in "Who's here?" on this device.
  # No passwords yet; this is remembered per browser.
  def current_user
    return @current_user if defined?(@current_user)
    @current_user = User.active.find_by(id: session[:user_id])
  end

  # Parents can manage the family. On a brand-new install with no parent yet,
  # anyone can, so the first person can get set up.
  def can_manage_family?
    current_user&.parent? || !User.active.exists?(role: "parent")
  end
end
