defmodule VirusTotal.Application do
  use Application

  @impl true
  def start(_, _) do
    VirusTotal.Supervisor.start_link()
  end

  @impl true
  def stop(_) do
    :ok
  end
end
