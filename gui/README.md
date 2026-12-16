# Test-GUI

Lokale Weboberfläche für manuelle Tests des FaceRecognition-Service. Sie führt dieselben Schritte aus wie [tests/test.sh](../tests/test.sh) und zeigt das Ergebnis im Browser an.

## Voraussetzungen

| Voraussetzung | Zweck |
|---|---|
| Service ist deployed (siehe [deployment/README.md](../deployment/README.md)) | Buckets und Lambda-Funktion müssen existieren |
| Node.js ab Version 20 | Lokaler Webserver, keine npm-Pakete nötig |
| AWS CLI mit gültigen Learner-Lab-Zugangsdaten | Zugriff auf S3, Lambda und CloudWatch |
| Ausgefüllte `.env` im Hauptordner | Region, Bucket-Namen und Funktionsname, kann auch im GUI ausgefüllt werden |

## Verwendung

Aus dem Hauptordner des Repositories starten und danach <http://localhost:3460> öffnen:

```bash
node gui/server.js
```

1. Unter «Konfiguration» die `.env` ausfüllen und speichern. Nach einer Änderung muss das Deployment neu ausgeführt werden.
2. Prüfen, ob alle Komponenten bereit sind.
3. Datei auswählen, Testperson und erwartetes Ergebnis eintragen und den Test starten.
4. Fazit schreiben und das Testprotokoll als Markdown kopieren. Der Screenshot wird von Hand ergänzt.

Das GUI ist nur auf dem eigenen Rechner erreichbar. Beenden mit `Ctrl+C`.
