Option Explicit
Dim shell, fso, root, executable
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
root = fso.GetParentFolderName(WScript.ScriptFullName)
executable = root & "\release\BALANCE_WebView_Preview\BALANCE.exe"
If Not fso.FileExists(executable) Then
  MsgBox "Desktop preview missing. Run scripts\build-desktop.ps1 first.", vbExclamation, "BALANCE"
  WScript.Quit 1
End If
shell.Run """" & executable & """", 1, False
