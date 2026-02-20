# frozen_string_literal: true

RSpec.describe Truelist::AccountInfo do
  subject(:account) do
    described_class.new(
      email: 'you@company.com',
      plan: 'Pro',
      credits: 9542
    )
  end

  describe 'attributes' do
    it 'returns the email' do
      expect(account.email).to eq('you@company.com')
    end

    it 'returns the plan' do
      expect(account.plan).to eq('Pro')
    end

    it 'returns the credits' do
      expect(account.credits).to eq(9542)
    end
  end

  describe 'frozen' do
    it 'is frozen after initialization' do
      expect(account).to be_frozen
    end
  end
end
