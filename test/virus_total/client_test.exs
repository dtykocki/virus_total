defmodule VirusTotal.ClientTest do
  use ExUnit.Case, async: true

  import VirusTotal.TestAdapter, only: [recorded_response: 1, respond_with: 1, respond_with: 2]

  alias VirusTotal.Client

  @key "key +&="
  @resource "resource +&="
  @url "https://example.org/a?q=one+two&other=%23tag"
  @comment "Hello + goodbye & Grüße!"
  @fixture_path Path.join([__DIR__, "fixtures", "file_scan.txt"])

  defp request(method, path) do
    assert_received {:request, request}
    assert request.options[:receive_timeout] == 5_000
    assert request.method == method
    assert request.url.scheme == "https"
    assert request.url.host == "www.virustotal.com"
    assert request.url.port == 443
    assert request.url.path == "/vtapi/v2" <> path
    request
  end

  for {function, path, args, fields, recording} <- [
        {:file_rescan, "/file/rescan", [@resource], %{"resource" => @resource}, "file_rescan_ok"},
        {:file_report, "/file/report", [@resource], %{"resource" => @resource}, "file_report_ok"},
        {:url_scan, "/url/scan", [@url], %{"url" => @url}, "url_scan_ok"},
        {:url_report, "/url/report", [@url], %{"resource" => @url}, "url_report_ok"},
        {:comment, "/comments/put", [@resource, @comment],
         %{"resource" => @resource, "comment" => @comment}, "comment_with_ok_status"}
      ] do
    test "#{function} sends form fields and decodes the recorded response" do
      expected = recorded_response(unquote(recording))
      assert {:ok, ^expected} = apply(Client, unquote(function), [@key | unquote(args)])
      req = request(:post, unquote(path))
      assert req.url.query == nil
      assert [type] = Req.Request.get_header(req, "content-type")
      assert String.starts_with?(type, "application/x-www-form-urlencoded")

      assert URI.decode_query(IO.iodata_to_binary(req.body)) ==
               Map.put(unquote(Macro.escape(fields)), "apikey", @key)
    end
  end

  for {function, path, field, value, recording} <- [
        {:ip_address_report, "/ip-address/report", "ip", "2001:db8::1", "ip_address_report_ok"},
        {:domain_report, "/domain/report", "domain", "example.org", "domain_report_ok"}
      ] do
    test "#{function} sends query parameters and decodes the recorded response" do
      expected = recorded_response(unquote(recording))
      assert {:ok, ^expected} = apply(Client, unquote(function), [@key, unquote(value)])
      req = request(:get, unquote(path))
      assert req.body in [nil, ""]

      assert URI.decode_query(req.url.query) == %{
               "apikey" => @key,
               unquote(field) => unquote(value)
             }
    end
  end

  test "file_scan sends the API key and file bytes in named multipart parts" do
    expected = recorded_response("file_scan_ok")
    assert {:ok, ^expected} = Client.file_scan(@key, @fixture_path)
    req = request(:post, "/file/scan")
    assert req.url.query == nil

    assert ["multipart/form-data; boundary=" <> boundary] =
             Req.Request.get_header(req, "content-type")

    boundary = String.trim(boundary, "\"")

    body =
      if is_binary(req.body), do: req.body, else: Enum.to_list(req.body) |> IO.iodata_to_binary()

    assert ["", part1, part2, ending] = :binary.split(body, "--" <> boundary, [:global])
    assert ending in ["--", "--\r\n"]

    parts =
      for part <- [part1, part2] do
        [headers, data] = :binary.split(part, "\r\n\r\n")
        [_, disposition] = Regex.run(~r/^content-disposition: (.+?)\r?$/im, headers)
        {disposition, data}
      end

    assert {~s(form-data; name="apikey"), @key <> "\r\n"} in parts

    assert {~s(form-data; name="file"; filename="file_scan.txt"),
            File.read!(@fixture_path) <> "\r\n"} in parts
  end

  test "JSON null is preserved in objects and arrays" do
    respond_with(200, ~s({"items":[null,{"result":null}]}))

    assert {:ok, %{"items" => [:null, %{"result" => :null}]}} =
             Client.file_report(@key, @resource)
  end

  for {status, reason} <- [{204, :rate_limited}, {403, :not_authenticated}] do
    test "#{status} returns #{reason} without decoding an empty body" do
      respond_with(unquote(status), "")
      assert {:error, unquote(reason)} = Client.url_scan(@key, @url)
    end
  end

  test "a 302 raises without following the Location header" do
    respond_with(Req.Response.new(status: 302, headers: [{"location", "/redirected"}], body: ""))

    assert_raise CaseClauseError, fn -> Client.domain_report(@key, "example.org") end
    request(:get, "/domain/report")
    refute_received {:request, _}
  end

  test "an unhandled status raises without retrying a GET" do
    respond_with(500, "")
    assert_raise CaseClauseError, fn -> Client.domain_report(@key, "example.org") end
    request(:get, "/domain/report")
  end

  test "a transport timeout returns an error without retrying a GET" do
    respond_with(%Req.TransportError{reason: :timeout})
    assert {:error, :timeout} = Client.domain_report(@key, "example.org")
    request(:get, "/domain/report")
  end
end
