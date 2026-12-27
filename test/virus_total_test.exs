defmodule VirusTotalTest do
  use ExUnit.Case, async: true

  setup %{test: name} do
    {:ok, pid} = VirusTotal.start(name, "12345")

    on_exit(fn ->
      if pid = Process.whereis(name) do
        DynamicSupervisor.terminate_child(:virus_total_supervisor, pid)
      end
    end)

    %{name: name, pid: pid}
  end

  test "a duplicate start leaves the original worker running", %{name: name, pid: pid} do
    assert {:error, {:already_started, ^pid}} = VirusTotal.start(name, "other key")
    assert :sys.get_state(pid) == "12345"
  end

  test "a normal stop releases the name without restarting the worker", %{name: name, pid: pid} do
    ref = Process.monitor(pid)
    assert VirusTotal.stop(name) == :stopped
    assert_receive {:DOWN, ^ref, :process, ^pid, :normal}
    await(fn -> not supervised?(pid) end)
    assert Process.whereis(name) == nil
    assert {:ok, _new_pid} = VirusTotal.start(name, "new key")
  end

  test "an abnormal exit restarts the worker with its original name and key", %{
    name: name,
    pid: pid
  } do
    Process.exit(pid, :kill)

    replacement =
      await(fn ->
        current = Process.whereis(name)
        current != pid && current
      end)

    assert supervised?(replacement)
    assert :sys.get_state(replacement) == "12345"
  end

  defp supervised?(pid) do
    Enum.any?(DynamicSupervisor.which_children(:virus_total_supervisor), fn {_, child, _, _} ->
      child == pid
    end)
  end

  defp await(check, retries \\ 100)
  defp await(check, 0), do: assert(check.())

  defp await(check, retries) do
    check.() ||
      (
        Process.sleep(10)
        await(check, retries - 1)
      )
  end

  test "ip_address_report/2", %{name: name} do
    results = VirusTotal.ip_address_report(name, "8.8.8.8")
    assert {:ok, %{}} == results
  end

  test "url_scan/2", %{name: name} do
    results = VirusTotal.url_scan(name, "http://www.google.com")
    assert {:ok, %{}} == results
  end

  test "url_report/2", %{name: name} do
    results = VirusTotal.url_report(name, "scan_id")
    assert {:ok, %{}} == results
  end

  test "domain_report/2", %{name: name} do
    results = VirusTotal.domain_report(name, "027.ru")
    assert {:ok, %{}} == results
  end

  test "file_scan/2", %{name: name} do
    results = VirusTotal.file_scan(name, "path/to/a/file")
    assert {:ok, %{}} == results
  end

  test "file_rescan/2", %{name: name} do
    resource = "99017f6eebbac24f351415dd410d522d"
    results = VirusTotal.file_rescan(name, resource)
    assert {:ok, %{}} == results
  end

  test "file_report/2", %{name: name} do
    resource = "99017f6eebbac24f351415dd410d522d"
    results = VirusTotal.file_report(name, resource)
    assert {:ok, %{}} == results
  end

  test "comment/3", %{name: name} do
    resource = "99017f6eebbac24f351415dd410d522d"
    comment = "How to disinfect you from this file... #disinfect #zbot"
    results = VirusTotal.comment(name, resource, comment)
    assert {:ok, %{}} == results
  end
end
