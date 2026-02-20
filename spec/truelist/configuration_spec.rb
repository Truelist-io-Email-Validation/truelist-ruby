# frozen_string_literal: true

RSpec.describe Truelist::Configuration do
  subject(:config) { described_class.new }

  describe 'defaults' do
    it 'has nil api_key by default' do
      allow(ENV).to receive(:fetch).with('TRUELIST_API_KEY', nil).and_return(nil)
      fresh_config = described_class.new
      expect(fresh_config.api_key).to be_nil
    end

    it 'has the correct base_url' do
      expect(config.base_url).to eq('https://api.truelist.io')
    end

    it 'has a 10-second timeout' do
      expect(config.timeout).to eq(10)
    end

    it 'has max_retries of 2' do
      expect(config.max_retries).to eq(2)
    end

    it 'does not raise on error by default' do
      expect(config.raise_on_error).to be(false)
    end
  end

  describe '#api_key!' do
    it 'returns the api_key when set' do
      config.api_key = 'my_key'
      expect(config.api_key!).to eq('my_key')
    end

    it 'raises Truelist::AuthenticationError when api_key is nil' do
      config.api_key = nil
      expect { config.api_key! }.to raise_error(Truelist::AuthenticationError, /API key is not configured/)
    end
  end

  describe 'Truelist.configure' do
    it 'yields the configuration' do
      Truelist.configure do |c|
        c.api_key = 'configured_key'
        c.timeout = 30
        c.max_retries = 5
      end

      expect(Truelist.configuration.api_key).to eq('configured_key')
      expect(Truelist.configuration.timeout).to eq(30)
      expect(Truelist.configuration.max_retries).to eq(5)
    end
  end

  describe 'Truelist.reset_configuration!' do
    it 'resets to defaults' do
      Truelist.configure { |c| c.timeout = 99 }
      Truelist.reset_configuration!
      expect(Truelist.configuration.timeout).to eq(10)
    end
  end
end
