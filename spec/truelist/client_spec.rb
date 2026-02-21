# frozen_string_literal: true

RSpec.describe Truelist::Client do
  subject(:client) { described_class.new }

  let(:verify_url) { 'https://api.truelist.io/api/v1/verify_inline' }
  let(:account_url) { 'https://api.truelist.io/me' }

  let(:valid_response) do
    {
      emails: [{
        address: 'user@example.com',
        domain: 'example.com',
        canonical: 'user',
        mx_record: nil,
        first_name: nil,
        last_name: nil,
        email_state: 'ok',
        email_sub_state: 'email_ok',
        verified_at: '2026-02-21T10:00:00.000Z',
        did_you_mean: nil
      }]
    }.to_json
  end

  let(:invalid_response) do
    {
      emails: [{
        address: 'bad@example.com',
        domain: 'example.com',
        canonical: 'bad',
        mx_record: nil,
        first_name: nil,
        last_name: nil,
        email_state: 'email_invalid',
        email_sub_state: 'failed_smtp_check',
        verified_at: '2026-02-21T10:00:00.000Z',
        did_you_mean: nil
      }]
    }.to_json
  end

  let(:accept_all_response) do
    {
      emails: [{
        address: 'info@example.com',
        domain: 'example.com',
        canonical: 'info',
        mx_record: nil,
        first_name: nil,
        last_name: nil,
        email_state: 'accept_all',
        email_sub_state: 'email_ok',
        verified_at: '2026-02-21T10:00:00.000Z',
        did_you_mean: nil
      }]
    }.to_json
  end

  let(:account_response) do
    {
      email: 'team@company.com',
      name: 'Team Lead',
      uuid: 'a3828d19-1234-5678-9abc-def012345678',
      time_zone: 'America/New_York',
      is_admin_role: true,
      token: 'test_token',
      api_keys: [],
      account: {
        name: 'Company Inc',
        payment_plan: 'pro',
        users: []
      }
    }.to_json
  end

  describe '#validate' do
    context 'with a valid email' do
      before do
        stub_request(:post, "#{verify_url}?email=user%40example.com")
          .with(headers: { 'Authorization' => 'Bearer test_api_key' })
          .to_return(status: 200, body: valid_response)
      end

      it 'returns a valid result' do
        result = client.validate('user@example.com')

        expect(result).to be_a(Truelist::Result)
        expect(result.state).to eq('ok')
        expect(result.sub_state).to eq('email_ok')
        expect(result.valid?).to be(true)
      end

      it 'maps API fields to SDK fields' do
        result = client.validate('user@example.com')

        expect(result.email).to eq('user@example.com')
        expect(result.domain).to eq('example.com')
        expect(result.canonical).to eq('user')
        expect(result.verified_at).to eq('2026-02-21T10:00:00.000Z')
      end
    end

    context 'with an invalid email' do
      before do
        stub_request(:post, "#{verify_url}?email=bad%40example.com")
          .to_return(status: 200, body: invalid_response)
      end

      it 'returns an invalid result' do
        result = client.validate('bad@example.com')

        expect(result.state).to eq('email_invalid')
        expect(result.sub_state).to eq('failed_smtp_check')
        expect(result.invalid?).to be(true)
      end
    end

    context 'with an accept_all email' do
      before do
        stub_request(:post, "#{verify_url}?email=info%40example.com")
          .to_return(status: 200, body: accept_all_response)
      end

      it 'returns an accept_all result' do
        result = client.validate('info@example.com')

        expect(result.state).to eq('accept_all')
        expect(result.accept_all?).to be(true)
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
        expect(account.email).to eq('team@company.com')
        expect(account.name).to eq('Team Lead')
        expect(account.uuid).to eq('a3828d19-1234-5678-9abc-def012345678')
        expect(account.time_zone).to eq('America/New_York')
        expect(account.is_admin_role).to be(true)
        expect(account.payment_plan).to eq('pro')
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

      stub_request(:post, /verify_inline/)

      expect do
        client.validate('user@example.com')
      end.to raise_error(Truelist::AuthenticationError, /API key is not configured/)
    end

    context 'with raise_on_error disabled (default)' do
      it 'returns unknown with error flag on timeout' do
        stub_request(:post, /verify_inline/).to_timeout

        result = client.validate('user@example.com')

        expect(result.unknown?).to be(true)
        expect(result.error?).to be(true)
        expect(result.email).to eq('user@example.com')
      end

      it 'returns unknown with error flag on 500 error' do
        stub_request(:post, /verify_inline/)
          .to_return(status: 500, body: 'Internal Server Error')

        result = client.validate('user@example.com')

        expect(result.unknown?).to be(true)
        expect(result.error?).to be(true)
      end

      it 'returns unknown with error flag on 429 rate limit' do
        stub_request(:post, /verify_inline/)
          .to_return(status: 429, body: 'Rate limit exceeded')

        result = client.validate('user@example.com')

        expect(result.unknown?).to be(true)
        expect(result.error?).to be(true)
      end

      it 'raises AuthenticationError on 401 even with raise_on_error disabled' do
        stub_request(:post, /verify_inline/)
          .to_return(status: 401, body: 'Unauthorized')

        expect { client.validate('user@example.com') }.to raise_error(Truelist::AuthenticationError)
      end

      it 'returns unknown with error flag on malformed JSON' do
        stub_request(:post, /verify_inline/)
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
        stub_request(:post, /verify_inline/).to_timeout

        expect { client.validate('user@example.com') }.to raise_error(StandardError)
      end

      it 'raises RateLimitError on 429' do
        stub_request(:post, /verify_inline/)
          .to_return(status: 429, body: 'Rate limit exceeded')

        expect { client.validate('user@example.com') }.to raise_error(Truelist::RateLimitError)
      end

      it 'raises AuthenticationError on 401' do
        stub_request(:post, /verify_inline/)
          .to_return(status: 401, body: 'Unauthorized')

        expect { client.validate('user@example.com') }.to raise_error(Truelist::AuthenticationError)
      end

      it 'raises ApiError on 500' do
        stub_request(:post, /verify_inline/)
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
      stub_request(:post, /verify_inline/)
        .to_return(status: 429, body: 'Rate limit exceeded')
        .then
        .to_return(status: 200, body: valid_response)

      result = client.validate('user@example.com')

      expect(result.state).to eq('ok')
    end

    it 'retries on 500 and succeeds' do
      stub_request(:post, /verify_inline/)
        .to_return(status: 500, body: 'Server Error')
        .then
        .to_return(status: 200, body: valid_response)

      result = client.validate('user@example.com')

      expect(result.state).to eq('ok')
    end

    it 'gives up after max retries' do
      stub_request(:post, /verify_inline/)
        .to_return(status: 429, body: 'Rate limit exceeded')

      result = client.validate('user@example.com')

      expect(result.unknown?).to be(true)
      expect(result.error?).to be(true)
    end

    it 'does not retry on 401' do
      stub_request(:post, /verify_inline/)
        .to_return(status: 401, body: 'Unauthorized')

      expect { client.validate('user@example.com') }.to raise_error(Truelist::AuthenticationError)
    end
  end

  describe 'per-instance configuration' do
    it 'uses api_key passed to constructor' do
      stub_request(:post, /verify_inline/)
        .with(headers: { 'Authorization' => 'Bearer custom_key' })
        .to_return(status: 200, body: valid_response)

      custom_client = described_class.new(api_key: 'custom_key')
      result = custom_client.validate('user@example.com')

      expect(result.state).to eq('ok')
    end

    it 'uses base_url passed to constructor' do
      stub_request(:post, /custom\.api\.com.*verify_inline/)
        .to_return(status: 200, body: valid_response)

      custom_client = described_class.new(base_url: 'https://custom.api.com')
      result = custom_client.validate('user@example.com')

      expect(result.state).to eq('ok')
    end
  end

  describe 'request format' do
    before do
      stub_request(:post, /verify_inline/)
        .to_return(status: 200, body: valid_response)
    end

    it 'sends the correct headers' do
      client.validate('user@example.com')

      expect(a_request(:post, /verify_inline/).with(
               headers: {
                 'Authorization' => 'Bearer test_api_key',
                 'Content-Type' => 'application/json',
                 'Accept' => 'application/json',
                 'User-Agent' => "truelist-ruby/#{Truelist::VERSION}"
               }
             )).to have_been_made.once
    end

    it 'sends email as query parameter' do
      client.validate('user@example.com')

      expect(a_request(:post, "#{verify_url}?email=user%40example.com")).to have_been_made.once
    end

    it 'does not send a request body' do
      client.validate('user@example.com')

      expect(a_request(:post, /verify_inline/).with(body: nil)).to have_been_made.once
    end
  end
end
