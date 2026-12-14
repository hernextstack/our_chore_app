module DashboardHelper
  # Bar length as a percent of the biggest value. The longest bar stops at
  # 88% so its number still fits at the tip.
  def bar_percent(value, max)
    return 0 if max.to_i.zero?
    (value * 88.0 / max).round(1)
  end

  # Clean axis steps for the monthly chart: 0, 5, 10, 15 rather than 0, 4.67, ...
  # Returns [top of the axis, the tick values].
  def nice_ticks(max, target_ticks: 4)
    return [1, [0, 1]] if max.to_i <= 0
    raw = max.to_f / target_ticks
    magnitude = 10**Math.log10(raw).floor
    step = [1, 2, 5, 10].map { |m| m * magnitude }.find { |s| s >= raw }
    step = [step.round, 1].max
    top = (max.to_f / step).ceil * step
    [top, (0..top).step(step).to_a]
  end
end
