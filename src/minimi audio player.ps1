. .\src\globals.ps1

$PROMPT_ENTER_STRING = "Enter string to search"
$PROMPT_COLOR = "Magenta"
$ERROR_COLOR = "Red"
$DIRECTORIES_TO_SEARCH_FILE_PATH = "data\directories_to_search.txt"
$SONG_PLAYED_COUNT_SCRIPT_PATH = ".\src\add_song_played_count.ps1"

function Get-DirectoriesToSearch {
	$dirs = [System.Collections.Generic.HashSet[Tuple[string, bool]]]::new()

	if (-not (Test-Path $DIRECTORIES_TO_SEARCH_FILE_PATH)) {
		return $dirs
	}

	Get-Content -Path $DIRECTORIES_TO_SEARCH_FILE_PATH | ForEach-Object {
		if ($_.Length -eq 0) { continue }
		if ($_.StartsWith("R ")) {
			$dirs.Add([System.Tuple]::Create($_.Substring(2, $_.Length - 2), $True)) > $null
		} else {
			$dirs.Add([System.Tuple]::Create($_, $False)) > $null
		}
	}

	return $dirs
}

function Prompt-SongSearch {
	param(
		[switch]$Regex
	)
	$directoriesToSearch = Get-DirectoriesToSearch

	$songsFound = [System.Collections.Generic.HashSet[string]]::new()

	if (-not $directoriesToSearch) {
		Write-Host "[ERROR] No directories to search were added" -f $ERROR_COLOR
		return $songsFound
	}

	$searchValue = Read-Host $PROMPT_ENTER_STRING
	Write-Host

	if ($Regex) {
		$songTestCondition = {
			try {
				$_.Name.ToLower() -match $searchValue.ToLower()
			} catch {
				Write-Host [ERROR] $_ "`n" -f $ERROR_COLOR
				break
			}
		}
	} else {
		$songTestCondition = {
			$_.Name.ToLower().Contains($searchValue.ToLower())
		}
	}

	foreach ($dir in $directoriesToSearch) {
		$getChildItemArgs = @{
			Path = $dir.Item1 + $(if (-not $dir.Item2) { "\*" })
			Recurse = $dir.Item2
			Include = $AUDIO_EXTENSIONS_TO_SEARCH_FOR
		}
		
		(Get-ChildItem @getChildItemArgs) | ForEach-Object {
			if (& $songTestCondition $_) {
				if (-not $_.Mode.Contains("d")) {
					if (-not $songsFound.Contains($_.FullName)) {
						Write-Host $_.Name -fore Cyan
						$songsFound.Add($_.FullName) > $null
					}
				}
			}
		}
	}

	if ($songsFound.Count -ne 0) { Write-Host }
	Write-Host $songsFound.Count -f Yellow -NoNewLine
	Write-Host " songs found"
	return $songsFound
}

function Play-Songs {
	param(
		[System.Collections.Generic.HashSet[string]]$SongsList,
		[switch]$Shuffled
	)
	$songsListArray = New-Object string[] $SongsList.Count
	$songsList.CopyTo($songsListArray);
	if ($Shuffled) {
		Write-Host Shuffling list... -f DarkGray

		for ($i = 0; $i -lt $songsListArray.Count; $i++) {
			$toIndex = Get-Random -Minimum 0 -Maximum $songsListArray.Count
			$swapTemp = $songsListArray[$toIndex]
			$songsListArray[$toIndex] = $songsListArray[$i]
			$songsListArray[$i] = $swapTemp
		}
	}
	# $process = Start-Process powershell.exe -ArgumentList "-C ffplay -autoexit -nodisp 'C:\Windows\Media\Alarm02.wav'" -PassThru -WindowStyle Hidden

	Write-Host "Playing " -f DarkGray -NoNewLine
	Write-Host $songsListArray.Count -f Yellow -NoNewLine
	if ($songsListArray.Count -gt 1) {
		Write-Host " songs..." -f DarkGray
	} else {
		Write-Host " song..." -f DarkGray
	}

	$songsListArray.ForEach({
		ffplay -autoexit -nodisp $_
		.$SONG_PLAYED_COUNT_SCRIPT_PATH -SongName $_
	})
}

function Add-DirectoryToSearch {
	$strBuilderDirs = [System.Text.StringBuilder]::new()
	$inputDir = Read-Host "Enter directory"

	$inputDir = $inputDir.Trim("`"")

	if ($inputDir.Length -eq 0) {
		return
	}

	if (-not (Test-Path $inputDir)) {
		Write-Host "[ERROR] Directory does not exist" -f $ERROR_COLOR
		return
	}

	if (-not (Test-Path $DIRECTORIES_TO_SEARCH_FILE_PATH)) {
		$inputDir > $DIRECTORIES_TO_SEARCH_FILE_PATH
		Write-Host "Directory added successfully"
		return
	}
	
	Get-Content -Path $DIRECTORIES_TO_SEARCH_FILE_PATH | ForEach-Object {
		if (-not ($_.Contains($inputDir) -AND ($_.Length - 2) -le $inputDir.Length)) {
			$strBuilderDirs.AppendLine($_) > $null
		}
	}

	while (-not $inputIsValid) {
		$recurse = Read-Host "Recursive (also search in child directories)? (y/n)"
		if ($recurse.ToLower() -eq "y") {
			$strBuilderDirs.Append("R ") > $null
			$inputIsValid = $True
		} elseif ($recurse.ToLower() -eq "n") {
			$inputIsValid = $True
		} else {
			Write-Host "[ERROR] Input must be y or n" -f $ERROR_COLOR
		}
	}

	$strBuilderDirs.Append($inputDir) > $null
	$strBuilderDirs.ToString() > $DIRECTORIES_TO_SEARCH_FILE_PATH
	Write-Host "Directory added successfully"
}

function Write-PromptOptions {
	Write-Host "[1] Search`t`t`t[2] Search with Regex`t`t`t[3] Play songs`n[4] Play songs shuffled`t`t[5] Add folder to search`t`t[q] Exit" -f $PROMPT_COLOR
}

.\src\write_logo.ps1 -Font "JS Block Letters" -Color $PROMPT_COLOR

:MainLoop
while ($True) {
	Write-Host
	Write-PromptOptions
	Write-Host

	:WaitingKeyLoop
	while ($True) {
		$option = [System.Console]::ReadKey($true)
		switch ($option.KeyChar) {
			"1" {
				$songsFound = Prompt-SongSearch
				break WaitingKeyLoop
			}
			"2" {
				$songsFound = Prompt-SongSearch -Regex
				break WaitingKeyLoop
			}
			{$_ -eq "3" -or $_ -eq "4"} { # Equal 3 or 4
				if ($songsFound.Count -eq 0) {
					Write-Host "No songs selected (you must search for songs first)"
					break WaitingKeyLoop
				}
				if ($_ -eq "3") {
					Play-Songs $songsFound
				} else {
					Play-Songs $songsFound -Shuffled
				}
				break WaitingKeyLoop
			}
			"5" {
				Add-DirectoryToSearch
				break WaitingKeyLoop
			}
			"q" {
				exit
			}
			default {
				Write-Host "`rInvalid option:" $option.KeyChar "`r" -f $ERROR_COLOR -NoNewLine
			}
		}
	}
}

PowerShell -NoExit -NoLogo
