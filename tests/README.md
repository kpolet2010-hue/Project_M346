# Tests

Das Test-Script [test.sh](test.sh) prüft den FaceRecognition-Service Ende-zu-Ende: Es lädt ein Foto in den In-Bucket, wartet auf die Analyse der Lambda-Funktion und gibt die erkannten Personen aus.

## Voraussetzungen

| Voraussetzung | Zweck |
|---|---|
| Service ist deployed (siehe [deployment/main.sh](../deployment/main.sh)) | Buckets und Lambda müssen existieren |
| AWS CLI mit gültigen Learner-Lab-Zugangsdaten | Zugriff auf S3 |
| `jq` | JSON-Ergebnis auslesen |
| Ausgefüllte `.env` im Hauptordner (Vorlage: [.env.example](../.env.example)) | Region und Bucket-Namen |

Verwendet werden die Variablen `REGION`, `INPUT_BUCKET` und `OUTPUT_BUCKET`.

## Verwendung

Aus dem Hauptordner des Repositories:

```bash
./tests/test.sh <pfad-zum-foto.jpg>
```

Ein relativer Pfad wird ab dem Hauptordner gelesen. Das Ergebnis wird in `tests/output/<Fotoname>.json` gespeichert (nicht in Git).

## Ablauf

```mermaid
flowchart TD
    A[Start: test.sh foto.jpg] --> B[.env lesen:<br>REGION, INPUT_BUCKET, OUTPUT_BUCKET]
    B --> C{Foto vorhanden?}
    C -- nein --> X[Hinweis und Abbruch]
    C -- ja --> D[Altes Ergebnis im Out-Bucket löschen]
    D --> E[Foto in In-Bucket hochladen]
    E --> F[Alle 2 s prüfen, ob foto.jpg.json im Out-Bucket liegt<br>maximal 60 s]
    F --> F2{Ergebnis da?}
    F2 -- nein --> Y[Fehlermeldung und Abbruch]
    F2 -- ja --> G[JSON aus Out-Bucket herunterladen]
    G --> H[Namen und MatchConfidence ausgeben]
```

*Abbildung 1: Ablauf des Test-Scripts. Es gibt zwei Abbrüche: fehlendes Foto und kein Ergebnis nach 60 s.*

## Zusammenspiel mit dem Service

```mermaid
sequenceDiagram
    actor T as Tester
    participant S as test.sh
    participant I as In-Bucket
    participant L as Lambda
    participant R as Rekognition
    participant O as Out-Bucket

    T->>S: ./tests/test.sh foto.jpg
    S->>O: altes Ergebnis löschen
    S->>I: Foto hochladen
    I->>L: Trigger (ObjectCreated)
    L->>I: Foto lesen
    L->>R: RecognizeCelebrities
    R-->>L: CelebrityFaces
    L->>O: foto.jpg.json speichern
    loop alle 2 s, max. 60 s
        S->>O: Ergebnis vorhanden?
    end
    S->>O: JSON herunterladen
    S-->>T: Name und MatchConfidence
```

*Abbildung 2: Der Tester sieht nur `test.sh`. Alles zwischen Hochladen und Speichern (Trigger bis Ergebnis) läuft automatisch in AWS.*

## Vereinbarungen mit der Lambda-Funktion

Das Test-Script setzt voraus:

| Annahme | Beschreibung |
|---|---|
| Dateiname des Ergebnisses | `<Fotoname>.json`, z. B. `bezos.jpg.json` |
| Inhalt | Antwort von `RecognizeCelebrities` mit dem Feld `CelebrityFaces` |
| Felder pro Person | `Name` und `MatchConfidence` |

## Beispielausgabe

Die Form der Ausgabe (Werte aus dem Beispiel der Aufgabenstellung):

```text
Lade bezos.jpg in <INPUT_BUCKET> hoch ...
Warte auf Analyse ...
Ergebnis gespeichert: bezos.jpg.json
Erkannte Personen:
  Jeff Bezos: 99.99991607666016%
```

## Testprotokolle

Pro Testfall wird ein Protokoll mit Screenshots abgelegt. Mindestens 3 Testfälle sind gefordert.

| Nr. | Testfall | Foto | Erwartung |
|---|---|---|---|
| 1 | Bekannte Person | *(noch festlegen)* | Name wird mit hoher MatchConfidence ausgegeben |
| 2 | Zweite bekannte Person | *(noch festlegen)* | Name wird mit hoher MatchConfidence ausgegeben |
| 3 | Foto ohne bekannte Person | *(noch festlegen)* | «keine bekannte Person erkannt» |
| 4 | Script zweimal mit demselben Foto ausführen | wie Test 1 | Beide Läufe funktionieren fehlerfrei |

Vorlage für jedes Protokoll:

| Angabe | Wert |
|---|---|
| Testperson | |
| Testzeitpunkt | |
| Foto | |
| Erwartetes Ergebnis | |
| Tatsächliches Ergebnis | |
| Screenshot | |
| Fazit und Empfehlung | |
