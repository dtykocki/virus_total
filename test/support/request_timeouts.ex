defmodule VirusTotal.TestRequestTimeouts do
  @moduledoc false

  # Plug sees the encoded HTTP request, not Req's transport options. Expose
  # just the timeout values to the expectation via Req.Plug's private data.
  def attach(request) do
    Req.Request.prepend_request_steps(request, record_timeouts: &record_timeouts/1)
  end

  defp record_timeouts(request) do
    options = request.options

    Req.Request.put_private(
      request,
      :timeouts,
      {options.connect_options[:timeout], options.receive_timeout}
    )
  end
end
