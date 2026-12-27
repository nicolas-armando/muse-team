[Setup]
AppId=MuseTeam.Windows
AppName=Muse Team
AppVersion=1.2.1
AppPublisher=Muse Team contributors
AppPublisherURL=https://github.com/nicolas-armando/muse-team
DefaultDirName={localappdata}\Programs\Muse Team
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.19041
DisableProgramGroupPage=yes
WizardStyle=modern
SetupIconFile=Team.ico
UninstallDisplayIcon={app}\MuseTeam.exe
OutputDir=out
OutputBaseFilename=Muse-Team-1.2.1-Windows-x64-Setup
Compression=lzma2/fast
SolidCompression=yes
[Files]
Source: "out\app\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs
[Icons]
Name: "{autoprograms}\Muse Team"; Filename: "{app}\MuseTeam.exe"
[Run]
Filename: "{app}\MuseTeam.exe"; Description: "Buka Muse Team"; Flags: nowait postinstall skipifsilent
