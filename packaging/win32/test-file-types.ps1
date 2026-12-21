# test-file-types.ps1 BIN: tries bin\file-types.ps1 of an unpacked release.
# release.sh runs it. It writes only under a key of its own, which it deletes,
# so the computer's own file types are not changed.
#
# It prints "ok", or what went wrong.

$ErrorActionPreference = 'Stop'
$bin = $args[0]
$script = Join-Path $bin 'file-types.ps1'
$test = 'HKCU:\Software\NeuphoriaFileTypesTest'
$classes = "$test\Classes"
$problems = @()

function Run([string[]]$options) {
	$out = & "$PSHOME\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File $script /classes $classes @options 2>&1 | Out-String
	if ($LASTEXITCODE -ne 0) { $script:problems += "file-types $options stopped with $LASTEXITCODE`: $out" }
	return $out
}
function Value([string]$key, [string]$name = '') {
	if (-not (Test-Path -LiteralPath $key)) { return $null }
	return (Get-Item -LiteralPath $key).GetValue($name)
}
function Expect([string]$what, $wanted, $got) {
	if ("$wanted" -ne "$got") { $script:problems += "$what`: wanted '$wanted', got '$got'" }
}

try {
	if (Test-Path $test) { Remove-Item $test -Recurse }

	# Nothing has the extensions: Neuphoria takes all three
	$out = Run @()
	Expect '.neu' 'Neuphoria.Program' (Value "$classes\.neu")
	Expect '.ex' 'Neuphoria.Program' (Value "$classes\.ex")
	Expect '.exw' 'Neuphoria.WindowsProgram' (Value "$classes\.exw")
	Expect '.exw runs euiw' "`"$(Join-Path $bin 'euiw.exe')`" `"%1`" %*" (Value "$classes\Neuphoria.WindowsProgram\shell\open\command")
	Expect 'the icon' "`"$(Join-Path $bin 'eui.exe')`",0" (Value "$classes\Neuphoria.Program\DefaultIcon")

	# The command a double-click runs: a file in a folder whose name has a
	# space and an &, and a program that stops with an error. (A syntax error also waits for
	# Enter first, as it does in a terminal.)
	# A double-click gives cmd.exe and the program a console of their own. This
	# program may have none: then it makes one, hidden, for them to share.
	Add-Type -Namespace NeuphoriaTest -Name Console -MemberDefinition '[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("kernel32.dll")] public static extern bool AllocConsole(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr w, int how);'
	if ([NeuphoriaTest.Console]::GetConsoleWindow() -eq [IntPtr]::Zero) {
		[NeuphoriaTest.Console]::AllocConsole() | Out-Null
		[NeuphoriaTest.Console]::ShowWindow([NeuphoriaTest.Console]::GetConsoleWindow(), 0) | Out-Null
	}
	$folder = Join-Path ([IO.Path]::GetTempPath()) "neuphoria file types & test"
	New-Item -ItemType Directory -Force $folder | Out-Null
	$good = Join-Path $folder 'hello.neu'
	Set-Content -LiteralPath $good -Value 'puts(1, "hello from neuphoria\n")'
	$bad = Join-Path $folder 'bad.neu'
	Set-Content -LiteralPath $bad -Value "integer zero = 0`n? 1 / zero"
	$command = Value "$classes\Neuphoria.Program\shell\open\command"
	foreach ($file in $good, $bad) {
		$line = $command.Replace('%1', $file).Replace(' %*', '')
		$info = New-Object Diagnostics.ProcessStartInfo
		$info.FileName = $line.Substring(1, $line.IndexOf('"', 1) - 1)
		$info.Arguments = $line.Substring($line.IndexOf('"', 1) + 2)
		$info.UseShellExecute = $false
		$info.RedirectStandardInput = $true
		$info.RedirectStandardOutput = $true
		$info.RedirectStandardError = $true
		$info.WorkingDirectory = $folder
		$p = [Diagnostics.Process]::Start($info)
		$p.StandardInput.WriteLine('')
		$p.StandardInput.Close()
		$said = $p.StandardOutput.ReadToEnd() + $p.StandardError.ReadToEnd()
		if (-not $p.WaitForExit(30000)) { $p.Kill(); $problems += "the command for $file did not end" }
		$waits = ([regex]::Matches($said, 'Press')).Count
		if ($waits -ne 1) { $problems += "$(Split-Path -Leaf $file) waited $waits times for a key: $said" }
		if ($file -eq $good -and $said -notmatch 'hello from neuphoria') { $problems += "hello.neu did not run: $said" }
		if ($file -eq $bad -and $said -notmatch 'divide by 0') { $problems += "bad.neu did not show its error: $said" }
	}
	Remove-Item -LiteralPath $folder -Recurse

	# Euphoria already has .ex and .exw: they are left alone
	Run @('/remove') | Out-Null
	if (Test-Path "$classes\.neu") { $problems += '/remove left .neu' }
	if (Test-Path "$classes\Neuphoria.Program") { $problems += '/remove left Neuphoria.Program' }
	New-Item "$classes\.ex" -Force | Out-Null
	Set-ItemProperty "$classes\.ex" '(default)' 'EUConsoleApp'
	New-Item "$classes\.exw" -Force | Out-Null
	Set-ItemProperty "$classes\.exw" '(default)' 'EUWinApp'
	New-Item "$classes\EUConsoleApp\shell\open\command" -Force | Out-Null
	$out = Run @()
	Expect '.ex left to Euphoria' 'EUConsoleApp' (Value "$classes\.ex")
	Expect '.exw left to Euphoria' 'EUWinApp' (Value "$classes\.exw")
	Expect '.neu taken anyway' 'Neuphoria.Program' (Value "$classes\.neu")
	Expect 'Neuphoria offered in Open with' '' (Value "$classes\.ex\OpenWithProgids" 'Neuphoria.Program')
	if ($out -notmatch '\.ex is left alone: it opens with Euphoria') { $problems += "no word that .ex was left alone: $out" }

	# /force takes them, and /remove gives them back
	Run @('/force') | Out-Null
	Expect '.ex taken by /force' 'Neuphoria.Program' (Value "$classes\.ex")
	Run @('/force') | Out-Null # twice must not lose what was there first
	Run @('/remove') | Out-Null
	Expect '.ex given back' 'EUConsoleApp' (Value "$classes\.ex")
	Expect '.exw given back' 'EUWinApp' (Value "$classes\.exw")
	Expect 'nothing of Neuphoria left in .ex' 0 (@((Get-Item "$classes\.ex").GetValueNames()) -like 'Neuphoria*').Count
	if (Test-Path "$classes\.ex\OpenWithProgids") { $problems += '/remove left OpenWithProgids' }
	if (-not (Test-Path "$classes\EUConsoleApp\shell\open\command")) { $problems += "/remove took Euphoria's own key" }
} catch {
	$problems += "$_"
} finally {
	if (Test-Path $test) { Remove-Item $test -Recurse }
}

if ($problems.Count) {
	$problems | ForEach-Object { Write-Output $_ }
	exit 1
}
Write-Output 'ok'
