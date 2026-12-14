# The cookie that remembers who's picked and which parents are unlocked.
# bin/demo uses its own name, so the demo (port 3001) and your real app
# (port 3000) don't share a sign-in: browsers share cookies across ports.
Rails.application.config.session_store :cookie_store,
  key: ENV.fetch("SESSION_COOKIE", "_chores_session")
