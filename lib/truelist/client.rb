# frozen_string_literal: true

require 'net/http'
require 'uri'
require 'json'

module Truelist
  class Client
    def initialize(api_key: nil, form_api_key: nil, **options)
      @api_key = api_key
      @form_api_key = form_api_key
      @base_url = options[:base_url]
      @timeout = options[:timeout]
      @max_retries = options[:max_retries]
      @raise_on_error = options[:raise_on_error]
    end

    def validate(email)
      uri = URI("#{base_url}/api/v1/verify")
      body = JSON.generate(email: email)

      response = request_with_retries(:post, uri, body)
      parse_validation_response(email, response)
    rescue Truelist::AuthenticationError
      raise
    rescue StandardError => e
      handle_error(email, e)
    end

    def form_validate(email)
      uri = URI("#{base_url}/api/v1/form_verify")
      body = JSON.generate(email: email)

      response = request_with_retries(:post, uri, body, auth_key: form_api_key)
      parse_validation_response(email, response)
    rescue Truelist::AuthenticationError
      raise
    rescue StandardError => e
      handle_error(email, e)
    end

    def account
      uri = URI("#{base_url}/api/v1/account")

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
    def form_api_key = @form_api_key || config.form_api_key!
    def base_url = @base_url || config.base_url
    def timeout = @timeout || config.timeout
    def max_retries = @max_retries || config.max_retries

    def raise_on_error?
      return @raise_on_error unless @raise_on_error.nil?

      config.raise_on_error
    end

    def request_with_retries(method, uri, body = nil, auth_key: nil)
      retries = 0
      key = auth_key || api_key

      loop do
        response = perform_request(method, uri, body, auth_key: key)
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

    def perform_request(method, uri, body = nil, auth_key: nil)
      http = build_http(uri)

      request = build_request(method, uri, body, auth_key: auth_key || api_key)
      http.request(request)
    end

    def build_http(uri)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == 'https'
      http.open_timeout = timeout
      http.read_timeout = timeout
      http
    end

    def build_request(method, uri, body = nil, auth_key: nil)
      request = case method
                when :get then Net::HTTP::Get.new(uri)
                when :post then Net::HTTP::Post.new(uri)
                end

      request['Authorization'] = "Bearer #{auth_key || api_key}"
      request['Content-Type'] = 'application/json'
      request['Accept'] = 'application/json'
      request['User-Agent'] = "truelist-ruby/#{Truelist::VERSION}"
      request.body = body if body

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

    def parse_success(email, body)
      data = JSON.parse(body)

      Result.new(
        email: email,
        state: data['state'] || 'unknown',
        sub_state: data['sub_state'],
        suggestion: data['suggestion'],
        free_email: data['free_email'] || false,
        role: data['role'] || false,
        disposable: data['disposable'] || false
      )
    rescue JSON::ParserError => e
      handle_error(email, e)
    end

    def parse_account_response(response)
      status = response.code.to_i

      case status
      when 200
        data = JSON.parse(response.body)
        AccountInfo.new(
          email: data['email'],
          plan: data['plan'],
          credits: data['credits']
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
