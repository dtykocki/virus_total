defmodule VirusTotal.Client do
  @moduledoc "Raw-key convenience functions for the VirusTotal v2 endpoints."

  @doc "Uploads a file using a raw API key. See `VirusTotal.file_scan/2`."
  @spec file_scan(binary(), Path.t()) :: VirusTotal.result()
  def file_scan(key, file), do: VirusTotal.file_scan(client(key), file)

  @doc "Requests a file rescan using a raw API key. See `VirusTotal.file_rescan/2`."
  @spec file_rescan(binary(), String.t()) :: VirusTotal.result()
  def file_rescan(key, resource), do: VirusTotal.file_rescan(client(key), resource)

  @doc "Looks up a file report using a raw API key. See `VirusTotal.file_report/2`."
  @spec file_report(binary(), String.t()) :: VirusTotal.result()
  def file_report(key, resource), do: VirusTotal.file_report(client(key), resource)

  @doc "Submits a URL for scanning using a raw API key. See `VirusTotal.url_scan/2`."
  @spec url_scan(binary(), String.t()) :: VirusTotal.result()
  def url_scan(key, url), do: VirusTotal.url_scan(client(key), url)

  @doc "Looks up a URL report using a raw API key. See `VirusTotal.url_report/2`."
  @spec url_report(binary(), String.t()) :: VirusTotal.result()
  def url_report(key, resource), do: VirusTotal.url_report(client(key), resource)

  @doc "Looks up an IP address report using a raw API key. See `VirusTotal.ip_address_report/2`."
  @spec ip_address_report(binary(), String.t()) :: VirusTotal.result()
  def ip_address_report(key, ip_address),
    do: VirusTotal.ip_address_report(client(key), ip_address)

  @doc "Looks up a domain report using a raw API key. See `VirusTotal.domain_report/2`."
  @spec domain_report(binary(), String.t()) :: VirusTotal.result()
  def domain_report(key, domain), do: VirusTotal.domain_report(client(key), domain)

  @doc "Posts a resource comment using a raw API key. See `VirusTotal.comment/3`."
  @spec comment(binary(), String.t(), String.t()) :: VirusTotal.result()
  def comment(key, resource, comment), do: VirusTotal.comment(client(key), resource, comment)

  defp client(key), do: VirusTotal.new(api_key: key)
end
