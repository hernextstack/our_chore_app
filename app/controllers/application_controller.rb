class ApplicationController < ActionController::Base
  helper_method :current_user, :can_manage_family?, :current_theme, :in_modal?,
                :pin_unlocked?, :session_active?, :favorite_ids, :points_settings

  private

  # True when a New/Edit page was opened as a pop-up (loaded into the page's
  # <turbo-frame id="modal">) instead of as a full page.
  def in_modal?
    turbo_frame_request_id == "modal"
  end

  # After saving or deleting: from a pop-up, close it and reload `path` (with
  # the message); from a normal page, a regular redirect.
  def redirect_after_save(path, notice: nil, alert: nil)
    if in_modal?
      flash[:notice] = notice if notice
      flash[:alert] = alert if alert
      render turbo_stream: helpers.turbo_stream.action(:redirect, path)
    else
      redirect_to path, notice: notice, alert: alert, status: :see_other
    end
  end

  # Whoever picked themselves in "Who's here?" on this device. A PIN-locked
  # parent stays picked until someone taps "End session" (or picks someone else).
  def current_user
    return @current_user if defined?(@current_user)
    @current_user = User.active.find_by(id: session[:user_id])
  end

  # The theme for this device: "girly", "light" or "dark". Devices that
  # haven't picked one get ThemesController::DEFAULT_THEME.
  def current_theme
    theme = cookies[:theme]
    ThemesController::THEMES.key?(theme) ? theme : ThemesController::DEFAULT_THEME
  end

  # The family's points setting (loaded once per page).
  def points_settings
    @points_settings ||= FamilySetting.current
  end

  # Chore ids the picked person starred (empty if nobody is picked).
  def favorite_ids
    @favorite_ids ||= current_user ? current_user.favorites.pluck(:chore_id).to_set : Set.new
  end

  # The "★ Favorites" filter on a page (:board, :all, :library, :dashboard).
  # ?favorites=1 / 0 turns it on or off; each page remembers its own setting.
  # It only applies when someone is picked.
  def favorites_only?(page)
    key = "favorites_#{page}"
    session[key] = params[:favorites] == "1" if params.key?(:favorites)
    current_user.present? && session[key] == true
  end

  # Parents who entered their PIN this session. They stay unlocked (even while
  # a kid is picked) until someone taps "End session".
  def unlocked_parent_ids
    Array(session[:unlocked_parent_ids]).map(&:to_i)
  end

  def pin_unlocked?(user)
    unlocked_parent_ids.include?(user.id)
  end

  # Someone is picked, or a parent is still unlocked: show "End session".
  def session_active?
    current_user.present? || unlocked_parent_ids.any?
  end

  # Parents can manage the family. On a brand-new install with no parent yet,
  # anyone can, so the first person can get set up.
  def can_manage_family?
    current_user&.parent? || !User.active.exists?(role: "parent")
  end
end
