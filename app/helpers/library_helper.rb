module LibraryHelper
  # A unique id for a library row's "In your chores" cell, so "+ Add" can
  # update just that cell, e.g. "library-weekly-child-vacuum-bedroom".
  def library_cell_id(row)
    "library-#{row[:frequency]}-#{row[:role]}-#{row[:name].parameterize}"
  end
end
