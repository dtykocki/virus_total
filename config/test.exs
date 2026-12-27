import Config

config :virus_total,
  http_client: VirusTotal.FakeClient,
  req_options: [adapter: VirusTotal.TestAdapter]
