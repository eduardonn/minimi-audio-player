param (
	[string]$SongName,
	[switch]$Init,
	[switch]$UpdateSongList
)

. .\src\globals.ps1
$SONGS_COUNT_FILE_PATH = "data\songs_count.txt"

function Init-List {
	param([string]$FileName)

	Write-Host "Initializing list..."

	$strBuilder = [System.Text.StringBuilder]::new()
    $songSet = [System.Collections.Generic.HashSet[string]]::new()

	Get-ChildItem -Recurse -Name -Include $AUDIO_EXTENSIONS_TO_SEARCH_FOR | ForEach-Object {
		$songNameNoFolder = [System.IO.Path]::GetFileName($_)
		if ($songSet.Add($songNameNoFolder)) {
			$strBuilder.Append("$songNameNoFolder`t`t0`n") > $null
		} else {
			Write-Host "Repeated: $_" -f DarkCyan
		}
	}

	$strBuilder.ToString() > $FileName
}

function Check-File-And-Create {
	param([string]$FileName)
	if (-not (Test-Path $FileName)) {
		Init-List $FileName
	}
}

if ($UpdateSongList) {
    $songSet = [System.Collections.Generic.HashSet[string]]::new()
	Get-Content -Path $SONGS_COUNT_FILE_PATH | ForEach-Object {
		$songNameNoFolder = $_.Split("`t`t")[0]
		if (-not $songSet.Add($songNameNoFolder)) {
			Write-Host "Duplicated element in song count file: $_ `|" -f DarkYellow
		}
	}

	$strBuilderSongsToAdd = [System.Text.StringBuilder]::new()
	Get-ChildItem -Recurse -Name -Include "*.opus" | ForEach-Object {
		$nameNoFolder = [System.IO.Path]::GetFileName($_.Split("`t`t")[0])
		if (-not $songSet.Contains($nameNoFolder)) {
			Write-Host "Adding: $nameNoFolder" -f DarkCyan
			$strBuilderSongsToAdd.Append($nameNoFolder + "`t`t0`n") > $null
		}
	}
	
	if ($strBuilderSongsToAdd.Length -ne 0) {
		$strBuilderSongsToAdd.ToString() >> $SONGS_COUNT_FILE_PATH
	}

	Write-Host "List updated successfully!" -f DarkBlue
	exit
}

if ($Init) {
	Init-List $SONGS_COUNT_FILE_PATH
	Write-Host 
	exit
}

if ($SongName -eq $null -or $SongName -eq "") {
	Write-Host "Song name not provided in parameter `$SongName" -ForegroundColor Red
	exit
}

Check-File-And-Create -FileName $SONGS_COUNT_FILE_PATH

# Find song in songs file
$songNameNoFolder = [System.IO.Path]::GetFileName($SongName)
$strBuilder = [System.Text.StringBuilder]::new()

Get-Content -Path $SONGS_COUNT_FILE_PATH | ForEach-Object {
	$pair = $_.Split("`t`t")
	$currentSongName = $pair[0]
	if ($currentSongName.Length -eq 0) {
		return
	}
	$timesListened = $pair[2]
	# Write-Host "$currentSongName -- $timesListened"
	$strBuilder.Append($currentSongName + "`t`t") > $null
	if ($currentSongName -eq $songNameNoFolder) {
		$strBuilder.Append($timesListened.ToInt32($null) + 1) > $null
		$strBuilder.Append("`n") > $null
	} else {
		$strBuilder.Append($timesListened + "`n") > $null
	}
}

$strBuilder.ToString() > $SONGS_COUNT_FILE_PATH

# PowerShell -NoExit -NoLogo