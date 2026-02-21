# frozen_string_literal: true

RSpec.describe Truelist::AccountInfo do
  subject(:account) do
    described_class.new(
      email: 'team@company.com',
      name: 'Team Lead',
      uuid: 'a3828d19-1234-5678-9abc-def012345678',
      time_zone: 'America/New_York',
      is_admin_role: true,
      payment_plan: 'pro'
    )
  end

  describe 'attributes' do
    it 'returns the email' do
      expect(account.email).to eq('team@company.com')
    end

    it 'returns the name' do
      expect(account.name).to eq('Team Lead')
    end

    it 'returns the uuid' do
      expect(account.uuid).to eq('a3828d19-1234-5678-9abc-def012345678')
    end

    it 'returns the time_zone' do
      expect(account.time_zone).to eq('America/New_York')
    end

    it 'returns the is_admin_role' do
      expect(account.is_admin_role).to be(true)
    end

    it 'returns the payment_plan' do
      expect(account.payment_plan).to eq('pro')
    end
  end

  describe '#admin?' do
    it 'returns true when is_admin_role is true' do
      expect(account.admin?).to be(true)
    end

    it 'returns false when is_admin_role is false' do
      non_admin = described_class.new(
        email: 'user@company.com',
        name: 'User',
        uuid: 'b4928d19-1234-5678-9abc-def012345678',
        time_zone: 'America/New_York',
        is_admin_role: false,
        payment_plan: 'pro'
      )
      expect(non_admin.admin?).to be(false)
    end
  end

  describe 'frozen' do
    it 'is frozen after initialization' do
      expect(account).to be_frozen
    end
  end
end
