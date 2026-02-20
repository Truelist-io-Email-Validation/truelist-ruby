# frozen_string_literal: true

RSpec.describe Truelist::Configuration do
  subject(:config) { described_class.new }

  describe 'defaults' do
    it 'has nil api_key by default' do
      allow(ENV).to receive(:fetch).with('TRUELIST_API_KEY', nil).and_return(nil)
      allow(ENV).to receive(:fetch).with('TRUELIST_FORM_API_KEY', nil).and_return(nil)
      fresh_config = described_class.new
      expect(fresh_config.api_key).to be_nil
    end

    it 'has nil form_api_key by default' do
      allow(ENV).to receive(:fetch).with('TRUELIST_API_KEY', nil).and_return(nil)
      allow(ENV).to receive(:fetch).with('TRUELIST_FORM_API_KEY', nil).and_return(nil)
      fresh_config = described_class.new
      expect(fresh_config.form_api_key).to be_nil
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

  describe '#form_api_key!' do
    it 'returns the form_api_key when set' do
      config.form_api_key = 'my_form_key'
      expect(config.form_api_key!).to eq('my_form_key')
    end

    it 'falls back to api_key when form_api_key is nil' do
      config.form_api_key = nil
      config.api_key = 'my_api_key'
      expect(config.form_api_key!).to eq('my_api_key')
    end

    it 'raises Truelist::AuthenticationError when both keys are nil' do
      config.form_api_key = nil
      config.api_key = nil
      expect { config.form_api_key! }.to raise_error(Truelist::AuthenticationError, /form API key is not configured/)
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
