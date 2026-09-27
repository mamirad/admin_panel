require_relative "production"

Rails.application.configure do
  config.enable_reloading = true
  config.eager_load = false
  config.public_file_server.enabled = true
  config.cache_store = :memory_store
  config.active_job.queue_adapter = :inline
  config.log_level = :info
end