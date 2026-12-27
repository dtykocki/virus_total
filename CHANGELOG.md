# Changelog

## Unreleased

This release updates the runtime requirements while retaining the process-based client interface and existing VirusTotal v2 operations.

### Breaking changes

- Requires Elixir 1.17 or later within the 1.x series (`~> 1.17`).
- Requires Erlang/OTP 27 or later.
- Upgraded HTTPoison from 0.9 to 2.x. Applications that pin HTTPoison to 0.9 must update their dependency constraints before upgrading.

### Changed

- Replaced the legacy supervisor with `DynamicSupervisor`. Workers still restart after abnormal exits, but not after a normal stop.
- Replaced JSX for API response decoding with OTP’s native `:json` decoder, preserving string keys and `:null` values.
- Updated application configuration to use `Config` and dependency startup to use Mix application inference.
- Replaced Travis CI with GitHub Actions.

### Added

- Documented the public API, including worker lifecycle, return values, and error behavior.
- Added characterization tests for duplicate worker names, normal stops, abnormal restarts, HTTP responses, and transport timeouts.
- Added CI coverage for the latest patches of Elixir 1.17.x, 1.18.x, and 1.19.x on Erlang/OTP 27.3.3. Later Elixir 1.x releases are permitted by Mix but are not part of this matrix.

### Compatibility

Applications that need Elixir earlier than 1.17 or Erlang/OTP earlier than 27 should remain on `0.0.2`.
