import Config

config :virus_total, http_client: VirusTotal.FakeClient

config :exvcr,
  strict_mode: true,
  vcr_cassette_library_dir: "test/virus_total/fixtures/vcr_cassettes"
