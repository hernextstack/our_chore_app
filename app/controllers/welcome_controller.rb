# First-time setup, shown when the app has nobody in it yet. One screen:
#   - "You": name, color, avatar (you're automatically a Parent)
#   - "Your family": "+ Add a kid" / "+ Add a parent" add as many people
#     as you like, each with a name, color and avatar
#   - "Finish setup" saves everyone at once
class WelcomeController < ApplicationController
  before_action :only_before_setup

  def start
    @user = User.new(role: "parent", color: User::COLORS.first)
    @members = []
  end

  def create
    @user = User.new(person_params(params[:you]).merge(role: "parent", position: 0))
    @members = member_params.each_with_index.map do |attrs, i|
      User.new(attrs.merge(position: i + 1))
    end

    if save_everyone
      session[:user_id] = @user.id # you're "Who's here" from now on
      count = @members.size
      redirect_to root_path, notice: "You're all set#{count.positive? ? " with #{count + 1} people" : ""}! " \
                                     "Tap a chore when it's done."
    else
      render :start, status: :unprocessable_entity
    end
  end

  private

  # Saves you and everyone you added together: all or nothing.
  def save_everyone
    people = [@user, *@members]
    valid = people.map(&:valid?).all? # check everyone, so every problem shows at once

    # Two people with the same name in this form (the database check only
    # sees people who are already saved).
    people.group_by { |p| p.name.to_s.downcase }.each do |name, same|
      next if name.blank? || same.size < 2
      same.drop(1).each { |p| p.errors.add(:name, "is used twice") }
      valid = false
    end
    return false unless valid

    User.transaction { people.each(&:save!) }
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def person_params(raw)
    return {} if raw.blank?
    raw.permit(:name, :color, :avatar).to_h
  end

  # members[0][role], members[0][name], ... from the "+ Add" cards.
  def member_params
    raw = params[:members]
    return [] if raw.blank?
    raw.values.map do |member|
      person_params(member).merge(role: member[:role] == "parent" ? "parent" : "child")
    end
  end

  # This screen is only for a brand-new app with nobody in it.
  def only_before_setup
    redirect_to root_path if User.active.exists?
  end
end
