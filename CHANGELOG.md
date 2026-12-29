# Changelog

## [Unreleased]

- **Breaking:** `VirusTotal` operations take a `%VirusTotal{}` value instead of a worker name and run synchronously in the caller. Replace `start/2` or `start_link/2` with `VirusTotal.new/1` and remove worker supervision and `stop/1` calls.
- `VirusTotal.new/1` requires a nonempty binary `:api_key`. The optional `:connect_timeout` and `:receive_timeout` each default to `5000` milliseconds and accept nonnegative integers. Use `VirusTotal.merge/2` to override options without changing the original client.
- `VirusTotal.Client` convenience functions still accept a raw API key as their first argument.

## [0.1.0] - 2026-12-27

This release updates the runtime requirements while retaining the process-based client interface and existing VirusTotal v2 operations.

### Breaking changes

- Requires Elixir 1.17 or later within the 1.x series (`~> 1.17`).
- Requires Erlang/OTP 27 or later.
- HTTPoison is no longer a transitive dependency. Applications that use it directly must declare their own dependency.

### Changed

- Replaced HTTPoison with Req for v2 requests. Query parameters, form posts, multipart uploads, and response tuples are unchanged. Automatic retries are disabled, including on timeouts and rate limits.

- Replaced the legacy supervisor with `DynamicSupervisor`. Workers still restart after abnormal exits, but not after a normal stop.
- Replaced JSX for API response decoding with OTP’s native `:json` decoder, preserving string keys and `:null` values.
- Updated application configuration to use `Config` and dependency startup to use Mix application inference.
- Replaced Travis CI with GitHub Actions and added `mix hex.audit` to CI.

### Added

- Documented the public API, including worker lifecycle, return values, and error behavior.
- Added characterization tests for duplicate worker names, normal stops, abnormal restarts, HTTP responses, and transport timeouts.
- Added CI coverage for the latest patches of Elixir 1.17.x, 1.18.x, and 1.19.x on Erlang/OTP 27.3.3. Later Elixir 1.x releases are permitted by Mix but are not part of this matrix.

### Compatibility

Applications that need Elixir earlier than 1.17 or Erlang/OTP earlier than 27 should remain on `0.0.2`.
