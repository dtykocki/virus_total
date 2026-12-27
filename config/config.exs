import Config

config :virus_total, http_client: VirusTotal.Client

if config_env() in [:dev, :test], do: import_config("#{config_env()}.exs")
