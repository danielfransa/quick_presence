require_relative "boot"

require "rails/all"

# CS50 AI assistance disclosure: AI tools assisted with drafting, refactoring,
# debugging, and documenting portions of the application's code. The project
# owner defined the requirements and architecture, made the design and privacy
# decisions, reviewed the generated suggestions, and remains responsible for
# the implementation and its tests.

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module QuickPresence
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    config.time_zone = "America/Sao_Paulo"
    config.i18n.available_locales = [ :en, :"pt-BR" ]
    config.i18n.default_locale = :en
    config.i18n.fallbacks = [ :en ]
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
