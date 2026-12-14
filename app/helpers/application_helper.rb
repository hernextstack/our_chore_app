module ApplicationHelper
  # A link in the top menu, highlighted when you're on that page.
  def nav_link(label, path)
    current = current_page?(path) ||
              (path == users_path && controller_name == "users")
    link_to label, path, class: "nav-link#{" is-current" if current}", aria: { current: (current ? "page" : nil) }
  end

  # A person's round avatar: their chosen emoji, or the first letter of
  # their name. Decorative, since their name is always shown beside it.
  def avatar_tag(user, size: nil)
    emoji = user.avatar.presence
    tag.span(emoji || user.initial,
             class: ["avatar", ("avatar--emoji" if emoji), ("avatar--#{size}" if size)],
             "aria-hidden": "true")
  end

  # Small line icons for icon buttons. Always pair with an aria-label.
  ICONS = {
    edit:    '<path d="M4 20h4L19 9a2.83 2.83 0 0 0-4-4L4 16v4z"/><path d="M13.5 6.5l4 4"/>',
    trash:   '<path d="M4 7h16"/><path d="M10 11v6M14 11v6"/><path d="M6 7l1 12a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2l1-12"/><path d="M9 7V4h6v3"/>',
    restore: '<path d="M3 12a9 9 0 1 0 2.64-6.36"/><path d="M3 4v5h5"/>',
    archive: '<rect x="3" y="4" width="18" height="5" rx="1"/><path d="M5 9v10a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V9"/><path d="M10 13h4"/>'
  }.freeze

  def icon(name)
    tag.svg(ICONS.fetch(name).html_safe, class: "icon", viewBox: "0 0 24 24",
            "aria-hidden": "true", focusable: "false")
  end
end
