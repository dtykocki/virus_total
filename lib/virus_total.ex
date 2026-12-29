defmodule VirusTotal do
  @moduledoc """
  An immutable client for the VirusTotal v2 API. Requests run in the caller's process.

      client = VirusTotal.new(api_key: System.fetch_env!("VIRUS_TOTAL_API_KEY"))

      client
      |> VirusTotal.merge(receive_timeout: 120_000)
      |> VirusTotal.file_scan("sample.txt")

  Operations return `{:ok, decoded_json}` on HTTP 200. Object keys are strings
  and JSON null is `:null`. HTTP 403, HTTP 204, and transport timeouts return
  `{:error, :not_authenticated}`, `{:error, :rate_limited}`, and `{:error, :timeout}`,
  respectively. Other statuses, unhandled transport errors, and invalid JSON raise.
  Requests are not retried, and redirects are not followed.
  """

  @derive {Inspect, only: [:connect_timeout, :receive_timeout]}
  @enforce_keys [:api_key]
  defstruct [:api_key, connect_timeout: 5_000, receive_timeout: 5_000]

  @typedoc "An opaque client. Construct it with `new/1` and update it with `merge/2`."
  @opaque t :: %__MODULE__{
            api_key: binary(),
            connect_timeout: non_neg_integer(),
            receive_timeout: non_neg_integer()
          }
  @type option :: {:api_key, binary()} | {:connect_timeout | :receive_timeout, non_neg_integer()}

  @typedoc "A decoded v2 response or a handled request error. JSON null is `:null`."
  @type result ::
          {:ok, :json.decode_value()} | {:error, :not_authenticated | :rate_limited | :timeout}

  @req_options Application.compile_env(:virus_total, :req_options, [])
  @base_url "https://www.virustotal.com/vtapi/v2"

  @doc """
  Builds a client from a keyword list. `:api_key` is a required nonempty binary.
  `:connect_timeout` and `:receive_timeout` are nonnegative integers in milliseconds
  and each defaults to 5000. Invalid or unknown options raise `ArgumentError`.
  """
  @spec new([option()]) :: t()
  def new(options), do: apply_options(%__MODULE__{api_key: nil}, options)

  @doc """
  Returns a new client with the given options replaced, leaving the original unchanged.
  Accepts the same options as `new/1` and raises `ArgumentError` for invalid options.
  """
  @spec merge(t(), [option()]) :: t()
  def merge(%__MODULE__{} = client, options), do: apply_options(client, options)

  defp apply_options(client, options) do
    unless Keyword.keyword?(options), do: raise(ArgumentError, "expected a keyword list")

    client =
      Enum.reduce(options, client, fn
        {:api_key, value}, acc when is_binary(value) and byte_size(value) > 0 ->
          %{acc | api_key: value}

        {:api_key, _}, _ ->
          raise ArgumentError, "api_key must be a nonempty binary"

        {key, value}, acc when key in [:connect_timeout, :receive_timeout] ->
          unless is_integer(value) and value >= 0,
            do: raise(ArgumentError, "#{key} must be a nonnegative integer")

          Map.replace!(acc, key, value)

        _, _ ->
          raise ArgumentError, "unknown VirusTotal option"
      end)

    unless client.api_key, do: raise(ArgumentError, "api_key is required")
    client
  end

  @doc "Uploads the file at the given local path for scanning. Use `file_report/2` to retrieve the result."
  @spec file_scan(t(), Path.t()) :: result()
  def file_scan(%__MODULE__{} = client, file) do
    request(client, :post, "/file/scan",
      form_multipart: [apikey: client.api_key, file: File.stream!(file, 65_536)]
    )
  end

  @doc "Requests another scan of a previously submitted file identified by `resource`, without uploading it again."
  @spec file_rescan(t(), String.t()) :: result()
  def file_rescan(%__MODULE__{} = client, resource) do
    request(client, :post, "/file/rescan", form: [apikey: client.api_key, resource: resource])
  end

  @doc "Looks up an existing file scan report by file hash or scan ID. Does not upload the file."
  @spec file_report(t(), String.t()) :: result()
  def file_report(%__MODULE__{} = client, resource) do
    request(client, :post, "/file/report", form: [apikey: client.api_key, resource: resource])
  end

  @doc "Submits a URL for scanning. Use `url_report/2` to look up the report."
  @spec url_scan(t(), String.t()) :: result()
  def url_scan(%__MODULE__{} = client, url) do
    request(client, :post, "/url/scan", form: [apikey: client.api_key, url: url])
  end

  @doc "Retrieves a URL scan report by URL or scan ID without requesting a new scan."
  @spec url_report(t(), String.t()) :: result()
  def url_report(%__MODULE__{} = client, resource) do
    request(client, :post, "/url/report", form: [apikey: client.api_key, resource: resource])
  end

  @doc "Retrieves VirusTotal's report for an IP address supplied as a string."
  @spec ip_address_report(t(), String.t()) :: result()
  def ip_address_report(%__MODULE__{} = client, ip_address) do
    request(client, :get, "/ip-address/report", params: [apikey: client.api_key, ip: ip_address])
  end

  @doc "Retrieves VirusTotal's report for a domain name, such as `example.org`."
  @spec domain_report(t(), String.t()) :: result()
  def domain_report(%__MODULE__{} = client, domain) do
    request(client, :get, "/domain/report", params: [apikey: client.api_key, domain: domain])
  end

  @doc "Posts the supplied comment text to a VirusTotal resource, such as a file hash or URL."
  @spec comment(t(), String.t(), String.t()) :: result()
  def comment(%__MODULE__{} = client, resource, comment) do
    request(client, :post, "/comments/put",
      form: [apikey: client.api_key, resource: resource, comment: comment]
    )
  end

  defp request(client, method, path, fields) do
    connect_options =
      Keyword.put(
        Keyword.get(@req_options, :connect_options, []),
        :timeout,
        client.connect_timeout
      )

    options =
      Keyword.merge(
        @req_options,
        [
          method: method,
          url: @base_url <> path,
          connect_options: connect_options,
          receive_timeout: client.receive_timeout,
          redirect: false,
          retry: false,
          decode_body: false
        ] ++ fields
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
