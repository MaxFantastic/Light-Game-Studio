; Build via scripts/build-installer.ps1. Game version and installer revision are separate.
#ifndef PackageVersion
  #define PackageVersion "1.4.9.1"
#endif
#ifndef PayloadDir
  #error PayloadDir must point to a freshly staged desktop publish
#endif
#ifndef RuntimeInstaller
  #error RuntimeInstaller must point to the pinned Microsoft offline installer
#endif
#define GameVersion "1.4.9"
#define RunningMutex "Local\MaxFantasticGameStudio.BALANCE.Running"

[Setup]
AppId={{A6279A2A-0578-4A61-92C5-20F34B8D8471}
AppName=余额 / BALANCE
AppVersion={#PackageVersion}
AppVerName=余额 / BALANCE v{#GameVersion}
AppPublisher=MaxFantastic Game Studio
VersionInfoVersion={#PackageVersion}
VersionInfoDescription=BALANCE Offline Setup
DefaultDirName={localappdata}\Programs\MaxFantasticGameStudio\BALANCE
DefaultGroupName=MaxFantastic Game Studio\BALANCE
DisableDirPage=no
DisableProgramGroupPage=no
DisableWelcomePage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
WizardStyle=modern
WizardSizePercent=110
SetupIconFile=assets\balance.ico
WizardImageFile=assets\wizard.bmp
WizardSmallImageFile=assets\wizard-small.bmp
WizardImageStretch=yes
OutputBaseFilename=BALANCE_Setup_1.4.9_Offline_x64
OutputDir=..
Compression=lzma2/fast
SolidCompression=yes
UninstallDisplayIcon={app}\BALANCE.exe
UninstallDisplayName=余额 / BALANCE
UsePreviousAppDir=yes
UsePreviousGroup=yes
UsePreviousTasks=yes
UsePreviousSetupType=yes
AppMutex={#RunningMutex}
SetupMutex=Local\MaxFantasticGameStudio.BALANCE.Setup
CloseApplications=no
RestartApplications=no
InfoBeforeFile=INSTALL_NOTES.txt

[Languages]
Name: "chinesesimplified"; MessagesFile: "compiler:Default.isl,ChineseSimplified.isl"

[Types]
Name: "standard"; Description: "标准安装：游戏本体"
Name: "full"; Description: "完整安装：游戏及开发者存档修改器"
Name: "custom"; Description: "自定义安装"; Flags: iscustom

[Components]
Name: "game"; Description: "游戏本体与 .NET 运行环境（必需）"; Types: standard full custom; Flags: fixed
Name: "editor"; Description: "开发者存档修改器"; Types: full; Flags: disablenouninstallwarning

[Tasks]
Name: "desktopgame"; Description: "创建游戏桌面快捷方式"; GroupDescription: "桌面快捷方式："
Name: "desktopeditor"; Description: "创建开发者修改器桌面快捷方式"; GroupDescription: "桌面快捷方式："; Components: editor; Flags: unchecked

[Files]
Source: "{#RuntimeInstaller}"; DestName: "MicrosoftEdgeWebView2RuntimeInstallerX64.exe"; Flags: dontcopy nocompression
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Excludes: "wwwroot\devtools.html,*.pdb"; Flags: ignoreversion recursesubdirs createallsubdirs solidbreak
Source: "{#PayloadDir}\wwwroot\devtools.html"; DestDir: "{app}\wwwroot"; Components: editor; Flags: ignoreversion

[Icons]
Name: "{group}\余额 BALANCE"; Filename: "{app}\BALANCE.exe"; WorkingDir: "{app}"
Name: "{group}\开发者存档修改器"; Filename: "{app}\BALANCE.exe"; Parameters: "--devtools"; WorkingDir: "{app}"; Components: editor
Name: "{group}\卸载余额 BALANCE"; Filename: "{uninstallexe}"
Name: "{userdesktop}\余额 BALANCE"; Filename: "{app}\BALANCE.exe"; WorkingDir: "{app}"; Tasks: desktopgame
Name: "{userdesktop}\余额 BALANCE 开发者修改器"; Filename: "{app}\BALANCE.exe"; Parameters: "--devtools"; WorkingDir: "{app}"; Tasks: desktopeditor; Components: editor

[InstallDelete]
Type: files; Name: "{app}\wwwroot\devtools.html"; Check: RemoveEditor
Type: files; Name: "{group}\开发者存档修改器.lnk"; Check: RemoveEditor
Type: files; Name: "{userdesktop}\余额 BALANCE 开发者修改器.lnk"; Check: RemoveEditorDesktop
Type: files; Name: "{userdesktop}\余额 BALANCE.lnk"; Check: RemoveGameDesktop

[Run]
Filename: "{app}\BALANCE.exe"; Description: "启动余额 / BALANCE"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent runasoriginaluser

[Code]
const
  RuntimeKey = 'Software\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}';
  MinimumRuntime = '149.0.4022.0';
  RuntimeSHA256 = '0625fb5c1e75be58a164e14f95aa58a3e5badb859b3d17c952385f3e4a9ff3e8';

function InitializeSetup: Boolean;
var
  Text: String;
  Previous, Current: Int64;
begin
  Result := True;
  if RegQueryStringValue(HKCU64, 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{A6279A2A-0578-4A61-92C5-20F34B8D8471}_is1', 'DisplayVersion', Text) then
    if StrToVersion(Text, Previous) and StrToVersion('{#PackageVersion}', Current) then
      if ComparePackedVersion(Previous, Current) > 0 then begin
        SuppressibleMsgBox('电脑上已有更新的 BALANCE 安装版本。请使用新版安装包。', mbError, MB_OK, IDOK);
        Result := False;
      end;
end;

function RemoveEditor: Boolean;
begin
  Result := not WizardIsComponentSelected('editor');
end;

function RemoveEditorDesktop: Boolean;
begin
  Result := RemoveEditor or not WizardIsTaskSelected('desktopeditor');
end;

function RemoveGameDesktop: Boolean;
begin
  Result := not WizardIsTaskSelected('desktopgame');
end;

function RuntimeAtRoot(Root: Integer): Boolean;
var
  Text: String;
  Version, Minimum: Int64;
begin
  Result := False;
  if RegQueryStringValue(Root, RuntimeKey, 'pv', Text) then
    if StrToVersion(Text, Version) and StrToVersion(MinimumRuntime, Minimum) then
      Result := ComparePackedVersion(Version, Minimum) >= 0;
end;

function HasRuntime: Boolean;
begin
  Result := RuntimeAtRoot(HKLM32) or RuntimeAtRoot(HKCU32) or RuntimeAtRoot(HKCU64);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Installer: String;
  ExitCode: Integer;
begin
  Result := '';
  if CheckForMutexes('{#RunningMutex}') then begin
    Result := '游戏或修改器仍在运行。请先保存并关闭窗口，再继续安装。';
    Exit;
  end;
  if HasRuntime then begin
    Log('BALANCE: compatible WebView2 Runtime found; offline prerequisite skipped.');
    Exit;
  end;
  WizardForm.StatusLabel.Caption := '正在准备 Microsoft WebView2 离线运行环境…';
  ExtractTemporaryFile('MicrosoftEdgeWebView2RuntimeInstallerX64.exe');
  Installer := ExpandConstant('{tmp}\MicrosoftEdgeWebView2RuntimeInstallerX64.exe');
  if CompareText(GetSHA256OfFile(Installer), RuntimeSHA256) <> 0 then begin
    Result := '离线运行环境校验失败。请重新获取完整安装包。';
    Exit;
  end;
  Log('BALANCE: installing bundled offline WebView2 prerequisite.');
  if not Exec(Installer, '/silent /install', '', SW_HIDE, ewWaitUntilTerminated, ExitCode) then begin
    Result := '无法启动 WebView2 离线安装程序：' + SysErrorMessage(ExitCode);
    Exit;
  end;
  Log(Format('BALANCE: WebView2 installer exit code %d.', [ExitCode]));
  if HasRuntime then begin
    NeedsRestart := ExitCode = 3010;
    Exit;
  end;
  Result := 'WebView2 运行环境未能完成安装（代码 ' + IntToStr(ExitCode) + '）。游戏文件尚未覆盖。请重试或查看安装日志。';
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  PreviousPath, NewPath: String;
begin
  Result := True;
  if CurPageID <> wpSelectDir then Exit;
  NewPath := RemoveBackslashUnlessRoot(ExpandFileName(WizardDirValue));
  PreviousPath := GetPreviousData('InstallPath', '');
  if (PreviousPath <> '') and (CompareText(NewPath, PreviousPath) <> 0) then begin
    SuppressibleMsgBox('检测到已有安装。覆盖更新请使用原安装目录：' + #13#10 + PreviousPath
      + #13#10#13#10 + '如需更换位置，请先卸载旧版；卸载会保留个人数据。', mbError, MB_OK, IDOK);
    Result := False;
  end;
  if (Length(NewPath) <= 3) or (CompareText(NewPath, ExpandConstant('{win}')) = 0)
    or (CompareText(NewPath, ExpandConstant('{%USERPROFILE}')) = 0)
    or (CompareText(NewPath, ExpandConstant('{localappdata}')) = 0) then begin
    SuppressibleMsgBox('请选择独立的 BALANCE 安装文件夹。', mbError, MB_OK, IDOK);
    Result := False;
  end;
end;

procedure RegisterPreviousData(PreviousDataKey: Integer);
begin
  SetPreviousData(PreviousDataKey, 'InstallPath', RemoveBackslashUnlessRoot(ExpandFileName(WizardDirValue)));
end;
