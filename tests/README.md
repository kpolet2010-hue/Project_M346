# Tests

Das Test-Script [test.sh](test.sh) lädt eine Datei in den In-Bucket, wartet auf die Analyse der Lambda-Funktion und gibt die erkannten Personen aus.

Getestet wird nicht, ob AWS grundsätzlich funktioniert, sondern das Verhalten des Service bei **Sonderfällen**: eine Datei, die kein Bild ist (z. B. `.docx`), zwei Personen auf einem Bild oder ein Bild ohne bekannte Person.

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
./tests/test.sh <pfad-zur-datei>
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
Ergebnis gespeichert: tests/output/bezos.jpg.json
Erkannte Personen: 1 (weitere Gesichter ohne Namen: 0)
  Jeff Bezos: 99.99991607666016%
```

## Testprotokolle

Pro Testfall wird ein Protokoll mit Screenshots abgelegt. Mindestens 3 Testfälle sind gefordert.

| Nr. | Grenze | Testfall | Erwartung |
|---|---|---|---|
| 1 | Normalfall | Eine bekannte Person (`.jpg`) | Name mit hoher MatchConfidence |
| 2 | Mehrere Personen | Zwei bekannte Personen im selben Bild | Beide Namen mit je einer MatchConfidence |
| 3 | Gesicht ohne Namen | Foto einer unbekannten Person | «Erkannte Personen: 0 (weitere Gesichter ohne Namen: 1)» |
| 4 | Zweites Bildformat | Bekannte Person als `.png` | Wie Test 1 |
| 5 | Falsches Format | `.docx` statt Bild | Kein Ergebnis, das Script meldet nach 60 s «Kein Ergebnis» |
| 6 | Dateiname | Bild mit Leerzeichen im Namen, z. B. `jeff bezos.jpg` | Vermutlich kein Ergebnis: S3 kodiert den Namen im Event |
| 7 | Mehrfachausführung | Test 1 zweimal hintereinander | Beide Läufe funktionieren fehlerfrei |
| 8 | Falsche Bedienung | Script ohne Argument oder mit nicht vorhandener Datei | Hinweis zur Verwendung, Abbruch ohne AWS-Aufruf |

Nicht getestet wird die maximale Dateigrösse: Ohne ein echtes, sehr grosses Bild lässt sich der Fehler nicht von einem ungültigen Format unterscheiden. Rechte, Trigger und Erkennungsqualität gehören zum AWS-Service selbst.

Bei Fehlfällen (Tests 5 und 6) gehört ein Screenshot des CloudWatch-Logs der Lambda ins Protokoll, weil nur dort die Ursache steht.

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
