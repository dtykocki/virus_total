defmodule VirusTotal.Client do
  @req_options Application.compile_env(:virus_total, :req_options, [])
  @base_url "https://www.virustotal.com/vtapi/v2"

  def file_scan(key, file) do
    request(:post, "/file/scan", form_multipart: [apikey: key, file: File.stream!(file, 65_536)])
  end

  def file_rescan(key, resource) do
    request(:post, "/file/rescan", form: [apikey: key, resource: resource])
  end

  def file_report(key, resource) do
    request(:post, "/file/report", form: [apikey: key, resource: resource])
  end

  def url_scan(key, url_to_scan) do
    request(:post, "/url/scan", form: [apikey: key, url: url_to_scan])
  end

  def url_report(key, url_to_report) do
    request(:post, "/url/report", form: [apikey: key, resource: url_to_report])
  end

  def ip_address_report(key, ip_address) do
    request(:get, "/ip-address/report", params: [apikey: key, ip: ip_address])
  end

  def domain_report(key, domain) do
    request(:get, "/domain/report", params: [apikey: key, domain: domain])
  end

  def comment(key, resource, comment) do
    request(:post, "/comments/put", form: [apikey: key, resource: resource, comment: comment])
  end

  defp request(method, path, fields) do
    options =
      Keyword.merge(
        @req_options,
        [
          method: method,
          url: @base_url <> path,
          receive_timeout: 5_000,
          redirect: false,
          retry: false,
          decode_body: false
        ] ++
          fields
      )

    case Req.request(options) do
      {:ok, %Req.Response{status: 200, body: body}} -> {:ok, :json.decode(body)}
      {:ok, %Req.Response{status: 403}} -> {:error, :not_authenticated}
      {:ok, %Req.Response{status: 204}} -> {:error, :rate_limited}
      {:error, %Req.TransportError{reason: reason}} -> transport_error(reason)
    end
  end

  defp transport_error(:timeout), do: {:error, :timeout}
end
