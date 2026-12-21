# file-types.ps1: lets Windows open Neuphoria programs when they are
# double-clicked. file-types.cmd, in the folder above bin, runs it.
#
#   file-types            .neu, and .ex and .exw if no other program has them
#   file-types /force     .ex and .exw too, even if another program has them
#   file-types /remove    undo it, giving back what /force took
#
# It changes settings only for the person running it (HKEY_CURRENT_USER), so it
# needs no administrator. A .neu or .ex program runs in a console window that
# waits for a key before it closes. A .exw program runs with euiw.exe, without
# a console. The eui.exe and euiw.exe used are the ones beside this file, so
# run it again after moving the folder.
#
# /classes KEY writes under KEY instead of HKCU:\Software\Classes. The tests
# use it, so as not to change the computer's own settings.

$ErrorActionPreference = 'Stop'
$force = $false
$remove = $false
$classes = 'HKCU:\Software\Classes'
$own = $true # writing the user's own settings, not a test's

# Started by a double-click on file-types.cmd: wait, so that the window does
# not close before it can be read
function Finish([int]$code) {
	try {
		$cmd = Get-CimInstance Win32_Process -Filter "ProcessId = $((Get-CimInstance Win32_Process -Filter "ProcessId = $PID").ParentProcessId)"
		$by = Get-CimInstance Win32_Process -Filter "ProcessId = $($cmd.ParentProcessId)"
		if ($by.Name -eq 'explorer.exe') {
			Write-Host ''
			Read-Host 'Press Enter to close this window' | Out-Null
		}
	} catch {}
	exit $code
}
trap { Write-Host "file-types: $_"; Finish 1 }
for ($i = 0; $i -lt $args.Count; $i++) {
	switch -regex ($args[$i]) {
		'^[/-]force$' { $force = $true }
		'^[/-](remove|uninstall)$' { $remove = $true }
		'^[/-]classes$' { $i++; $classes = $args[$i]; $own = $false }
		'^[/-](\?|h|help)$' { Get-Content $PSCommandPath | Select-Object -Skip 3 -First 9 | ForEach-Object { $_ -replace '^# ?', '' }; Finish 0 }
		default { Write-Host "Unknown option $($args[$i]). Use /force, /remove or /help."; Finish 2 }
	}
}

$eui = Join-Path $PSScriptRoot 'eui.exe'
$euiw = Join-Path $PSScriptRoot 'euiw.exe'
foreach ($exe in $eui, $euiw) {
	if (-not (Test-Path -LiteralPath $exe)) {
		Write-Host "$exe is missing. Keep this file in Neuphoria's bin folder."
		Finish 1
	}
}
$cmd = Join-Path $env:SystemRoot 'System32\cmd.exe'

