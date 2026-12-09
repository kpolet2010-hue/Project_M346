# AWS Face-Recognition-Service (M346)

Dieses Projekt stellt eine serverlose Pipeline bereit, die hochgeladene Bilder mit Amazon Rekognition auf bekannte Persönlichkeiten untersucht. Eine AWS Lambda Funktion speichert die vollständige Antwort des Dienstes anschliessend als JSON-Datei in einem S3 Output Bucket.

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

2. `.env` mit eindeutigen S3-Bucket-Namen und den übrigen Deployment-Werten ausfüllen. `SOURCE_FOLDER` muss relativ zum Deployment-Arbeitsverzeichnis auf `src` zeigen, beispielsweise `../src`.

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

Das Deployment macht den Input-Bucket öffentlich beschreibbar und den Output-Bucket öffentlich lesbar. Damit können beliebige Personen Bilder hochladen und Ergebnisse abrufen. Verwende deshalb keine vertraulichen oder persönlichen Bilder und nur Test-Buckets.

## Projektstruktur

| Pfad | Inhalt |
|---|---|
| [`src/`](./src/) | Lambda-Funktion, Node.js-Abhängigkeiten |
| [`deployment/`](./deployment/) | Deployment-Script + [Anleitung](./deployment/README.md) |
| [`tests/`](./tests/) | Integrationstest + [Test-Dokumentation](./tests/README.md) |
| [`docs/`](./docs/) | [Übersicht der Dokumentation](./docs/README.md) |

## KI-Nutzung

Bei folgenden Komponenten wurde KI verwendet, sonst kann davon ausgegangen werden, dass KI nicht verwendet wurde.

| Komponent | Umfang | Tool |
|---|---|---|
| `deployment/main.sh` | Template für Funktions-Kommentare, Überprüfung der Notwendigkeit von Linien, Hilfe bei der Rerunability | [Claude Chat](https://claude.ai/)
| `deployment/README.md` | Empfehlungen für Inhalt (Themen), Mermaid Diagramm | [Claude Chat](https://claude.ai/)
| `tests/test.sh` | Grundgerüst und Ablauf; von David Krnetic geprüft und angepasst (Header, Kommentare, Variablennamen, Sonderfälle) | [Claude Code](https://claude.ai/code) |
| `tests/README.md` | Struktur, Mermaid-Diagramme und Erklärungen; von David Krnetic geprüft und ergänzt, Testprotokolle selbst erstellt | [Claude Code](https://claude.ai/code) |
| `src/index.js` | Unterstützung bei Implementierung und Verbesserung der Lambda-Funktion, Fehlerbehandlung, Validierung, Timeout-Handling und Code-Kommentaren | [Claude Chat](https://claude.ai/) |
| `src/README.md` | Unterstützung bei der Strukturierung und Kürzung der Dokumentation, Erstellung von Mermaid-Diagrammen sowie Beschreibung der benötigten npm-Pakete und Funktionen | [Claude Chat](https://claude.ai/) |