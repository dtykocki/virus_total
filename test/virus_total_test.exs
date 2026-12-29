defmodule VirusTotalTest do
  use ExUnit.Case, async: true

  test "new requires a nonempty binary API key and defaults both timeouts to 5000 ms" do
    assert %VirusTotal{api_key: "sample-key", connect_timeout: 5_000, receive_timeout: 5_000} =
             VirusTotal.new(api_key: "sample-key")

    assert_raise ArgumentError, fn -> VirusTotal.new([]) end
  end

  test "new and merge reject invalid keys" do
    client = VirusTotal.new(api_key: "valid")

    for key <- [nil, "", :key, ~c"key", 42] do
      assert_raise ArgumentError, fn -> VirusTotal.new(api_key: key) end
      assert_raise ArgumentError, fn -> VirusTotal.merge(client, api_key: key) end
    end
  end

  test "new and merge reject unknown options" do
    client = VirusTotal.new(api_key: "valid")
    assert_raise ArgumentError, fn -> VirusTotal.new(api_key: "valid", retries: 3) end
    assert_raise ArgumentError, fn -> VirusTotal.merge(client, retries: 3) end
  end

  test "new and merge require a keyword list" do
    client = VirusTotal.new(api_key: "valid")

    for options <- [%{api_key: "valid"}, [:api_key], [{"api_key", "valid"}]] do
      assert_raise ArgumentError, fn -> VirusTotal.new(options) end
      assert_raise ArgumentError, fn -> VirusTotal.merge(client, options) end
    end
  end

  test "each timeout must be a nonnegative integer" do
    client = VirusTotal.new(api_key: "valid")

    for option <- [:connect_timeout, :receive_timeout],
        value <- [-1, 0.5, "100", nil, :infinity] do
      opts = [{option, value}]
      assert_raise ArgumentError, fn -> VirusTotal.new([{:api_key, "valid"} | opts]) end
      assert_raise ArgumentError, fn -> VirusTotal.merge(client, opts) end
    end
  end

  test "merge overrides only supplied options and leaves the original client unchanged" do
    original = VirusTotal.new(api_key: "first", connect_timeout: 0, receive_timeout: 250)
    merged = VirusTotal.merge(original, api_key: "second", receive_timeout: 0)

    assert %VirusTotal{api_key: "second", connect_timeout: 0, receive_timeout: 0} = merged
    assert %VirusTotal{api_key: "first", connect_timeout: 0, receive_timeout: 250} = original
    assert VirusTotal.merge(merged, connect_timeout: 75) == %{merged | connect_timeout: 75}
  end

  test "inspect does not reveal the API key" do
    client = VirusTotal.new(api_key: "private-test-credential")
    refute inspect(client) =~ "private-test-credential"
  end
end
