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

Die Tests sind für den Lauf mit [test.sh](test.sh) vorgesehen. Das Protokoll liegt gesammelt in [test-protokolle/testskript](test-protokolle/testskript/README.md) mit Testperson, Testzeitpunkt, Screenshots, Ergebnis und Fazit. Die Spalte «Ergebnis» zeigt, was manuell beobachtet wurde, bis die Läufe mit `test.sh` eingetragen sind.

| Nr. | Testfall | Erwartung | Ergebnis | Protokoll |
|---|---|---|---|---|
| 1 | Eine bekannte Person (`.jpg`) | Name mit hoher MatchConfidence | Dwayne Johnson 99.88 % (manuell) | [Test 1](test-protokolle/testskript/README.md#test-1-eine-bekannte-person) |
| 2 | Zwei bekannte Personen im selben Bild | Beide Namen mit je einer MatchConfidence | Zwei Personen erkannt (manuell) | [Test 2](test-protokolle/testskript/README.md#test-2-zwei-bekannte-personen-auf-einem-bild) |
| 3 | Foto einer unbekannten Person | «Erkannte Personen: 0 (weitere Gesichter ohne Namen: 1)» | Ein Gesicht ohne Namen (manuell) | [Test 3](test-protokolle/testskript/README.md#test-3-gesicht-ohne-namen) |
| 4 | Bekannte Person als `.png` | Wie Test 1 | Sean Combs 100.00 % (manuell) | [Test 4](test-protokolle/testskript/README.md#test-4-zweites-bildformat-png) |
| 5 | `.docx` statt Bild | Kein Ergebnis nach 60 Sekunden | Kein Ergebnis nach 60 s (manuell) | [Test 5](test-protokolle/testskript/README.md#test-5-falsches-dateiformat-docx-statt-bild) |
| 6 | Bild mit Leerzeichen im Namen | Wie Test 1, Ergebnis `jeff bezos.jpg.json` | Jeff Bezos 100.00 % (manuell) | [Test 6](test-protokolle/testskript/README.md#test-6-dateiname-mit-leerzeichen) |
| 7 | Zwei Läufe gleichzeitig | Beide Läufe funktionieren fehlerfrei | Beide mit Ergebnis (manuell) | [Test 7](test-protokolle/testskript/README.md#test-7-zwei-läufe-gleichzeitig) |
| 8 | Script ohne Argument oder mit nicht vorhandener Datei | Hinweis zur Verwendung, Abbruch ohne AWS-Aufruf | Verwendungshinweis (mit `test.sh`) | [Test 8](test-protokolle/testskript/README.md#test-8-falsche-bedienung) |

Nicht getestet wird die maximale Dateigrösse: Ohne ein echtes, sehr grosses Bild lässt sich der Fehler nicht von einem ungültigen Format unterscheiden. Rechte, Trigger und Erkennungsqualität gehören zum AWS-Service selbst.