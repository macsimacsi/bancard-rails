# frozen_string_literal: true

require_relative "lib/bancard/version"

Gem::Specification.new do |spec|
  spec.name = "bancard-rails"
  spec.version = Bancard::VERSION
  spec.authors = ["Maxi"]
  spec.summary = "Integración de Bancard (vPOS 0.3 y QR) para Ruby on Rails"
  spec.description = "Cliente de Bancard vPOS (single_buy, confirmaciones, rollback, catastro de tarjetas, " \
                     "charge, preautorizaciones) y Bancard QR, con un Rails engine para recibir confirmaciones."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1"

  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*", "app/**/*", "config/**/*", "README.md", "LICENSE", "CHANGELOG.md"]
  spec.require_paths = ["lib"]

  spec.add_dependency "base64"
end
