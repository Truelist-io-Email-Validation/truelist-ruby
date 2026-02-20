# frozen_string_literal: true

module Truelist
  class Error < StandardError; end

  class AuthenticationError < Error; end

  class RateLimitError < Error; end

  class ApiError < Error
    attr_reader :status, :body

    def initialize(message = nil, status: nil, body: nil)
      @status = status
      @body = body
      super(message)
    end
  end
end
