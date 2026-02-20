# frozen_string_literal: true

module Truelist
  class AccountInfo
    attr_reader :email, :plan, :credits

    def initialize(email:, plan:, credits:)
      @email = email
      @plan = plan
      @credits = credits
      freeze
    end
  end
end
