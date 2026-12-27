defmodule VirusTotal.Supervisor do
  use DynamicSupervisor

  def start_link do
    DynamicSupervisor.start_link(__MODULE__, [], name: :virus_total_supervisor)
  end

  def start_child(name, key) do
    spec = %{id: VirusTotal, start: {VirusTotal, :start_link, [name, key]}, restart: :transient}
    DynamicSupervisor.start_child(:virus_total_supervisor, spec)
  end

  @impl true
  def init([]) do
    DynamicSupervisor.init(strategy: :one_for_one)
  end
end
