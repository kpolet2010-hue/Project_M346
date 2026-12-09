# Face Recognition Deployment (AWS)

Bash-Script (`main.sh`), das eine Face-Recognition-Pipeline auf AWS bereitstellt:
- Input-Bucket: Der Bucket, bei dem die zu scannenden Bilder hochgeladen werden, jeder kann Bilder hochladen
- S3-Event-Benachrichtigung: Erkennt ob ein Bild im Input Bucket hochgeladen wurde und löst die Lambda-Funktion aus
- Lambda-Funktion: Erkennt welche bekannte Person im Bild ist und lädt das Ergebnis als JSON im Output Bucket hoch
- Output-Bucket: Der Bucket, bei dem die Ergebnisse als JSON Dateien verfügbar sind, jeder kann die Dateien lesen

Das Script kann mehrmals ausgeführt werden und berücksichtigt Änderungen in der Konfiguration und in der Lambda-Funktion.

## Ablauf des Scripts

```mermaid
flowchart TD
    A([Start]) --> B{.env vorhanden?}
    B -- Nein --> X([Abbruch mit Fehler])
    B -- Ja --> C[.env laden und<br/>Variablen validieren]
    C --> D[Account ID und<br/>Role ARN ermitteln]
    D --> E[out/ anlegen,<br/>alte ZIP löschen]
    E --> F["npm ci und zip<br/>im SOURCE_FOLDER"]
    F --> G["Input Bucket anlegen<br/>(öffentlich schreibbar)"]
    G --> H["Output Bucket anlegen<br/>(öffentlich lesbar)"]
    H --> I{Lambda existiert?}
    I -- Ja --> J[Code und Konfiguration<br/>aktualisieren]
    I -- Nein --> K[Funktion erstellen]
    J --> L[Auf Funktion warten,<br/>FUNCTION_ARN lesen]
    K --> L
    L --> M[S3-Invoke-Permission<br/>neu setzen]
    M --> N[S3-Event-Benachrichtigung<br/>auf Input Bucket setzen]
    N --> Z([Done])
```

## Voraussetzungen

| Tool      | Zweck                                      |
|-----------|--------------------------------------------|
| `aws`     | Zugriff auf AWS (S3, Lambda), Credentials müssen konfiguriert sein |
| `npm`     | Installation der Abhängigkeiten der Lambda-Funktion |
| `zip`     | Erstellen des Deployment-Pakets            |

IAM-Rolle `LabRole` im AWS-Account (z. B. AWS Academy / Learner Lab).

## Konfiguration

Das Script liest eine `.env`-Datei. Standardpfad ist `../.env` relativ zum Script. Er lässt sich über die Umgebungsvariable `ENV_FILE` überschreiben.

| Variable        | Beschreibung                                         | Beispiel                 |
|-----------------|------------------------------------------------------|--------------------------|
| `INPUT_BUCKET`  | Name des Input-Buckets (Upload)                      | `my-face-input`          |
| `OUTPUT_BUCKET` | Name des Output-Buckets (Ergebnisse)                 | `my-face-output`         |
| `FUNCTION_NAME` | Name der Lambda-Funktion                             | `facerecognition`        |
| `RUNTIME`       | Lambda-Runtime                                       | `nodejs20.x`             |
| `HANDLER`       | Handler der Funktion                                 | `index.handler`          |
| `REGION`        | AWS-Region                                           | `us-east-1`              |
| `SOURCE_FOLDER` | Ordner mit dem Quellcode (+ `package.json` und `package-lock.json`) | `../src` |
| `ZIP_FILE`      | Dateiname des ZIP-Archivs (kommt nach `out/`) | `function.zip`       |

Beispiel `.env`:

```env
INPUT_BUCKET=my-face-input
OUTPUT_BUCKET=my-face-output
FUNCTION_NAME=facerecognition
RUNTIME=nodejs20.x
HANDLER=index.handler
REGION=us-east-1
SOURCE_FOLDER=../src
ZIP_FILE=function.zip
```

## Verwendung

```bash
chmod +x main.sh
./main.sh

# Optional: eigene .env-Datei verwenden
ENV_FILE=/pfad/zur/.env ./main.sh
```

## Hinweise

- Beide Buckets sind bewusst öffentlich. Der Input-Bucket erlaubt anonymes Hochladen, der Output-Bucket anonymes Lesen.
- Durch `set -euo pipefail` bricht das Script bei Fehlern, ungesetzten Variablen und fehlgeschlagenen Pipes sofort ab.
- Bucket-Namen sind in S3 global eindeutig. Wähle also einen Namen, der nicht schon vergeben ist.
- Das Script muss aus dem Verzeichnis gestartet werden, in dem `out/` und `SOURCE_FOLDER` (relativer Pfad) liegen sollen.

## Autor

Alexander Wolf · Version 1.0.0