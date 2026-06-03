$ShortcutFile = "$([Environment]::GetFolderPath('Desktop'))\Minimi Audio Player.lnk"
$CurrentFolder = [Environment]::CurrentDirectory
$ScriptPath = "`"$CurrentFolder\minimi audio player.ps1`""

$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($ShortcutFile)

$Shortcut.TargetPath = "$CurrentFolder\run.bat"
$Shortcut.Arguments = "-File $($ScriptPath)"
$Shortcut.WorkingDirectory = $CurrentFolder
$Shortcut.IconLocation = "$CurrentFolder\icon\Minimi Audio Player.ico"
$Shortcut.Save()
