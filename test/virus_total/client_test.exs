defmodule VirusTotal.ClientTest do
  use ExUnit.Case, async: true

  import Req.Test, only: [verify_on_exit!: 1]

  alias VirusTotal.Client

  setup :verify_on_exit!

  @key "key +&="
  @resource "resource +&="
  @url "https://example.org/a?q=one+two&other=%23tag"
  @comment "Hello + goodbye & Grüße!"
  @fixture_path Path.join([__DIR__, "fixtures", "file_scan.txt"])

  defp client do
    VirusTotal.new(api_key: @key, connect_timeout: 125, receive_timeout: 750)
  end

  defp assert_request(conn, method, path, timeouts \\ {5_000, 5_000}) do
    assert conn.method == method
    assert conn.scheme == :https
    assert conn.host == "www.virustotal.com"
    assert conn.port == 443
    assert conn.request_path == "/vtapi/v2" <> path
    assert conn.private.req_private[:timeouts] == timeouts
  end

  for {function, path, args, fields} <- [
        {:file_rescan, "/file/rescan", [@resource], %{"resource" => @resource}},
        {:file_report, "/file/report", [@resource], %{"resource" => @resource}},
        {:url_scan, "/url/scan", [@url], %{"url" => @url}},
        {:url_report, "/url/report", [@url], %{"resource" => @url}},
        {:comment, "/comments/put", [@resource, @comment],
         %{"resource" => @resource, "comment" => @comment}}
      ] do
    test "#{function} sends form fields and decodes the response" do
      Req.Test.expect(VirusTotal, fn conn ->
        assert_request(conn, "POST", unquote(path), {125, 750})
        assert conn.query_params == %{}
        assert [type] = Plug.Conn.get_req_header(conn, "content-type")
        assert String.starts_with?(type, "application/x-www-form-urlencoded")
        assert conn.body_params == Map.put(unquote(Macro.escape(fields)), "apikey", @key)
        Req.Test.json(conn, %{"response_code" => 1})
      end)

      assert {:ok, %{"response_code" => 1}} ==
               apply(VirusTotal, unquote(function), [client() | unquote(args)])
    end
  end

  for {function, path, field, value} <- [
        {:ip_address_report, "/ip-address/report", "ip", "2001:db8::1"},
        {:domain_report, "/domain/report", "domain", "example.org"}
      ] do
    test "#{function} sends query parameters and decodes the response" do
      Req.Test.expect(VirusTotal, fn conn ->
        assert_request(conn, "GET", unquote(path), {125, 750})
        assert Req.Test.raw_body(conn) == ""
        assert conn.query_params == %{"apikey" => @key, unquote(field) => unquote(value)}
        Req.Test.json(conn, %{"resolutions" => []})
      end)

      assert {:ok, %{"resolutions" => []}} ==
               apply(VirusTotal, unquote(function), [client(), unquote(value)])
    end
  end

  test "file_scan sends the API key and file bytes in named multipart parts" do
    Req.Test.expect(VirusTotal, fn conn ->
      assert_request(conn, "POST", "/file/scan", {125, 750})
      assert conn.query_params == %{}

      assert %Plug.Upload{filename: "file_scan.txt", path: path} =
               upload = conn.body_params["file"]

      assert conn.body_params == %{"apikey" => @key, "file" => upload}
      assert File.read!(path) == File.read!(@fixture_path)
      Req.Test.json(conn, %{"scan_id" => "scan-1"})
    end)

    assert {:ok, %{"scan_id" => "scan-1"}} == VirusTotal.file_scan(client(), @fixture_path)
  end

  test "interleaved requests keep each client's key and timeouts" do
    original = VirusTotal.new(api_key: "original")
    other = VirusTotal.merge(original, api_key: "other", connect_timeout: 10, receive_timeout: 20)

    for {client, key, timeouts} <- [
          {original, "original", {5_000, 5_000}},
          {other, "other", {10, 20}},
          {original, "original", {5_000, 5_000}}
        ] do
      Req.Test.expect(VirusTotal, fn conn ->
        assert_request(conn, "GET", "/domain/report", timeouts)
        assert conn.query_params["apikey"] == key
        Req.Test.json(conn, %{})
      end)

      assert {:ok, %{}} == VirusTotal.domain_report(client, "example.org")
    end
  end

  test "JSON null is preserved in objects and arrays with a direct Client key" do
    Req.Test.expect(VirusTotal, fn conn ->
      assert_request(conn, "POST", "/file/report")
      assert conn.body_params == %{"apikey" => @key, "resource" => @resource}
      Req.Test.json(conn, %{"items" => [nil, %{"result" => nil}]})
    end)

    assert {:ok, %{"items" => [:null, %{"result" => :null}]}} ==
             Client.file_report(@key, @resource)
  end

  for {status, reason} <- [{204, :rate_limited}, {403, :not_authenticated}] do
    test "#{status} returns #{reason} without decoding an empty body" do
      Req.Test.expect(VirusTotal, fn conn ->
        assert_request(conn, "POST", "/url/scan")
        Plug.Conn.send_resp(conn, unquote(status), "")
      end)

      assert {:error, unquote(reason)} = Client.url_scan(@key, @url)
    end
  end

  test "a 302 raises without following the Location header" do
    Req.Test.expect(VirusTotal, fn conn ->
      assert_request(conn, "GET", "/domain/report")

      conn
      |> Plug.Conn.put_resp_header("location", "/redirected")
      |> Plug.Conn.send_resp(302, "")
    end)

    assert_raise CaseClauseError, fn -> Client.domain_report(@key, "example.org") end
  end

  test "an unhandled status raises without retrying a GET" do
    Req.Test.expect(VirusTotal, fn conn ->
      assert_request(conn, "GET", "/domain/report")
      Plug.Conn.send_resp(conn, 500, "")
    end)

    assert_raise CaseClauseError, fn -> Client.domain_report(@key, "example.org") end
  end

  test "a transport timeout returns an error without retrying a GET" do
    Req.Test.expect(VirusTotal, fn conn ->
      assert_request(conn, "GET", "/domain/report")
      Req.Test.transport_error(conn, :timeout)
    end)

    assert {:error, :timeout} = Client.domain_report(@key, "example.org")
  end
end