# A console program goes through cmd.exe, which waits for a key at the end, so
# its window does not close before its output can be read. The program sees
# that it shares its console, so maybe_any_key() does not wait a second time.
$programs = @{
	'Neuphoria.Program' = @{
		Name    = 'Neuphoria program'
		Command = "`"$cmd`" /d /c `"`"$eui`" `"%1`" %* & echo. & pause`""
		Icon    = "`"$eui`",0"
	}
	'Neuphoria.WindowsProgram' = @{
		Name    = 'Neuphoria Windows program'
		Command = "`"$euiw`" `"%1`" %*"
		Icon    = "`"$euiw`",0"
	}
}
$types = @(
	@{ Ext = '.neu'; Id = 'Neuphoria.Program'; Always = $true },
	@{ Ext = '.ex'; Id = 'Neuphoria.Program'; Always = $false },
	@{ Ext = '.exw'; Id = 'Neuphoria.WindowsProgram'; Always = $false }
)
$previous = 'Neuphoria.Previous' # what /force replaced, kept in the extension's key

function Get-Default([string]$key) {
	if (-not (Test-Path -LiteralPath $key)) { return '' }
	$v = (Get-Item -LiteralPath $key).GetValue('')
	if ($null -eq $v) { return '' }
	return [string]$v
}

# The program Windows opens a file with now: the user's own choice in
# "Open with", then what the user's and the computer's settings say.
function Get-Owner([string]$ext) {
	if ($own) {
		$choice = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext\UserChoice"
		if (Test-Path -LiteralPath $choice) {
			$id = (Get-Item -LiteralPath $choice).GetValue('ProgId')
			if ($id) { return @{ Id = [string]$id; Chosen = $true } }
		}
		return @{ Id = (Get-Default "Registry::HKEY_CLASSES_ROOT\$ext"); Chosen = $false }
	}
	return @{ Id = (Get-Default "$classes\$ext"); Chosen = $false }
}

function Get-Description([string]$id) {
	if ($id -match '^EU(Console|Win)App$') { return "Euphoria ($id)" }
	$root = if ($own) { 'Registry::HKEY_CLASSES_ROOT' } else { $classes }
	$name = Get-Default "$root\$id"
	if ($name) { return "$name ($id)" }
	return $id
}

function Set-Default([string]$key, [string]$value) {
	if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
	Set-ItemProperty -LiteralPath $key -Name '(default)' -Value $value
}

function Clear-Default([string]$key) {
	# Remove-ItemProperty cannot remove a key's default value
	$k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey(($key -replace '^HKCU:\\', ''), $true)
	$k.DeleteValue('', $false)
	$k.Close()
}

function Remove-IfEmpty([string]$key) {
	if (-not (Test-Path -LiteralPath $key)) { return }
	$item = Get-Item -LiteralPath $key
	if ($item.SubKeyCount -eq 0 -and $item.ValueCount -eq 0) { Remove-Item -LiteralPath $key }
}

function Tell-Windows {
	# Explorer redraws the files' icons and reads the new settings
	if (-not $own) { return }
	try {
		Add-Type -Namespace Neuphoria -Name Shell -MemberDefinition '[DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, IntPtr a, IntPtr b);'
		[Neuphoria.Shell]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)
	} catch {}
}

if ($remove) {
	foreach ($t in $types) {
		$key = "$classes\$($t.Ext)"
		if (-not (Test-Path -LiteralPath $key)) { continue }
		$item = Get-Item -LiteralPath $key
		if ((Get-Default $key) -like 'Neuphoria.*') {
			$before = $item.GetValue($previous)
			if ($before) {
				Set-ItemProperty -LiteralPath $key -Name '(default)' -Value $before
				Write-Host "$($t.Ext) opens with $(Get-Description $before) again"
			} else {
				Clear-Default $key
				Write-Host "$($t.Ext) no longer opens with Neuphoria"
			}
		}
		if ($null -ne $item.GetValue($previous)) { Remove-ItemProperty -LiteralPath $key -Name $previous }
		$with = "$key\OpenWithProgids"
		if (Test-Path -LiteralPath $with) {
			foreach ($id in $programs.Keys) {
				if ($null -ne (Get-Item -LiteralPath $with).GetValue($id)) { Remove-ItemProperty -LiteralPath $with -Name $id }
			}
			Remove-IfEmpty $with
		}
		Remove-IfEmpty $key
	}
	foreach ($id in $programs.Keys) {
		if (Test-Path -LiteralPath "$classes\$id") { Remove-Item -LiteralPath "$classes\$id" -Recurse }
	}
	Tell-Windows
	Finish 0
}

foreach ($id in $programs.Keys) {
	$p = $programs[$id]
	Set-Default "$classes\$id" $p.Name
	Set-Default "$classes\$id\DefaultIcon" $p.Icon
	Set-Default "$classes\$id\shell\open\command" $p.Command
}

$left = @()
foreach ($t in $types) {
	$ext = $t.Ext
	$key = "$classes\$ext"
	# Neuphoria is offered in "Open with" in any case
	if (-not (Test-Path -LiteralPath "$key\OpenWithProgids")) { New-Item -Path "$key\OpenWithProgids" -Force | Out-Null }
	New-ItemProperty -LiteralPath "$key\OpenWithProgids" -Name $t.Id -Value '' -PropertyType String -Force | Out-Null

	$owner = Get-Owner $ext
	$ours = $owner.Id -like 'Neuphoria.*'
	if ($owner.Id -and -not $ours -and -not $t.Always -and -not $force) {
		Write-Host "$ext is left alone: it opens with $(Get-Description $owner.Id)"
		$left += $ext
		continue
	}
	$mine = Get-Default $key # what the user's own settings say, which /remove gives back
	if ($mine -and $mine -notlike 'Neuphoria.*') {
		New-ItemProperty -LiteralPath $key -Name $previous -Value $mine -PropertyType String -Force | Out-Null
	}
	Set-Default $key $t.Id
	if ($owner.Chosen -and -not $ours) {
		Write-Host "$ext is set, but Windows remembers that you chose $(Get-Description $owner.Id) for it."
		Write-Host "    To change that, right-click a $ext file, choose Open with, then Choose another app."
	} else {
		Write-Host "$ext opens with Neuphoria"
	}
}
Tell-Windows
if ($left.Count) {
	Write-Host ''
	Write-Host "To have Neuphoria open $($left -join ' and ') files too, run: file-types /force"
	Write-Host 'Or right-click a file, choose Open with, then Neuphoria program.'
}
Write-Host "To undo all of this, run: file-types /remove"
Finish 0
