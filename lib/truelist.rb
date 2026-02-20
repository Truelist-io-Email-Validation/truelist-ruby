# frozen_string_literal: true

require_relative 'truelist/version'
require_relative 'truelist/errors'
require_relative 'truelist/configuration'
require_relative 'truelist/result'
require_relative 'truelist/account_info'
require_relative 'truelist/client'

module Truelist
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset_configuration!
      @configuration = Configuration.new
    end

    def validate(email)
      Client.new.validate(email)
    end

    def form_validate(email)
      Client.new.form_validate(email)
    end
  end
end
