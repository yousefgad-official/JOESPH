#define AppName "JOESPH"
#define AppVersion "0.1.0"
#define AppPublisher "Eng. Youssef Gad"

[Setup]
AppId={{7F3C1B52-9E64-4C1D-9A57-2B7F6C8D41A1}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\JOESPH
DefaultGroupName=JOESPH
OutputDir=..\..\dist
OutputBaseFilename=JOESPH-Setup-{#AppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\joesph.exe
DisableProgramGroupPage=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{group}\JOESPH"; Filename: "{app}\joesph.exe"
Name: "{group}\{cm:UninstallProgram,JOESPH}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\JOESPH"; Filename: "{app}\joesph.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\joesph.exe"; Description: "{cm:LaunchProgram,JOESPH}"; Flags: nowait postinstall skipifsilent
