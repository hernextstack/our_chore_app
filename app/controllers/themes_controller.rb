# The theme picker at the top of every page. The choice is saved in a cookie,
# so each device remembers its own theme.
class ThemesController < ApplicationController
  # Each theme has a matching block of colors at the top of chores.css.
  THEMES = {
    "girly" => "Girly",
    "light" => "Light",
    "dark"  => "Dark"
  }.freeze

  # What everyone sees until they pick a theme. Change it to any key above.
  DEFAULT_THEME = "girly"

  def update
    theme = params[:theme].to_s
    cookies.permanent[:theme] = theme if THEMES.key?(theme)
    redirect_back fallback_location: root_path, status: :see_other
  end
end
