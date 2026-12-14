class ApplicationController < ActionController::Base
  helper_method :current_user, :can_manage_family?, :current_theme

  private

  # Whoever picked themselves in "Who's here?" on this device.
  # No passwords yet; this is remembered per browser.
  def current_user
    return @current_user if defined?(@current_user)
    @current_user = User.active.find_by(id: session[:user_id])
  end

  # The theme for this device: "light", "dark" or "girly", or nil for Auto
  # (follow the device's own light/dark setting). Devices that haven't picked
  # anything get ThemesController::DEFAULT_THEME.
  def current_theme
    theme = cookies[:theme].presence
    theme = ThemesController::DEFAULT_THEME unless ThemesController::THEMES.key?(theme)
    theme unless theme == "auto"
  end

  # Parents can manage the family. On a brand-new install with no parent yet,
  # anyone can, so the first person can get set up.
  def can_manage_family?
    current_user&.parent? || !User.active.exists?(role: "parent")
  end
end
