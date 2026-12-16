# AWS Face-Recognition-Service (M346)

Dieses Projekt stellt eine serverlose Pipeline bereit, die hochgeladene Bilder mit Amazon Rekognition auf bekannte Persönlichkeiten untersucht. Eine AWS Lambda Funktion speichert die vollständige Antwort des Dienstes anschliessend als JSON-Datei in einem S3 Output Bucket.

## Ausgangslage

Dieses Projekt entstand als Gruppenarbeit im Modul 346 «Cloudlösungen konzipieren und realisieren» am GBS St.Gallen. Der Auftrag verlangt einen Cloud-Service, der bekannte Persönlichkeiten auf Fotos automatisch erkennt.

Die wichtigsten Anforderungen sind:

- Zwei S3-Buckets: einer für die hochgeladenen Fotos, einer für die Ergebnisse
- Eine Lambda-Funktion in JavaScript (Node.js), die beim Hochladen eines Fotos automatisch startet
- Erkennung mit der Funktion `RecognizeCelebrities` von Amazon Rekognition
- Vollständiges Analyseergebnis als JSON-Datei, dazu eine übersichtliche Ausgabe der Namen und der Erkennungssicherheit (`MatchConfidence`)
- Installation und Test per Script von einem Linux-Client aus im AWS Learner Lab

## Funktionsweise

1. Ein Bild wird in den Input-Bucket hochgeladen.
2. Ein S3-Ereignis startet die Lambda Funktion.
3. Die Funktion lässt das Bild von Amazon Rekognition analysieren.
4. Das Ergebnis wird als `<Bildname>.json` im Output-Bucket gespeichert.

```mermaid
flowchart LR
    U([Benutzer]) -- "Bild hochladen" --> IN[(Input-Bucket)]
    IN -- "ObjectCreated-Ereignis" --> L[[AWS Lambda]]
    L -- "RecognizeCelebrities" --> R[Amazon Rekognition]
    R -- "Analyseergebnis" --> L
    L -- "JSON speichern" --> OUT[(Output-Bucket)]
    OUT -- "Ergebnis lesen" --> U
    IAM{{LabRole}} -. "Ausführungsrolle" .-> L
```

*Abbildung 1: Architektur des Service. Durchgezogene Pfeile zeigen den Datenfluss, der gestrichelte Pfeil die IAM-Rolle `LabRole`, mit deren Berechtigungen die Lambda-Funktion läuft.*

## Voraussetzungen

- AWS CLI mit gültigen Zugangsdaten und Berechtigungen für das Deployment in AWS
- Die IAM-Ausführungsrolle `LabRole` im AWS-Konto (z. B. in AWS Academy/Learner Lab)
- Bash, Node.js/npm und `zip` für das Deployment
- `jq` für das Test-Script

Die Shell-Scripts können unter Linux, macOS oder mit einer passenden Bash-Umgebung unter Windows (z. B. WSL oder Git Bash) ausgeführt werden.

## Konfiguration und Deployment

1. Repository klonen und eine Konfigurationsdatei anlegen:
```bash
cp .env.example .env
```

2. In `.env` bei `INPUT_BUCKET` und `OUTPUT_BUCKET` eigene Namen eintragen, da S3-Bucket-Namen weltweit eindeutig sein müssen. Die übrigen Beispielwerte können unverändert bleiben.

3. Deployment aus dem Verzeichnis `deployment` starten:
```bash
cd deployment
bash main.sh
```

Das Script erstellt oder aktualisiert die Buckets und die Lambda-Funktion und richtet
den S3-Trigger ein. Alle Variablen, Voraussetzungen und Details zum Ablauf stehen in
der [Deployment-Dokumentation](./deployment/README.md).

## Testen

Nach einem erfolgreichen Deployment kann man ein Bild mit dem Integrationstest prüfen.
Der Bildpfad wird relativ zum Repository-Hauptverzeichnis angegeben:
```bash
bash tests/test.sh ./pfad/zum/bild.jpg
```

Das Script lädt das Bild hoch, wartet auf das JSON-Ergebnis und gibt erkannte Namen und deren Match-Confidence aus. Weitere Informationen und Testprotokolle: [Test-Dokumentation](./tests/README.md).

## Sicherheit

Beide Buckets sind privat. Bilder hochladen und Ergebnisse abrufen kann nur, wer gültige Zugangsdaten für das AWS-Konto hat. Die Lambda-Funktion greift über die IAM-Rolle `LabRole` auf die Buckets und auf Amazon Rekognition zu. Zugangsdaten gehören nicht ins Repository, und die Datei `.env` ist über `.gitignore` ausgeschlossen.

## Projektstruktur

| Pfad | Inhalt |
|---|---|
| [`src/`](./src/) | Lambda-Funktion, Node.js-Abhängigkeiten |
| [`deployment/`](./deployment/) | Deployment-Script + [Anleitung](./deployment/README.md) |
| [`tests/`](./tests/) | Integrationstest + [Test-Dokumentation](./tests/README.md) |
| [`gui/`](./gui/) | Lokale Weboberfläche für manuelle Tests + [Anleitung](./gui/README.md) |
| [`docs/`](./docs/) | [Übersicht der Dokumentation](./docs/README.md) |

## Aufgabenverteilung

