# VirusTotal

An Elixir client for the [VirusTotal Public API v2.0](https://www.virustotal.com/en/documentation/public-api/v2/). Use it to scan files and URLs, look up reports, or comment on a resource.

## Installation

Add the Hex package to your application's `mix.exs`:

```elixir
defp deps do
  [{:virus_total, "~> 0.2.0"}]
end
```

Run `mix deps.get` to install it.

## Usage


`VirusTotal.new/1` builds a reusable `%VirusTotal{}`. `VirusTotal.merge/2` returns a new client with only the supplied options changed. Neither function makes a request; the operation at the end of the pipeline runs synchronously in the caller.

```elixir
api_key = System.fetch_env!("VIRUS_TOTAL_API_KEY")

VirusTotal.new(api_key: api_key)
|> VirusTotal.merge(receive_timeout: 10_000)
|> VirusTotal.url_report("https://example.org")
```

| Option | Meaning | Default |
| --- | --- | --- |
| `:api_key` | Nonempty binary containing your VirusTotal API key | Required |
| `:connect_timeout` | Connection timeout in milliseconds; nonnegative integer | `5000` |
| `:receive_timeout` | Receive timeout in milliseconds; nonnegative integer | `5000` |

Pass the client as the first argument to each `VirusTotal` operation. `VirusTotal.Client` still provides the same operations with a raw API key as the first argument, for example `VirusTotal.Client.url_report(api_key, "https://example.org")`.

| Operation | Remaining arguments | v2 request |
| --- | --- | --- |
| `file_scan/2` | file path | POST `/file/scan`, multipart file |
| `file_rescan/2` | resource | POST `/file/rescan` |
| `file_report/2` | resource | POST `/file/report` |
| `url_scan/2` | URL | POST `/url/scan` |
| `url_report/2` | resource (URL or scan ID) | POST `/url/report` |
| `ip_address_report/2` | IP address | GET `/ip-address/report` |
| `domain_report/2` | domain | GET `/domain/report` |
| `comment/3` | resource, comment text | POST `/comments/put` |

HTTP 200 returns `{:ok, decoded_json}` (string keys; JSON null is `:null`). HTTP 403 returns `{:error, :not_authenticated}`, HTTP 204 returns `{:error, :rate_limited}`, and transport timeouts return `{:error, :timeout}`. Other HTTP statuses, unhandled transport errors, and malformed JSON raise in the caller.

## Migrating from 0.1.0 to 0.2.0

Replace `start/2` or `start_link/2` with `new/1`, pass the returned value instead of the registered name, and remove `stop/1` and any worker child specs:

```elixir
# Before (0.1.0)
{:ok, _pid} = VirusTotal.start(:primary, api_key)
result = VirusTotal.domain_report(:primary, "example.org")
VirusTotal.stop(:primary)

# After (0.2.0)
client = VirusTotal.new(api_key: api_key)
result = VirusTotal.domain_report(client, "example.org")
```

Reuse `client` for subsequent calls. For a second account, create another client value; it needs neither a unique name nor a separate process. Existing raw-key `VirusTotal.Client` calls need no migration.

## Runtime and tests

Mix accepts Elixir 1.17 and later 1.x releases (`~> 1.17`). CI tests the latest patch of Elixir 1.17.x, 1.18.x, and 1.19.x against OTP 27.3.3; newer Elixir 1.x releases are allowed but not yet tested. OTP 26 and earlier are not supported: the client uses the `:json` module introduced in OTP 27.

In the library checkout, run `mix deps.get` and then `mix test`. Tests use `Req.Test` to serve small inline responses; no network connection or VirusTotal API key is needed to run them. They characterize this client, not availability of the live v2 service.

Run `mix dialyzer` in the default `dev` environment to check the library’s typespecs. The first run builds Dialyzer’s lookup tables and takes longer than subsequent runs.

## Contribute

For issues, comments, or feedback please [create an issue](https://github.com/dtykocki/virus_total/issues).
