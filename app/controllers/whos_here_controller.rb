# The "Who's here?" picker at the top of the chore board.
# Locked parents must enter their PIN; "End session" clears the picker.
class WhosHereController < ApplicationController
  MAX_PIN_TRIES = 5
  LOCKOUT = 1.minute

  def create
    user = User.active.find(params[:user_id])

    if user.pin_required? && !pin_unlocked?(user)
      if pin_locked_out?
        return redirect_to after_pick_path, alert: "Too many wrong PINs. Please wait a minute and try again."
      end

      unless user.authenticate_pin(params[:pin].to_s)
        record_wrong_pin
        flash[:pin_for] = user.id # reopen the PIN pop-up for this parent
        return redirect_to after_pick_path, alert: "That PIN isn't right. Try again."
      end
    end

    session[:user_id] = user.id
    session[:unlocked_parent_ids] = (unlocked_parent_ids | [user.id]) if user.pin_required?
    session[:wrong_pins] = 0
    redirect_to after_pick_path
  end

  # "End session": nobody is picked and every parent is locked again, so a
  # parent has to enter their PIN to make changes.
  def destroy
    session.delete(:user_id)
    session.delete(:unlocked_parent_ids)
    redirect_to root_path, notice: "Session ended."
  end

  private

  # Back to the page that asked (e.g. the locked Library), or the chore board.
  # Only paths on this site are allowed.
  def after_pick_path
    path = params[:return_to].to_s
    path.start_with?("/") && !path.start_with?("//") ? path : root_path
  end

  def pin_locked_out?
    session[:wrong_pins].to_i >= MAX_PIN_TRIES &&
      Time.current.to_i - session[:last_wrong_pin_at].to_i < LOCKOUT
  end

  def record_wrong_pin
    tries = Time.current.to_i - session[:last_wrong_pin_at].to_i < LOCKOUT ? session[:wrong_pins].to_i : 0
    session[:wrong_pins] = tries + 1
    session[:last_wrong_pin_at] = Time.current.to_i
  end
end
