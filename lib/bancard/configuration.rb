# frozen_string_literal: true

module Bancard
  # Configuración global. Ver README para los valores por defecto.
  class Configuration
    VPOS_URLS = {
      staging: "https://vpos.infonet.com.py:8888",
      production: "https://vpos.infonet.com.py"
    }.freeze

    QR_URLS = {
      production: "https://comercios.bancard.com.py"
    }.freeze

    attr_accessor :public_key, :private_key, :environment, :open_timeout, :read_timeout,
                  :qr_public_key, :qr_private_key, :commerce_code, :commerce_branch,
                  :vpos_url, :qr_url, :logger, :on_confirmation

    def initialize
      @environment = :staging
      @open_timeout = 10
      @read_timeout = 30
    end

    def vpos_base_url
      vpos_url || VPOS_URLS.fetch(environment.to_sym) do
        raise ConfigurationError, "Entorno desconocido: #{environment.inspect} (usá :staging o :production)"
      end
    end

    # Bancard no publica un host de staging para QR: configurá `qr_url` si te dieron uno.
    def qr_base_url
      qr_url || QR_URLS.fetch(:production)
    end

    def staging?
      environment.to_sym == :staging
    end

    def require!(*names)
      missing = names.select { |name| public_send(name).to_s.empty? }
      return if missing.empty?

      raise ConfigurationError, "Falta configurar Bancard: #{missing.join(', ')}"
    end
  end
end
