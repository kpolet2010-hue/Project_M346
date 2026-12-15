## Lambda-Funktion – `index.js`

Die AWS-Lambda-Funktion verarbeitet hochgeladene Bilder mithilfe von Amazon Rekognition. Erkannte Persönlichkeiten und das vollständige Analyseergebnis werden anschliessend als JSON-Datei im S3-Output-Bucket gespeichert.

### Verarbeitungsablauf

```mermaid
flowchart TD
    A["Bild wird in S3 Input-Bucket hochgeladen"] --> B["Lambda wird ausgelöst"]
    B --> C["Eingabedaten validieren"]
    C --> D["Bild mit Amazon Rekognition analysieren"]
    D --> E["Erkannte Persönlichkeiten protokollieren"]
    E --> F["Ergebnis als JSON serialisieren"]
    F --> G["JSON im S3 Output-Bucket speichern"]
```

*Abbildung 1: Ablauf der Lambda-Funktion vom Hochladen des Bildes bis zum gespeicherten Ergebnis. Schlägt ein Schritt fehl, bricht die Funktion ab und es wird kein JSON gespeichert.*

### Funktionen

| Funktion | Aufgabe |
|---|---|
| `handler()` | Steuert den Verarbeitungsablauf |
| `validateEnvironment()` | Validiert Event, Umgebungsvariablen und Dateiformat |
| `getFileEnding()` | Ermittelt die Dateiendung |
| `saveResult()` | Speichert das Ergebnis als JSON in S3 |

### Fehlerbehandlung

- Ungültige Eingabedaten und Dateiformate werden abgewiesen.
- Fehler bei AWS-Anfragen werden protokolliert und weitergegeben.
- S3-Speicheranfragen werden nach 15 Sekunden abgebrochen.

### Konfiguration

| Umgebungsvariable | Beschreibung |
|---|---|
| `OUTPUT_BUCKET` | Name des S3-Output-Buckets |

### Benötigte IAM-Berechtigungen

- `rekognition:RecognizeCelebrities`
- `s3:GetObject`
- `s3:PutObject`

### Benötigte npm-Pakete

Für die Ausführung der Lambda-Funktion werden folgende Abhängigkeiten benötigt:

| npm-Paket | Verwendung |
|---|---|
| `@aws-sdk/client-s3` | Zugriff auf S3 und Speicherung der JSON-Ergebnisse |
| `@aws-sdk/client-rekognition` | Erkennung von Persönlichkeiten mithilfe von Amazon Rekognition |

Installation:

```bash
npm install @aws-sdk/client-s3 @aws-sdk/client-rekognition
```