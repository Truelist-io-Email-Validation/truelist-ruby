# frozen_string_literal: true

module Truelist
  class Result
    attr_reader :email, :state, :sub_state, :suggestion, :free_email, :role, :disposable, :error

    def initialize(email:, state:, sub_state: nil, suggestion: nil, free_email: false, role: false, disposable: false,
                   error: false)
      @email = email
      @state = state.to_s
      @sub_state = sub_state&.to_s
      @suggestion = suggestion
      @free_email = free_email
      @role = role
      @disposable = disposable
      @error = error
      freeze
    end

    def valid?(allow_risky: false)
      return %w[valid risky].include?(state) if allow_risky

      state == 'valid'
    end

    def deliverable?(allow_risky: true)
      valid?(allow_risky: allow_risky)
    end

    def invalid?
      state == 'invalid'
    end

    def risky?
      state == 'risky'
    end

    def unknown?
      state == 'unknown'
    end

    def free_email?
      @free_email
    end

    def role?
      @role
    end

    def disposable?
      @disposable
    end

    def error?
      @error
    end
  end
end
