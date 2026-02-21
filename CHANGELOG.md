# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.2.0] - 2026-02-21

### Changed

- **Breaking:** Validate endpoint now uses `POST /api/v1/verify_inline?email=...` (query param, no body)
- **Breaking:** Account endpoint now uses `GET /me` instead of `GET /api/v1/account`
- **Breaking:** State values changed: `valid` -> `ok`, `invalid` -> `email_invalid`, new `accept_all`
- **Breaking:** Sub-state values changed: `ok` -> `email_ok`, `disposable_address` -> `is_disposable`, `role_address` -> `is_role`, `unknown` -> `unknown_error`, new `failed_smtp_check`
- **Breaking:** Response now wrapped in `emails` array with field mapping: `address` -> `email`, `email_state` -> `state`, `email_sub_state` -> `sub_state`, `did_you_mean` -> `suggestion`
- **Breaking:** `AccountInfo` now has `name`, `uuid`, `time_zone`, `is_admin_role`, `payment_plan` (removed `plan`, `credits`)
- **Breaking:** `Result` now has `domain`, `canonical`, `mx_record`, `first_name`, `last_name`, `verified_at` (removed `free_email`, `role`, `disposable` boolean fields)
- `disposable?` now checks `sub_state == "is_disposable"` instead of boolean field
- `role?` now checks `sub_state == "is_role"` instead of boolean field

### Added

- `accept_all?` predicate on `Result`
- `admin?` predicate on `AccountInfo`
- New `Result` fields: `domain`, `canonical`, `mx_record`, `first_name`, `last_name`, `verified_at`
- New `AccountInfo` fields: `name`, `uuid`, `time_zone`, `is_admin_role`, `payment_plan`

### Removed

- `form_validate` method and `POST /api/v1/form_verify` endpoint (does not exist in real API)
- `Truelist.form_validate` shortcut
- `form_api_key` from configuration and client
- `free_email?` predicate and `free_email` attribute
- `risky?` predicate (replaced by `accept_all?`)
- `plan` and `credits` from `AccountInfo`

## [0.1.0] - 2026-02-20

### Added

- Initial release
- `Truelist::Client` with `validate`, `form_validate`, and `account` methods
- `Truelist::Result` frozen data object with state predicates
- `Truelist::AccountInfo` for account endpoint
- Global configuration via `Truelist.configure`
- Per-client configuration overrides
- Retry with exponential backoff on 429/5xx
- `Truelist.validate` and `Truelist.form_validate` shortcuts
- Zero runtime dependencies (Net::HTTP only)
