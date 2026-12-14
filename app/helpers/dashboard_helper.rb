module DashboardHelper
  # Bar length as a percent of the biggest value. The longest bar stops at
  # 88% so its number still fits at the tip.
  def bar_percent(value, max)
    return 0 if max.to_i.zero?
    (value * 88.0 / max).round(1)
  end

  # A pie chart plus its key, as plain SVG + HTML.
  #   slices: [{ label: "Maya", value: 12, color: "var(--c-sage)" }, ...]
  # Slices are separated by a thin gap in the card color; each one shows its
  # details on hover or keyboard focus, and the key lists every value.
  def pie_chart(slices, label:)
    slices = slices.select { _1[:value].to_i.positive? }
    total = slices.sum { _1[:value] }
    return tag.p("No data yet.", class: "chart-sub") if total.zero?

    pct = ->(v) { (v * 100.0 / total).round }
    cx = cy = 100
    r = 92
    angle = -Math::PI / 2 # start at 12 o'clock
    shapes = slices.map do |slice|
      text = "#{slice[:label]}: #{slice[:value]} (#{pct.(slice[:value])}%)"
      attrs = { fill: slice[:color], tabindex: 0, "aria-label": text, class: "pie-slice" }
      shape =
        if slices.size == 1
          tag.circle(cx: cx, cy: cy, r: r, **attrs)
        else
          sweep = slice[:value] * 2 * Math::PI / total
          x0, y0 = cx + r * Math.cos(angle), cy + r * Math.sin(angle)
          angle += sweep
          x1, y1 = cx + r * Math.cos(angle), cy + r * Math.sin(angle)
          large = sweep > Math::PI ? 1 : 0
          d = format("M%d %d L%.2f %.2f A%d %d 0 %d 1 %.2f %.2f Z", cx, cy, x0, y0, r, r, large, x1, y1)
          tag.path(d: d, **attrs)
        end
      shape.sub(/(\/>|><\/\w+>)\z/) { "><title>#{ERB::Util.html_escape(text)}</title></#{shape[/\A<(\w+)/, 1]}>" }.html_safe
    end

    svg = tag.svg(safe_join(shapes), viewBox: "0 0 200 200", class: "pie", role: "group", "aria-label": label)
    key = tag.ul(class: "pie-key") do
      safe_join(slices.map do |slice|
        tag.li do
          tag.span("", class: "pie-swatch", style: "background: #{slice[:color]}", "aria-hidden": "true") +
            tag.span(slice[:label], class: "pie-key-label") +
            tag.span(class: "pie-key-value") { tag.strong(slice[:value]) + " \u00B7 #{pct.(slice[:value])}%" }
        end
      end)
    end
    tag.div(svg + key, class: "pie-wrap")
  end

  # Labels for one column of the "over time" graph.
  def bucket_label(date, unit, long: false)
    case unit
    when "day"   then long ? date.strftime("%a, %b %-d, %Y") : date.strftime("%-d")
    when "month" then long ? date.strftime("%B %Y") : date.strftime("%b")
    else date.year.to_s
    end
  end

  # "This month · Dec 1 – Dec 14, 2026", or "All time".
  def range_description(range, from, to)
    name = DashboardController::TIME_RANGES[range]
    name = "Your dates" if range == "custom"
    return "All time" unless from
    dates = from == to ? from.strftime("%b %-d, %Y") : "#{from.strftime(from.year == to.year ? "%b %-d" : "%b %-d, %Y")} \u2013 #{to.strftime("%b %-d, %Y")}"
    "#{name} \u00B7 #{dates}"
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
