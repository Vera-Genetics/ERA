require "sidekiq"
require "sidekiq-cron"


unless Rails.env.headless?
  Sidekiq.configure_server do |config|
    config.on(:startup) do
      schedule_file = Rails.root.join("config", "scheduled_tasks.yml")

      if File.exist?(schedule_file) && Rails.env.production?
        schedule = YAML.load_file(schedule_file)

        # Schedules live in Redis, so a task deleted from the file would go on running.
        # load_from_hash! does not cover this: it skips entries that were saved without
        # source "schedule", as all of ERA's were.
        (Sidekiq::Cron::Job.all.map(&:name) - schedule.keys).each do |name|
          Sidekiq::Cron::Job.destroy(name)
        end
        Sidekiq::Cron::Job.load_from_hash(schedule)
      end
    end
  end
end
