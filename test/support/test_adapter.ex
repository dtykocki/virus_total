defmodule VirusTotal.TestAdapter do
  @moduledoc false

  import ExUnit.Assertions, only: [flunk: 1]

  @cassettes Path.expand("../virus_total/fixtures/vcr_cassettes", __DIR__)

  # Req calls the adapter in the test process. Consume the response so a retry
  # fails instead of silently replaying the stub.
  def run(request) do
    case Process.delete({__MODULE__, :response}) do
      nil ->
        flunk("unexpected or repeated request to #{request.url.path}")

      response ->
        send(self(), {:request, request})
        {request, response}
    end
  end

  def respond_with(response), do: Process.put({__MODULE__, :response}, response)

  def respond_with(status, body) do
    respond_with(
      Req.Response.new(
        status: status,
        headers: [{"content-type", "application/json"}],
        body: body
      )
    )
  end

  def recorded_response(name) do
    # Report/rescan recordings start with a scan. Use the final response.
    body =
      Path.join(@cassettes, name <> ".json")
      |> File.read!()
      |> :json.decode()
      |> List.last()
      |> get_in(["response", "body"])

    respond_with(200, body)
    :json.decode(body)
  end
end
