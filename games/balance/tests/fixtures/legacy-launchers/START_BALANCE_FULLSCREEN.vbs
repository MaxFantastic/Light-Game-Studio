Option Explicit
' BALANCE v1.4.8 - No terminal is opened, no server is necessary.
Dim shell, fso, root, page, url, edge, chrome, candidates, i, bin, cmd
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
root = fso.GetParentFolderName(WScript.ScriptFullName)
page = root & "\release\BALANCE_v1.4.8_Standalone.html"
If Not fso.FileExists(page) Then
  MsgBox "Game file missing. Please extract the full BALANCE v1.4.8 ZIP first.", vbExclamation, "BALANCE"
  WScript.Quit 1
End If
url = "file:///" & Replace(Replace(Replace(Replace(page, "%", "%25"), "#", "%23"), " ", "/"), " ", "%20")
Set candidates = CreateObject("Scripting.Dictionary")
candidates.Add "edge1", shell.ExpandEnvironmentStrings("%ProgramFiles(x86)%") & "\Microsoft\Edge\Application\msedge.exe"
candidates.Add "edge2", shell.ExpandEnvironmentStrings("%ProgramFiles%") & "\Microsoft\Edge\Application\msedge.exe"
candidates.Add "chrome1", shell.ExpandEnvironmentStrings("%ProgramFiles%") & "\Google\Chrome\Application\chrome.exe"
candidates.Add "chrome2", shell.ExpandEnvironmentStrings("%ProgramFiles(x86)%") & "\Google\Chrome\Application\chrome.exe"
bin = ""
For Each i In candidates.Keys
  If fso.FileExists(candidates(i)) Then
    bin = candidates(i)
    Exit For
  End If
Next
If bin <> "" Then
  ' Browser app mode hides tabs and address bar. The start button requests fullscreen; exit restores a compact 1180x780 window.
  cmd = """" & bin & """ --app=""" & url & """ --window-size=1180,780 --no-first-run"
  shell.Run cmd, 1, False
Else
  ' Opens in the system's default browser (fullscreen on Start click when permitted).
  shell.Run """" & page & """", 1, False
End If
