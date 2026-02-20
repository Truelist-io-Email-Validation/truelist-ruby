# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
