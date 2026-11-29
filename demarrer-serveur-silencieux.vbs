' Demarre le serveur de dictee SANS AUCUNE FENETRE.
'
' Appele par le raccourci du dossier "Demarrage" cree par demarrage-auto.bat.
' On peut aussi le lancer a la main pour demarrer le serveur discrètement.
'
' Ne fait rien si le serveur repond deja.

Option Explicit

Dim fso, sh, root, pythonw

Set fso = CreateObject("Scripting.FileSystemObject")
Set sh  = CreateObject("WScript.Shell")

root = fso.GetParentFolderName(WScript.ScriptFullName)
pythonw = root & "\.venv\Scripts\pythonw.exe"

' Environnement absent : on sort en silence. L'extension affichera deja
' un message clair ("Impossible de joindre le serveur...") le cas echeant.
If Not fso.FileExists(pythonw) Then
  Journal "environnement introuvable : " & pythonw
  WScript.Quit 1
End If

' Deja demarre ? On ne cree pas de deuxieme instance.
If ServeurEnMarche() Then
  Journal "serveur deja en marche"
  WScript.Quit 0
End If

sh.CurrentDirectory = root
' 0 = fenetre masquee, False = ne pas attendre la fin du processus.
' Au demarrage de Windows, le serveur peut echouer s'il part trop tot (pilote
' graphique ou disque pas encore prets) : on verifie, et on retente une fois.
Dim essai, i
For essai = 1 To 2
  Journal "lancement (essai " & essai & ")"
  sh.Run """" & pythonw & """ -m server.app --log", 0, False
  For i = 1 To 60
    WScript.Sleep 1000
    If ServeurEnMarche() Then
      Journal "serveur pret apres " & i & " s"
      WScript.Quit 0
    End If
  Next
  Journal "pas de reponse apres 60 s"
Next
Journal "echec du demarrage"
WScript.Quit 1


' Ajoute une ligne horodatee a logs\demarrage.log.
Sub Journal(texte)
  On Error Resume Next
  Dim dossier, f
  dossier = root & "\logs"
  If Not fso.FolderExists(dossier) Then fso.CreateFolder dossier
  Set f = fso.OpenTextFile(dossier & "\demarrage.log", 8, True)
  f.WriteLine Now & "  " & texte
  f.Close
  On Error GoTo 0
End Sub


' Interroge /health pour savoir si le serveur tourne deja.
Function ServeurEnMarche()
  Dim http
  ServeurEnMarche = False
  On Error Resume Next
  Set http = CreateObject("MSXML2.ServerXMLHTTP.6.0")
  If Err.Number <> 0 Then Exit Function
  http.setTimeouts 400, 400, 400, 800
  http.open "GET", "http://127.0.0.1:8765/health", False
  http.send
  If Err.Number = 0 Then
    If http.status = 200 Then ServeurEnMarche = True
  End If
  On Error GoTo 0
End Function
