# truelist

Ruby SDK for [Truelist.io](https://truelist.io) email validation.

[![Gem Version](https://badge.fury.io/rb/truelist.svg)](https://badge.fury.io/rb/truelist)
[![CI](https://github.com/Truelist-io-Email-Validation/truelist-ruby/actions/workflows/ci.yml/badge.svg)](https://github.com/Truelist-io-Email-Validation/truelist-ruby/actions/workflows/ci.yml)

Verify email deliverability with a pure Ruby client. Zero runtime dependencies. Works anywhere Ruby runs -- no Rails required.

## Installation

Add to your Gemfile:

```ruby
gem "truelist"
```

Then run:

```bash
bundle install
```

Or install directly:

```bash
gem install truelist
```

## Quick Start

```ruby
require "truelist"

# Set your API key (or use TRUELIST_API_KEY env var)
Truelist.configure do |config|
  config.api_key = "your-api-key"
end

# Validate an email
result = Truelist.validate("user@example.com")
result.valid?  # => true
result.state   # => "valid"
```

## Client Usage

### Validate an email (server endpoint)

```ruby
client = Truelist::Client.new(api_key: "your-api-key")

result = client.validate("user@example.com")
result.state       # => "valid"
result.sub_state   # => "ok"
result.valid?      # => true
result.free_email? # => true
```

### Form validation (frontend endpoint)

For form-based validation with different rate limits (60 req/min). This endpoint uses a separate "form API key" that is safe to expose in browser-side code:

```ruby
# Configure a form-specific API key
Truelist.configure do |config|
  config.api_key = "your-server-api-key"
  config.form_api_key = "your-form-api-key"  # defaults to ENV["TRUELIST_FORM_API_KEY"]
end

result = client.form_validate("user@example.com")
result.valid?  # => true
```

If `form_api_key` is not set, `form_validate` falls back to the regular `api_key`. You can also pass it per-client:

```ruby
client = Truelist::Client.new(form_api_key: "your-form-api-key")
result = client.form_validate("user@example.com")
```

### Account info

```ruby
account = client.account
account.email    # => "you@company.com"
account.plan     # => "Pro"
account.credits  # => 9542
```

The `account` method respects `raise_on_error`. When disabled (default), transient errors (429, 5xx, timeouts) return `nil` instead of raising. Authentication errors (401) always raise regardless of this setting.

### Shortcut methods

Read `TRUELIST_API_KEY` from your environment automatically:

```ruby
result = Truelist.validate("user@example.com")
result = Truelist.form_validate("user@example.com")
```

## Configuration

```ruby
Truelist.configure do |config|
  # Your Truelist API key (required).
  # Defaults to ENV["TRUELIST_API_KEY"].
  config.api_key = ENV["TRUELIST_API_KEY"]

  # Your Truelist form API key (optional).
  # Used by form_validate for browser-safe validation.
  # Falls back to api_key if not set.
  # Defaults to ENV["TRUELIST_FORM_API_KEY"].
  config.form_api_key = ENV["TRUELIST_FORM_API_KEY"]

  # API base URL. Change only for testing or proxying.
  config.base_url = "https://api.truelist.io"

  # Request timeout in seconds.
  config.timeout = 10

  # Max retry attempts on 429/5xx errors.
  config.max_retries = 2

  # When true, raises Truelist::Error on API failures.
  # When false (default), returns an "unknown" result on transient errors,
  # allowing your code to handle failures gracefully.
  config.raise_on_error = false
end
```

You can also pass configuration per-client:

```ruby
client = Truelist::Client.new(
  api_key: "different-key",
  form_api_key: "different-form-key",
  base_url: "https://custom.api.com",
  timeout: 30,
  max_retries: 5
)
```

## Error Handling

By default, transient errors (timeouts, rate limits, server errors) return a `Result` with `error?: true` and `state: "unknown"`. This prevents your application from breaking when the API is unreachable.

**Authentication errors (401) always raise**, regardless of the `raise_on_error` setting.

To raise exceptions on all errors:

```ruby
Truelist.configure do |config|
  config.raise_on_error = true
end
```

Exception classes:

- `Truelist::Error` -- base error class
- `Truelist::AuthenticationError` -- invalid API key (401)
- `Truelist::RateLimitError` -- rate limit exceeded (429)
- `Truelist::ApiError` -- unexpected API responses (includes `status` and `body` attributes)

## Retries

The client automatically retries on 429 (rate limit) and 5xx (server error) responses with exponential backoff. Configure with `max_retries` (default: 2).

```ruby
Truelist.configure do |config|
  config.max_retries = 3  # retry up to 3 times
end
```

Set to `0` to disable retries.

## Result Object

The `Truelist::Result` is a frozen data object with the following attributes:

| Attribute | Type | Description |
|-----------|------|-------------|
| `email` | String | The email that was validated |
| `state` | String | `"valid"`, `"invalid"`, `"risky"`, or `"unknown"` |
| `sub_state` | String | Detailed sub-state (see below) |
| `suggestion` | String/nil | Suggested correction, if available |
| `free_email` | Boolean | Whether it's a free email provider |
| `role` | Boolean | Whether it's a role address (info@, admin@) |
| `disposable` | Boolean | Whether it's a disposable/temporary address |
| `error` | Boolean | Whether an API error occurred |

### Predicates

| Method | Returns true when |
|--------|-------------------|
| `valid?` | State is `"valid"` |
| `valid?(allow_risky: true)` | State is `"valid"` or `"risky"` |
| `deliverable?` | State is `"valid"` or `"risky"` (alias for `valid?(allow_risky: true)`) |
| `deliverable?(allow_risky: false)` | State is `"valid"` only |
| `invalid?` | State is `"invalid"` |
| `risky?` | State is `"risky"` |
| `unknown?` | State is `"unknown"` |
| `free_email?` | Email is from a free provider |
| `role?` | Email is a role address |
| `disposable?` | Email is disposable/temporary |
| `error?` | An API error occurred |

### Sub-states

| Sub-state | Meaning |
|-----------|---------|
| `ok` | Email is valid and deliverable |
| `accept_all` | Domain accepts all emails (risky) |
| `disposable_address` | Disposable/temporary email |
| `role_address` | Role-based address (info@, admin@) |
| `failed_mx_check` | Domain has no mail server |
| `failed_spam_trap` | Known spam trap address |
| `failed_no_mailbox` | Mailbox does not exist |
| `failed_greylisted` | Server temporarily rejected (greylisting) |
| `failed_syntax_check` | Email format is invalid |
| `unknown` | Could not determine status |

## For Rails Users

If you're using Rails, check out [truelist-rails](https://github.com/Truelist-io-Email-Validation/truelist-rails) which provides ActiveModel validators on top of this gem:

```ruby
# Gemfile
gem "truelist-rails"

# app/models/user.rb
validates :email, deliverable: true
```

## Testing

Stub the API in your tests with WebMock:

```ruby
require "webmock/rspec"

RSpec.configure do |config|
  config.before do
    stub_request(:post, "https://api.truelist.io/api/v1/verify")
      .to_return(
        status: 200,
        body: { state: "valid", sub_state: "ok" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )

    stub_request(:post, "https://api.truelist.io/api/v1/form_verify")
      .to_return(
        status: 200,
        body: { state: "valid", sub_state: "ok" }.to_json,
        headers: { "Content-Type" => "application/json" }
      )
  end
end
```

Or stub at the client level:

```ruby
allow(Truelist::Client).to receive(:new).and_return(
  instance_double(Truelist::Client, validate: Truelist::Result.new(email: "user@example.com", state: "valid"))
)
```

## Requirements

- Ruby >= 3.0
- No runtime dependencies

## Development

```bash
git clone https://github.com/Truelist-io-Email-Validation/truelist-ruby.git
cd truelist-ruby
bundle install
bundle exec rspec
bundle exec rubocop
```

## License

Released under the [MIT License](LICENSE).
