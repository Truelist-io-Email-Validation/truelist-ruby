# frozen_string_literal: true

RSpec.describe Truelist::Client do
  subject(:client) { described_class.new }

  let(:verify_url) { 'https://api.truelist.io/api/v1/verify' }
  let(:form_verify_url) { 'https://api.truelist.io/api/v1/form_verify' }
  let(:account_url) { 'https://api.truelist.io/api/v1/account' }

  let(:valid_response) do
    {
      state: 'valid',
      sub_state: 'ok',
      suggestion: nil,
      free_email: false,
      role: false,
      disposable: false
    }.to_json
  end

  let(:invalid_response) do
    {
      state: 'invalid',
      sub_state: 'failed_no_mailbox',
      suggestion: nil,
      free_email: false,
      role: false,
      disposable: false
    }.to_json
  end

  let(:risky_response) do
    {
      state: 'risky',
      sub_state: 'accept_all',
      suggestion: nil,
      free_email: false,
      role: false,
      disposable: false
    }.to_json
  end

  let(:account_response) do
    {
      email: 'you@company.com',
      plan: 'Pro',
      credits: 9542
    }.to_json
  end

  describe '#validate' do
    context 'with a valid email' do
      before do
        stub_request(:post, verify_url)
          .with(
            body: { email: 'user@example.com' }.to_json,
            headers: { 'Authorization' => 'Bearer test_api_key' }
          )
          .to_return(status: 200, body: valid_response)
      end

      it 'returns a valid result' do
        result = client.validate('user@example.com')

        expect(result).to be_a(Truelist::Result)
        expect(result.state).to eq('valid')
        expect(result.sub_state).to eq('ok')
        expect(result.valid?).to be(true)
      end
    end

    context 'with an invalid email' do
      before do
        stub_request(:post, verify_url)
          .to_return(status: 200, body: invalid_response)
      end

      it 'returns an invalid result' do
        result = client.validate('bad@example.com')

        expect(result.state).to eq('invalid')
        expect(result.sub_state).to eq('failed_no_mailbox')
        expect(result.invalid?).to be(true)
      end
    end

    context 'with a risky email' do
      before do
        stub_request(:post, verify_url)
          .to_return(status: 200, body: risky_response)
      end

      it 'returns a risky result' do
        result = client.validate('info@example.com')

        expect(result.state).to eq('risky')
        expect(result.risky?).to be(true)
      end
    end
  end

  describe '#form_validate' do
    context 'with default api_key (no form_api_key configured)' do
      before do
        stub_request(:post, form_verify_url)
          .with(
            body: { email: 'user@example.com' }.to_json,
            headers: { 'Authorization' => 'Bearer test_api_key' }
          )
          .to_return(status: 200, body: valid_response)
      end

      it 'falls back to api_key when form_api_key is not set' do
        result = client.form_validate('user@example.com')

        expect(result).to be_a(Truelist::Result)
        expect(result.state).to eq('valid')
        expect(result.valid?).to be(true)
      end
    end

    context 'with form_api_key configured globally' do
      before do
        Truelist.configure { |c| c.form_api_key = 'test_form_key' }

        stub_request(:post, form_verify_url)
          .with(
            body: { email: 'user@example.com' }.to_json,
            headers: { 'Authorization' => 'Bearer test_form_key' }
          )
          .to_return(status: 200, body: valid_response)
      end

      it 'uses the form_api_key from configuration' do
        result = client.form_validate('user@example.com')

        expect(result).to be_a(Truelist::Result)
        expect(result.state).to eq('valid')
      end
    end

    context 'with form_api_key passed to constructor' do
      let(:form_client) { described_class.new(form_api_key: 'instance_form_key') }

      before do
        stub_request(:post, form_verify_url)
          .with(
            body: { email: 'user@example.com' }.to_json,
            headers: { 'Authorization' => 'Bearer instance_form_key' }
          )
          .to_return(status: 200, body: valid_response)
      end

      it 'uses the per-instance form_api_key' do
        result = form_client.form_validate('user@example.com')

        expect(result).to be_a(Truelist::Result)
        expect(result.state).to eq('valid')
      end
    end

    context 'with an invalid email' do
      before do
        stub_request(:post, form_verify_url)
          .to_return(status: 200, body: invalid_response)
      end

      it 'returns an invalid result' do
        result = client.form_validate('bad@example.com')

        expect(result.state).to eq('invalid')
        expect(result.invalid?).to be(true)
      end
    end

    context 'with error responses' do
      it 'raises AuthenticationError on 401' do
        stub_request(:post, form_verify_url)
          .to_return(status: 401, body: 'Unauthorized')

        expect { client.form_validate('user@example.com') }.to raise_error(Truelist::AuthenticationError)
      end

      it 'returns unknown with error flag on timeout' do
        stub_request(:post, form_verify_url).to_timeout

        result = client.form_validate('user@example.com')

        expect(result.unknown?).to be(true)
        expect(result.error?).to be(true)
      end
    end
  end

  describe '#account' do
    context 'with a successful response' do
      before do
        stub_request(:get, account_url)
          .with(headers: { 'Authorization' => 'Bearer test_api_key' })
          .to_return(status: 200, body: account_response)
      end

      it 'returns account info' do
        account = client.account

        expect(account).to be_a(Truelist::AccountInfo)
        expect(account.email).to eq('you@company.com')
        expect(account.plan).to eq('Pro')
        expect(account.credits).to eq(9542)
      end
    end

    context 'with raise_on_error disabled (default)' do
      it 'returns nil on timeout' do
        stub_request(:get, account_url).to_timeout

        expect(client.account).to be_nil
      end

      it 'returns nil on 500 error' do
        stub_request(:get, account_url)
          .to_return(status: 500, body: 'Internal Server Error')

        expect(client.account).to be_nil
      end

      it 'returns nil on 429 rate limit' do
        stub_request(:get, account_url)
          .to_return(status: 429, body: 'Rate limit exceeded')

        expect(client.account).to be_nil
      end

      it 'raises AuthenticationError on 401 even with raise_on_error disabled' do
        stub_request(:get, account_url)
          .to_return(status: 401, body: 'Unauthorized')

        expect { client.account }.to raise_error(Truelist::AuthenticationError)
      end
    end

    context 'with raise_on_error enabled' do
      before do
        Truelist.configuration.raise_on_error = true
      end

      it 'raises on timeout' do
        stub_request(:get, account_url).to_timeout

        expect { client.account }.to raise_error(StandardError)
      end

      it 'raises RateLimitError on 429' do
        stub_request(:get, account_url)
          .to_return(status: 429, body: 'Rate limit exceeded')

        expect { client.account }.to raise_error(Truelist::RateLimitError)
      end

      it 'raises ApiError on 500' do
        stub_request(:get, account_url)
          .to_return(status: 500, body: 'Internal Server Error')

        expect { client.account }.to raise_error(Truelist::ApiError)
      end

      it 'raises AuthenticationError on 401' do
        stub_request(:get, account_url)
          .to_return(status: 401, body: 'Unauthorized')

        expect { client.account }.to raise_error(Truelist::AuthenticationError)
      end
    end
  end

  describe 'error handling' do
    it 'raises when API key is missing regardless of raise_on_error setting' do
      Truelist.configuration.api_key = nil
      Truelist.configuration.raise_on_error = false

      stub_request(:post, verify_url)

      expect do
        client.validate('user@example.com')
      end.to raise_error(Truelist::AuthenticationError, /API key is not configured/)
    end

    context 'with raise_on_error disabled (default)' do
      it 'returns unknown with error flag on timeout' do
        stub_request(:post, verify_url).to_timeout

        result = client.validate('user@example.com')

        expect(result.unknown?).to be(true)
        expect(result.error?).to be(true)
        expect(result.email).to eq('user@example.com')
      end

      it 'returns unknown with error flag on 500 error' do
        stub_request(:post, verify_url)
          .to_return(status: 500, body: 'Internal Server Error')

        result = client.validate('user@example.com')

        expect(result.unknown?).to be(true)
        expect(result.error?).to be(true)
      end

      it 'returns unknown with error flag on 429 rate limit' do
        stub_request(:post, verify_url)
          .to_return(status: 429, body: 'Rate limit exceeded')

        result = client.validate('user@example.com')

        expect(result.unknown?).to be(true)
        expect(result.error?).to be(true)
      end

      it 'raises AuthenticationError on 401 even with raise_on_error disabled' do
        stub_request(:post, verify_url)
          .to_return(status: 401, body: 'Unauthorized')

        expect { client.validate('user@example.com') }.to raise_error(Truelist::AuthenticationError)
      end

      it 'returns unknown with error flag on malformed JSON' do
        stub_request(:post, verify_url)
          .to_return(status: 200, body: 'not json')

        result = client.validate('user@example.com')

        expect(result.unknown?).to be(true)
        expect(result.error?).to be(true)
      end
    end

    context 'with raise_on_error enabled' do
      before do
        Truelist.configuration.raise_on_error = true
      end

      it 'raises on timeout' do
        stub_request(:post, verify_url).to_timeout

        expect { client.validate('user@example.com') }.to raise_error(StandardError)
      end

      it 'raises RateLimitError on 429' do
        stub_request(:post, verify_url)
          .to_return(status: 429, body: 'Rate limit exceeded')

        expect { client.validate('user@example.com') }.to raise_error(Truelist::RateLimitError)
      end

      it 'raises AuthenticationError on 401' do
        stub_request(:post, verify_url)
          .to_return(status: 401, body: 'Unauthorized')

        expect { client.validate('user@example.com') }.to raise_error(Truelist::AuthenticationError)
      end

      it 'raises ApiError on 500' do
        stub_request(:post, verify_url)
          .to_return(status: 500, body: 'Internal Server Error')

        expect { client.validate('user@example.com') }.to raise_error(Truelist::ApiError)
      end
    end
  end

  describe 'retries' do
    before do
      Truelist.configuration.max_retries = 2
    end

    it 'retries on 429 and succeeds' do
      stub_request(:post, verify_url)
        .to_return(status: 429, body: 'Rate limit exceeded')
        .then
        .to_return(status: 200, body: valid_response)

      result = client.validate('user@example.com')

      expect(result.state).to eq('valid')
      expect(a_request(:post, verify_url)).to have_been_made.twice
    end

    it 'retries on 500 and succeeds' do
      stub_request(:post, verify_url)
        .to_return(status: 500, body: 'Server Error')
        .then
        .to_return(status: 200, body: valid_response)

      result = client.validate('user@example.com')

      expect(result.state).to eq('valid')
      expect(a_request(:post, verify_url)).to have_been_made.twice
    end

    it 'gives up after max retries' do
      stub_request(:post, verify_url)
        .to_return(status: 429, body: 'Rate limit exceeded')

      result = client.validate('user@example.com')

      expect(result.unknown?).to be(true)
      expect(result.error?).to be(true)
      expect(a_request(:post, verify_url)).to have_been_made.times(3)
    end

    it 'does not retry on 401' do
      stub_request(:post, verify_url)
        .to_return(status: 401, body: 'Unauthorized')

      expect { client.validate('user@example.com') }.to raise_error(Truelist::AuthenticationError)
      expect(a_request(:post, verify_url)).to have_been_made.once
    end
  end

  describe 'per-instance configuration' do
    it 'uses api_key passed to constructor' do
      stub_request(:post, verify_url)
        .with(headers: { 'Authorization' => 'Bearer custom_key' })
        .to_return(status: 200, body: valid_response)

      custom_client = described_class.new(api_key: 'custom_key')
      result = custom_client.validate('user@example.com')

      expect(result.state).to eq('valid')
    end

    it 'uses base_url passed to constructor' do
      custom_url = 'https://custom.api.com/api/v1/verify'
      stub_request(:post, custom_url)
        .to_return(status: 200, body: valid_response)

      custom_client = described_class.new(base_url: 'https://custom.api.com')
      result = custom_client.validate('user@example.com')

      expect(result.state).to eq('valid')
    end
  end

  describe 'request format' do
    before do
      stub_request(:post, verify_url)
        .to_return(status: 200, body: valid_response)
    end

    it 'sends the correct headers' do
      client.validate('user@example.com')

      expect(a_request(:post, verify_url).with(
               headers: {
                 'Authorization' => 'Bearer test_api_key',
                 'Content-Type' => 'application/json',
                 'Accept' => 'application/json',
                 'User-Agent' => "truelist-ruby/#{Truelist::VERSION}"
               }
             )).to have_been_made.once
    end

    it 'sends the email in the request body' do
      client.validate('user@example.com')

      expect(a_request(:post, verify_url).with(
               body: { email: 'user@example.com' }.to_json
             )).to have_been_made.once
    end
  end
end
