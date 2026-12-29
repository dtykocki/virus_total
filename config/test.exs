import Config

config :virus_total,
  req_options: [plug: {Req.Test, VirusTotal}, plugins: [VirusTotal.TestRequestTimeouts]]
