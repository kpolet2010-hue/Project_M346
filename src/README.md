## Lambda-Funktion – `index.js`

### Beschreibung

Die Datei `index.js` enthält die AWS-Lambda-Funktion zur Erkennung bekannter Persönlichkeiten mithilfe von **Amazon Rekognition**.

Die Funktion wird automatisch ausgelöst, sobald ein Bild in den definierten S3-Input-Bucket hochgeladen wird. Anschliessend wird das Bild analysiert und das vollständige Ergebnis der Erkennung als JSON-Datei im S3-Output-Bucket gespeichert.

### Ablauf der Lambda-Funktion

1. **Validierung der Eingabedaten:** Die Funktion überprüft, ob ein gültiges S3-Event vorhanden ist, ob der Output-Bucket definiert wurde und ob das hochgeladene Bild eine unterstützte Dateiendung besitzt (`.jpg`, `.jpeg` oder `.png`).
2. **Bildverarbeitung:** Der S3-Bucket und der Dateiname des hochgeladenen Bildes werden aus dem Event ausgelesen.
3. **Celebrity Recognition:** Amazon Rekognition analysiert das Bild mithilfe von `RecognizeCelebritiesCommand`.
4. **Ausgabe der Ergebnisse:** Erkannte Persönlichkeiten sowie deren Confidence-Werte werden in der AWS-CloudWatch-Konsole protokolliert.
5. **JSON-Speicherung:** Das vollständige Ergebnis wird mit `JSON.stringify()` serialisiert und mithilfe von `PutObjectCommand` im Output-Bucket gespeichert.

### Funktionen

| Funktion | Beschreibung |
|---|---|
| `handler(event)` | Haupteinstiegspunkt der Lambda-Funktion. Steuert den gesamten Verarbeitungsablauf. |
| `validateEnvironment(event)` | Überprüft das S3-Event, die Umgebungsvariablen und die Dateiendung. |
| `getFileEnding(fileName)` | Ermittelt die Dateiendung des hochgeladenen Bildes. |
| `saveResult(result, outputBucket, imageKey)` | Speichert das Rekognition-Ergebnis als JSON-Datei im Output-Bucket. |

### Fehlerbehandlung

Die Lambda-Funktion enthält verschiedene Validierungen und Fehlerbehandlungen:

- Ungültige oder fehlende S3-Event-Daten werden erkannt.
- Eine fehlende Umgebungsvariable `OUTPUT_BUCKET` führt zu einem Fehler.
- Nicht unterstützte Dateiformate werden abgewiesen.
- Fehler bei der Speicherung in S3 werden protokolliert und erneut ausgelöst.
- Ein `AbortController` bricht einen laufenden S3-Speicherrequest nach 15 Sekunden ab.

### Benötigte Umgebungsvariablen

| Variable | Beschreibung |
|---|---|
| `OUTPUT_BUCKET` | Name des S3-Buckets, in welchem die JSON-Ergebnisse gespeichert werden. |

### Benötigte AWS-Berechtigungen

Die IAM-Rolle der Lambda-Funktion benötigt die entsprechenden Berechtigungen für:

- `rekognition:RecognizeCelebrities` – Ausführung der Celebrity-Erkennung.
- `s3:GetObject` – Zugriff auf die hochgeladenen Bilder im Input-Bucket.
- `s3:PutObject` – Speicherung der JSON-Ergebnisse im Output-Bucket.
- CloudWatch Logs – Protokollierung der Ausführung und möglicher Fehler.