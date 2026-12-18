#define AppName "JOESPH"
; The version comes from pubspec.yaml, passed by CI as /DAppVersion=x.y.z.
; The fallback keeps a manual ISCC run working.
#ifndef AppVersion
  #define AppVersion "0.2.0"
#endif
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
