module ApplicationHelper
  # A link in the top menu with an icon, highlighted when you're on that page.
  # locked: shows a small lock (the page needs a parent).
  def nav_link(label, path, icon_name, locked: false)
    current = current_page?(path) ||
              (path == users_path && controller_name == "users")
    link_to path, class: "nav-link#{" is-current" if current}#{" is-locked" if locked}",
                  aria: { current: (current ? "page" : nil) }, title: (locked ? "For parents" : nil) do
      parts = [icon(icon_name), tag.span(label)]
      parts << tag.span(icon(:lock), class: "nav-lock", "aria-hidden": "true") if locked
      safe_join(parts)
    end
  end

  # Wraps a New/Edit page. Opened from a link with data-turbo-frame="modal"
  # it shows as a pop-up; opened directly, it's a normal page.
  #   <%= modal_page title: "New chore", back: ["\u2190 Back", path], lede: "..." do %> ...form... <% end %>
  def modal_page(title:, back: nil, lede: nil, &block)
    body = capture(&block)
    if in_modal?
      turbo_frame_tag "modal" do
        tag.dialog(class: "modal modal--form", aria: { labelledby: "modal-title" }, data: { modal: true },
                   onclick: "if (event.target === this) this.close()") do
          tag.div(class: "modal-body") do
            head = tag.div(class: "modal-head") do
              tag.h2(title, id: "modal-title") +
                tag.button("\u00D7", type: "button", class: "modal-close", aria: { label: "Close" },
                                      onclick: "this.closest('dialog').close()")
            end
            safe_join([head, (tag.p(lede, class: "modal-lede") if lede.present?), body].compact)
          end
        end
      end
    else
      header = tag.header(class: "page-head") do
        safe_join([(link_to(back[0], back[1], class: "back") if back), tag.h1(title),
                   (tag.p(lede, class: "lede") if lede.present?)].compact)
      end
      header + body
    end
  end

  # "Cancel": closes the pop-up, or goes back on a normal page.
  def cancel_button(path)
    if in_modal?
      tag.button("Cancel", type: "button", class: "btn-reset", onclick: "this.closest('dialog').close()")
    else
      link_to "Cancel", path, class: "btn-reset"
    end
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
    archive: '<rect x="3" y="4" width="18" height="5" rx="1"/><path d="M5 9v10a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V9"/><path d="M10 13h4"/>',
    plus:    '<path d="M12 5v14M5 12h14"/>',
    lock:    '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
    person:  '<circle cx="12" cy="8" r="3.6"/><path d="M5 20a7 7 0 0 1 14 0"/>',
    # Top menu
    chores:    '<rect x="3.5" y="3.5" width="17" height="17" rx="4"/><path d="M8 12.5l2.8 2.8L16.5 9.5"/>',
    dashboard: '<path d="M4 20h16"/><path d="M7 16v-5"/><path d="M12 16V6"/><path d="M17 16v-8"/>',
    library:   '<path d="M4 19.5V5a2 2 0 0 1 2-2h13v15H6a2 2 0 0 0-2 2z"/><path d="M6 21h13v-3"/><path d="M9 7h6"/>',
    list:      '<path d="M9 6h11M9 12h11M9 18h11"/><path d="M4.5 6h.01M4.5 12h.01M4.5 18h.01" stroke-width="3"/>',
    family:    '<circle cx="9" cy="8" r="3.2"/><path d="M3 20a6 6 0 0 1 12 0"/><circle cx="17" cy="9.5" r="2.4"/><path d="M15.5 14.6A4.6 4.6 0 0 1 21 19"/>'
  }.freeze

  # The small icon in front of a chore's name: a book for a Library chore,
  # a person for a Personal (your own) chore.
  def chore_type_icon(chore)
    type_icon(chore.source)
  end

  # Same icon from just the type: "library" or "personal".
  def type_icon(source)
    label = "#{Chore::SOURCES[source]} chore"
    tag.span(class: "type-icon type-icon--#{source}", title: label) do
      safe_join([icon(source == "library" ? :library : :person), tag.span(label, class: "visually-hidden")])
    end
  end

  def icon(name)
    tag.svg(ICONS.fetch(name).html_safe, class: "icon", viewBox: "0 0 24 24",
            "aria-hidden": "true", focusable: "false")
  end
end
