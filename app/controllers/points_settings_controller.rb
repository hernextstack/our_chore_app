# The "How chores earn points" box on the Family page (parents only).
class PointsSettingsController < ApplicationController
  def update
    return redirect_to(root_path, alert: "Only parents can change points.") unless can_manage_family?

    settings = FamilySetting.current
    if settings.update(params.require(:family_setting).permit(:points_mode, :daily_points, :weekly_points, :monthly_points,
                                                                :weekly_goal, :monthly_goal, :yearly_goal))
      redirect_to users_path, notice: "Points and goals saved.", status: :see_other
    else
      redirect_to users_path, alert: settings.errors.full_messages.to_sentence, status: :see_other
    end
  end
end
