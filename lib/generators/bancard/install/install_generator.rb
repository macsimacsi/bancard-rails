# frozen_string_literal: true

require "rails/generators"

module Bancard
  module Generators
    # rails generate bancard:install
    class InstallGenerator < ::Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      def copy_initializer
        template "bancard.rb", "config/initializers/bancard.rb"
      end

      def mount_engine
        route 'mount Bancard::Engine => "/bancard"'
      end
    end
  end
end