| Person | Aufgaben | Komponenten |
|---|---|---|
| Kiano Polet | Repository aufsetzen, Lambda-Funktion mit Rekognition-Anbindung, Dokumentation der Lambda-Funktion | [`src/`](./src/) |
| Alexander Wolf | Deployment-Script, Dokumentation des Deployments und des Projekts | [`deployment/`](./deployment/), `README.md` |
| David Krnetic | Test-Script, Testfälle, Test-Dokumentation | [`tests/`](./tests/) |

## Zeitplan

| Datum | Kiano Polet | Alexander Wolf | David Krnetic |
|---|---|---|---|
| 18.11.2026 | Repository erstellen | – | – |
| 02.12.2026 | Projektstruktur, npm-Projekt mit AWS SDK | Erste Version des Deployment-Scripts, Konfigurationsvorlage | Erste Version des Test-Scripts |
| 09.12.2026 | Lambda-Funktion, Validierung und Fehlerbehandlung, Dokumentation | Mehrfache Ausführbarkeit, Kommentare, Dokumentation | Timeout-Meldung, Sonderfälle, Test-Dokumentation |
| bis 18.12.2026 | Dokumentation ergänzen, Tests durchführen | Deployment fertigstellen, Tests durchführen | Testprotokolle fertigstellen, Tests durchführen |

## Quellen

| Thema | Link |
|---|---|
| Erkennung bekannter Persönlichkeiten | [Amazon Rekognition Developer Guide](https://docs.aws.amazon.com/rekognition/latest/dg/celebrities.html) |
| API `RecognizeCelebrities` | [Amazon Rekognition API Reference](https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html) |
| Lambda-Funktionen mit Node.js | [AWS Lambda Developer Guide](https://docs.aws.amazon.com/lambda/latest/dg/lambda-nodejs.html) |
| Unterstützte Lambda-Runtimes | [AWS Lambda Runtimes](https://docs.aws.amazon.com/lambda/latest/dg/lambda-runtimes.html) |
| Lambda mit S3-Trigger | [AWS Lambda und Amazon S3](https://docs.aws.amazon.com/lambda/latest/dg/with-s3.html) |
| S3-Event-Benachrichtigungen | [Amazon S3 User Guide](https://docs.aws.amazon.com/AmazonS3/latest/userguide/EventNotifications.html) |
| AWS SDK für JavaScript v3 | [Rekognition Client](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/), [S3 Client](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/s3/) |
| AWS CLI | [lambda](https://docs.aws.amazon.com/cli/latest/reference/lambda/), [s3api](https://docs.aws.amazon.com/cli/latest/reference/s3api/) |

## KI-Nutzung

Bei folgenden Komponenten wurde KI verwendet, sonst kann davon ausgegangen werden, dass KI nicht verwendet wurde.

| Komponente | Umfang | Tool |
|---|---|---|
| `README.md` | Formulierung der Ausgangslage, Zusammenstellung der Quellen, Bildlegende, Aufgabenverteilung und Zeitplan anhand der Commit-History | [Claude Code](https://claude.ai/code) |
| `.env.example` | Beispielwerte und Kommentare | [Claude Code](https://claude.ai/code) |
| `deployment/main.sh` | Template für Funktions-Kommentare, Überprüfung der Notwendigkeit von Linien, Hilfe bei der Rerunability; von Alexander Wolf selbst geschrieben | [Claude Chat](https://claude.ai/) |
| `deployment/README.md` | Empfehlungen für Inhalt (Themen), Mermaid Diagramm; von Alexander Wolf selbst geschrieben | [Claude Chat](https://claude.ai/) |
| `tests/test.sh` | Grundgerüst und Ablauf; von David Krnetic geprüft und angepasst (Header, Kommentare, Variablennamen, Sonderfälle) | [Claude Code](https://claude.ai/code) |
| `tests/README.md` | Struktur, Mermaid-Diagramme und Erklärungen; von David Krnetic geprüft und ergänzt, Testprotokolle selbst erstellt | [Claude Code](https://claude.ai/code) |
| `tests/test-protokolle/testskript/` | Aufbau, Befehle, erwartete Ergebnisse, Übertragung der Testwerte sowie Entwurf von Fazit und Empfehlung; Tests von den Projektmitgliedern selbst durchgeführt | [Claude Code](https://claude.ai/code) |
| `gui/` | Server, Oberfläche und Anleitung vollständig mit KI erstellt | [Claude Code](https://claude.ai/code) |
| `src/index.js` | Vorschläge zu Implementierung und Verbesserung der Lambda-Funktion, Fehlerbehandlung, Validierung, Timeout-Handling und Code-Kommentaren; Code von Kiano Polet selbst geschrieben; Quellenangaben im Header und Kommentare zu `handler()` und `saveResult()` mit Claude Code ergänzt | [ChatGPT](https://chatgpt.com/), [Claude Code](https://claude.ai/code) |
| `src/README.md` | Vorschläge zu Strukturierung und Kürzung der Dokumentation, Mermaid-Diagrammen sowie Beschreibung der benötigten npm-Pakete und Funktionen; von Kiano Polet selbst geschrieben; Bildlegende mit Claude Code ergänzt | [ChatGPT](https://chatgpt.com/), [Claude Code](https://claude.ai/code) |