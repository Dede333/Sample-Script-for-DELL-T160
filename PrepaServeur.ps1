# Create new constante for computer name pattern
New-Variable PatternName -Option Constant -Value "SR25HOST-*"
New-Variable UserProfil -Option Constant -Value "Dede333"

# Create a new logical partition on disk 0 (Raid 1 on 2*disk with label raid: vDisk-PROD)
#Get-Disk 0 | New-Partition -UseMaximumSize | Format-Volume -FileSystem REFS -AllocationUnitSize 65536 -NewFileSystemLabel "HyperV" -SetIntegrityStreams $false

# Check actual computer name
if ($ComputerName -like $PatternName)
{
  $Reply = Read-Host "Would you like to change the computer name (y/n) ?"
}   
else
{
  $Reply = "y"
}

if ($Reply = "y")
{
  # Rename computer
  do {
	  $Continue = $False
	  $ComputerName = Read-Host "Enter the name of the machine (SR25HOST-xxxxxx)"
	  if ($ComputerName -like $PatternName) {
	    $Continue = $True
	  }
	  else {
		  $Continue = $False
	  }
  } Until ($Continue)
  Write-Host "New hostname is: $ComputerName"
  #Rename-Computer -NewName $ComputerName
}

# Retreive logical drive

#$CLE = (Get-WmiObject WIN32_LogicalDisk | Where { $_.VolumeName -eq 'DVD_ROM' }).DeviceID
$HyperV = (Get-WmiObject Win32_LogicalDisk | Where { $_.VolumeName -eq 'HyperV' }).DeviceID
Write-Host "Volume label HyperV detected is: $HyperV"
if ($Null -eq $HyperV){
  Write-Host "No HyperV volume detected !, script is stopped."
  Exit
}

# Run WindowsUpdate (control update)
#Start "$CLE\PrepaServeur22\WinUpdate.bat"

# Connect to share folder, use ask secure password
$Password = Read-Host 'Mot de passe' -AsSecureString
$BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Password)
Write-Host "Connecting to share folder, please waiting..."
$Result = (Start-Process -FilePath "net.exe" -ArgumentList "use","z:","\\127.0.0.1\d$" -Wait -Passthru).ExitCode
Write-Host "Exit code from last command: $Result"

# Copy Final Script
Write-Host "Copying powershell Post_Integration_V1.0.ps1 file on administrator desktop..."
$Result = (Start-Process -FilePath "xcopy.exe" -ArgumentList "z:\Post_Integration_V1.0.ps1","C:\Users\dede333\Desktop" -Wait -Passthru).ExitCode
Write-Host "Exit code from last command: $Result"

# Copy Dell_Tools folders to HyperV volume on _Sources folder
Write-Host "Copying Dell_Tools folder on HyperV volume to _Sources folder..."
$Result = (Start-Process -FilePath "robocopy.exe" -ArgumentList "Z:\Dell_Tools","${HyperV}\_Sources\Dell_Tools","/E","/R:5","/W:5" -Wait -Passthru).ExitCode
Write-Host "Exit code from last command: $Result"

# Install OM-ISM
# $params=@("/qn", "/l*v", "e:/tmp/surfaceruntime.log";"/i";"\\nas\lui\tools\surfaceruntime2.msi")
# (Start-Process -FilePath msiexec.exe -ArgumentList $params -Wait -Passthru).ExitCode
# ${HyperV}\_Sources\Dell_Tools\OM-iSM-Dell-Web-X64-5.4.2.0-4048\iSM\windows
# ${HyperV}\_Sources\Dell_Tools\OM-SrvAdmin-Dell-Web-WINX64-11.1.0.0-5758_A01\windows\SystemsManagementx64

Write-Host "Installing ISM..."
$Result = (Start-Process -FilePath "msiexec.exe" -ArgumentList "/i","${HyperV}\_Sources\Dell_Tools\OM-iSM-Dell-Web-X64-5.4.2.0-4048\iSM\windows\iDRACSvcMod.msi","/passive","/Log ISM_Log.txt" -Wait -Passthru).ExitCode
Write-Host "Exit code from last command: $Result"

#cd "${HyperV}\_Sources\Dell_Tools\ISM\OM-ISM-Dell-Web-X64-4.1.0.0.-2410-A00\ISM\Windows"
#msiexec /i iDRACSvcMod.msi /passive /log G:\OM_Log.txt
#Start-Sleep -Seconds 40

# Install OM_OMSA
Write-host "Installing OMSA..."
$Result = (Start-Process -FilePath "msiexec.exe" -ArgumentList "/i","${HyperV}\_Sources\Dell_Tools\OM-SrvAdmin-Dell-Web-WINX64-11.1.0.0-5758_A01\windows\SystemsManagementx64\SysMgmtx64.msi","TRANSFORMS=1036.mst","/passive","/Log OMSA_Log.txt" -Wait -Passthru).ExitCode
Write-host "Exit code from last command: $Result"

#cd "${HyperV}\_Sources\Dell_Tools\OMSA\OM-SrvAdmin-Dell-Web-X64-10.2.0.0-4631-A00 (1)\Windows\SystemsManagementx64"
#msiexec /i SysMgmtx64.msi TRANSFORMS=1036.mst /passive /log G:\OMSA_Log.txt
#Start-Sleep -Seconds 45

# Mount SSU media for update Server

Write-Host "Mount SUU_960-x64-WIN-271.iso file on explorer and start it for upgrade server..."
$ISO = "${HyperV}\_Sources\Dell_Tools\T160\SUU_960-x64-WIN-271.iso"
$MountISO = Mount-DiskImage -ImagePath $ISO -StorageType ISO -PassThru

# Retreive letter from ISO media SSU

$LetterISO = ($MountISO | Get-Volume).DriveLetter
Write-Host "ISO letter for SSU disk is: $LetterISO"

#Start-Sleep -Secondes 10

Write-Host "Launch upgrade server system (SSU)..."
$Result = (Start-Process -FilePath "$($LetterISO):\suulauncher.exe" -Wait -Passthru).ExitCode
Write-Host "Exit code from last command: $Result"
#Start -FilePath "$($LetterISO):\suulauncher.exe"

#Read-Host "Appuyez sur la touche ENTREE pour continuer vers le script final..."

# Run Final Script
Write-Host "Running script final..."
#C:\Users\$ProfilName\Desktop\Post_Integration_v1.0.ps1
powershell -ExecutionPolicy Bypass -File "C:\Users\$UserProfil\Desktop\Post_Integration_V1.0.ps1"

# Disconnect share folder, logical drive z:
Write-Host "Disconnecting z: share folder, please waiting..."
$Result = (Start-Process -FilePath "net.exe" -ArgumentList "use","z:","/delete" -Wait -Passthru).ExitCode
Write-Host "Exit code from last command: $Result"

#Read-host "Appuyez sur la touche ENTREE pour redémarrer la machine..."

# Restart the system
Write-Host "Restart system..."
#Restart-Computer

