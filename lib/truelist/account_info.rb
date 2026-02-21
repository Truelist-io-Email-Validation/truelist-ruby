# frozen_string_literal: true

module Truelist
  class AccountInfo
    attr_reader :email, :name, :uuid, :time_zone, :is_admin_role, :payment_plan

    def initialize(email:, name:, uuid:, time_zone:, is_admin_role:, payment_plan:)
      @email = email
      @name = name
      @uuid = uuid
      @time_zone = time_zone
      @is_admin_role = is_admin_role
      @payment_plan = payment_plan
      freeze
    end

    def admin?
      @is_admin_role
    end
  end
end
