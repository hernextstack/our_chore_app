# The theme picker in the footer. The choice is saved in a cookie, so each
# device remembers its own theme.
class ThemesController < ApplicationController
  # Each theme (other than Auto) has a matching block in chores.css.
  THEMES = {
    "auto"  => "Auto",   # follow the device's light/dark setting
    "light" => "Light",
    "dark"  => "Dark",
    "girly" => "Girly"
  }.freeze

  # What everyone sees until they pick a theme. Change it to any key above.
  DEFAULT_THEME = "girly"

  def update
    theme = params[:theme].to_s
    cookies.permanent[:theme] = theme if THEMES.key?(theme)
    redirect_back fallback_location: root_path, status: :see_other
  end
end
