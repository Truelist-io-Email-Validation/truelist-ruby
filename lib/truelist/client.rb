# frozen_string_literal: true

require 'net/http'
require 'uri'
require 'json'

module Truelist
  class Client
    def initialize(api_key: nil, **options)
      @api_key = api_key
      @base_url = options[:base_url]
      @timeout = options[:timeout]
      @max_retries = options[:max_retries]
      @raise_on_error = options[:raise_on_error]
    end

    def validate(email)
      uri = URI("#{base_url}/api/v1/verify_inline?email=#{URI.encode_www_form_component(email)}")

      response = request_with_retries(:post, uri)
      parse_validation_response(email, response)
    rescue Truelist::AuthenticationError
      raise
    rescue StandardError => e
      handle_error(email, e)
    end

    def account
      uri = URI("#{base_url}/me")

      response = request_with_retries(:get, uri)
      parse_account_response(response)
    rescue Truelist::AuthenticationError
      raise
    rescue StandardError
      raise if raise_on_error?

      nil
    end

    private

    def config = Truelist.configuration
    def api_key = @api_key || config.api_key!
    def base_url = @base_url || config.base_url
    def timeout = @timeout || config.timeout
    def max_retries = @max_retries || config.max_retries

    def raise_on_error?
      return @raise_on_error unless @raise_on_error.nil?

      config.raise_on_error
    end

    def request_with_retries(method, uri, auth_key: nil)
      retries = 0
      key = auth_key || api_key

      loop do
        response = perform_request(method, uri, auth_key: key)
        check_authentication!(response)

        return response if response.code.to_i < 429 || retries >= max_retries

        if retryable_status?(response.code.to_i)
          retries += 1
          sleep(backoff_delay(retries))
          next
        end

        return response
      end
    end

    def check_authentication!(response)
      return unless response.code.to_i == 401

      raise Truelist::AuthenticationError, 'Invalid API key. Check your Truelist API key configuration.'
    end

    def retryable_status?(status)
      status == 429 || status >= 500
    end

    def backoff_delay(retry_count)
      (2**retry_count) * 0.1
    end

    def perform_request(method, uri, auth_key: nil)
      http = build_http(uri)

      request = build_request(method, uri, auth_key: auth_key || api_key)
      http.request(request)
    end

    def build_http(uri)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == 'https'
      http.open_timeout = timeout
      http.read_timeout = timeout
      http
    end

    def build_request(method, uri, auth_key: nil)
      request = case method
                when :get then Net::HTTP::Get.new(uri)
                when :post then Net::HTTP::Post.new(uri)
                end

      request['Authorization'] = "Bearer #{auth_key || api_key}"
      request['Content-Type'] = 'application/json'
      request['Accept'] = 'application/json'
      request['User-Agent'] = "truelist-ruby/#{Truelist::VERSION}"

      request
    end

    def parse_validation_response(email, response)
      status = response.code.to_i

      case status
      when 200
        parse_success(email, response.body)
      when 429
        handle_error(email, Truelist::RateLimitError.new('Rate limit exceeded'))
      else
        handle_error(email, Truelist::ApiError.new("API returned #{status}: #{response.body}",
                                                   status: status, body: response.body))
      end
    end

    def parse_success(email_input, body)
      data = JSON.parse(body)
      email_data = data['emails']&.first || {}

      Result.new(
        email: email_data['address'] || email_input,
        state: email_data['email_state'] || 'unknown',
        sub_state: email_data['email_sub_state'],
        suggestion: email_data['did_you_mean'],
        domain: email_data['domain'],
        canonical: email_data['canonical'],
        mx_record: email_data['mx_record'],
        first_name: email_data['first_name'],
        last_name: email_data['last_name'],
        verified_at: email_data['verified_at']
      )
    rescue JSON::ParserError => e
      handle_error(email_input, e)
    end

    def parse_account_response(response)
      status = response.code.to_i

      case status
      when 200
        data = JSON.parse(response.body)
        AccountInfo.new(
          email: data['email'],
          name: data['name'],
          uuid: data['uuid'],
          time_zone: data['time_zone'],
          is_admin_role: data['is_admin_role'],
          payment_plan: data.dig('account', 'payment_plan')
        )
      when 429
        raise Truelist::RateLimitError, 'Rate limit exceeded'
      else
        raise Truelist::ApiError.new("API returned #{status}: #{response.body}",
                                     status: status, body: response.body)
      end
    end

    def handle_error(email, error)
      raise error if raise_on_error?

      Result.new(email: email, state: 'unknown', error: true)
    end
  end
end
