; -- Languages.iss --
; Demonstrates a multilingual installation.

; SEE THE DOCUMENTATION FOR DETAILS ON CREATING .ISS SCRIPT FILES!

[Setup]
AppName=Auxilim
AppId=Auxilim Job Appliance Node
AppVerName=Auxilim Client
WizardStyle=modern
DefaultDirName={%USERPROFILE}\AppData\Auxilim
DefaultGroupName={cm:MyAppName}
UninstallDisplayIcon={app}\MyProg.exe
VersionInfoDescription=Installateur de Nodes Auxilim
VersionInfoProductName=Beta
OutputDir=output
MissingMessagesWarning=yes
NotRecognizedMessagesWarning=yes
OutputBaseFilename=AuxilimNodeInstaller
CreateAppDir=yes
PrivilegesRequired=lowest
DisableWelcomePage=yes
DisableDirPage=no

; Uncomment the following line to disable the "Select Setup Language"
; dialog and have it rely solely on auto-detection.
;ShowLanguageDialog=no

[Languages]
Name: fr; MessagesFile: "compiler:Languages\French.isl"

[Messages]
fr.BeveledLabel=French

[CustomMessages]
fr.MyDescription=Auxilim est un outil d'envoi automatique de candidature
fr.MyAppName=Auxilim
fr.MyAppVerName=1.0

[Files]
Source: "AuxilimNode.exe"; DestDir: "{app}"
Source: "windows_client_data\*"; DestDir: "{app}\windows_client_data"; Flags: ignoreversion recursesubdirs
; VC++ redistributable runtime. Extracted by VC2017RedistNeedsInstall(), if needed.
Source: "VC_redist.x64.exe"; DestDir: {tmp}; Flags: dontcopy

[Dirs]
Name: "{app}";

[Icons]
Name: "{group}\{cm:MyAppName}"; Filename: "{app}\windows_client_data\auxilim_client.exe"

[Run]
Filename: {app}\windows_client_data\auxilim_client.exe; Description: {cm:ClientLaunchProgram,{cm:AppName}}; Flags: nowait postinstall skipifdoesntexist;
Filename: {app}\AuxilimNode.exe; Description: {cm:NodeLaunchProgram,{cm:AppName}}; Flags: shellexec runhidden postinstall skipifdoesntexist;
Filename: "{tmp}\VC_redist.x64.exe"; \
  StatusMsg: "{cm:InstallingVC2017redist}"; \
  Parameters: "/quiet"; Check: VC2017RedistNeedsInstall; Flags: waituntilterminated

[CustomMessages]
AppName=mySoftwaresNiceName
NodeLaunchProgram=Lancer l'exécutable Auxilim Node [obligatoire].
ClientLaunchProgram=Lancer le client Auxilim
InstallingVC2017redist=Installation Microsoft Visual C++ Redistributable

[UninstallDelete]
Type: filesandordirs; Name: "{app}\*.*"

[UninstallRun]
; Supprime la tâche "Auxilim Node Update"
Filename: "schtasks.exe"; Parameters: "/Delete /TN ""Auxilim Node Update"" /F"; Flags: runhidden

; Supprime la tâche "Auxilim Node Execution"
Filename: "schtasks.exe"; Parameters: "/Delete /TN ""Auxilim Node Execution"" /F"; Flags: runhidden

[Code]
function VC2017RedistNeedsInstall: Boolean;
var 
  Version: String;
begin
  if RegQueryStringValue(HKEY_LOCAL_MACHINE,
       'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64', 'Version',
       Version) then
  begin
    // Is the installed version at least 14.14 ? 
    Log('VC Redist Version check : found ' + Version);
    Result := (CompareStr(Version, 'v14.14.26429.03')<0);
  end
  else 
  begin
    // Not even an old version installed
    Result := True;
  end;
  if (Result) then
  begin
    ExtractTemporaryFile('VC_redist.x64.exe');
  end;
end;
