# frozen_string_literal: true

module Truelist
  class Configuration
    attr_accessor :api_key, :form_api_key, :base_url, :timeout, :max_retries, :raise_on_error

    def initialize
      @api_key = ENV.fetch('TRUELIST_API_KEY', nil)
      @form_api_key = ENV.fetch('TRUELIST_FORM_API_KEY', nil)
      @base_url = 'https://api.truelist.io'
      @timeout = 10
      @max_retries = 2
      @raise_on_error = false
    end

    def api_key!
      api_key || raise(Truelist::AuthenticationError,
                       'Truelist API key is not configured. Set TRUELIST_API_KEY or use Truelist.configure.')
    end

    def form_api_key!
      form_api_key || api_key || raise(Truelist::AuthenticationError,
                                       'Truelist form API key is not configured. ' \
                                       'Set TRUELIST_FORM_API_KEY or use Truelist.configure.')
    end
  end
end
