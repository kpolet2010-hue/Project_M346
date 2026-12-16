# Testprotokoll: Test-Script

Protokoll der Tests mit [tests/test.sh](../../test.sh). Alle Befehle werden im Hauptordner des Repositories ausgeführt. Die Testdateien liegen in `testdateien/`, die Ergebnisse in `ergebnisse/` und die Screenshots in `bilder/`. Die Tests 3, 4, 6 und 7 wurden nur manuell durchgeführt und sind separat protokolliert, siehe [Übersicht](../../README.md#testprotokolle).

## Test 1: Eine bekannte Person
Eine bekannte Person (`.jpg`)

```bash
bash tests/test.sh "tests/test-protokolle/testskript/testdateien/The-Rock-1434824716.jpg"
```

| Angabe | Wert |
|---|---|
| Testperson | Kiano Polet |
| Testzeitpunkt | 16.12.2026, ca. 19:45 Uhr |
| Datei | [The-Rock-1434824716.jpg](testdateien/The-Rock-1434824716.jpg) |
| Erwartetes Ergebnis | «Erkannte Personen: 1», Dwayne Johnson mit hoher MatchConfidence |
| Tatsächliches Ergebnis | «Erkannte Personen: 1 (weitere Gesichter ohne Namen: 0)», Dwayne Johnson 99.88 %, [JSON](ergebnisse/The-Rock-1434824716.jpg.json) |
| Fazit | Bestanden: Upload, Trigger, Erkennung und Ausgabe funktionieren ohne manuellen Eingriff, und die Person wurde mit hoher Sicherheit richtig erkannt |
| Empfehlung | Keine Massnahme nötig, der Normalfall funktioniert wie verlangt |

Screenshot: siehe [Terminal-Ausgabe der Tests 1, 2 und 5](#terminal-ausgabe-der-tests-1-2-und-5)

## Test 2: Zwei bekannte Personen auf einem Bild
Zwei bekannte Personen im selben Bild

```bash
bash tests/test.sh "tests/test-protokolle/testskript/testdateien/15470109_epstein-trump-img-2906927314.jpg"
```

| Angabe | Wert |
|---|---|
| Testperson | Kiano Polet |
| Testzeitpunkt | 16.12.2026, ca. 19:45 Uhr |
| Datei | [15470109_epstein-trump-img-2906927314.jpg](testdateien/15470109_epstein-trump-img-2906927314.jpg) |
| Erwartetes Ergebnis | «Erkannte Personen: 2», beide Namen mit je einer MatchConfidence |
| Tatsächliches Ergebnis | «Erkannte Personen: 2 (weitere Gesichter ohne Namen: 0)», Jeffrey Epstein 100.00 %, Donald Trump 99.81 %, [JSON](ergebnisse/15470109_epstein-trump-img-2906927314.jpg.json) |
| Fazit | Bestanden: Auch bei mehreren Personen auf einem Bild wird jede einzeln mit ihrer eigenen MatchConfidence ausgegeben |
| Empfehlung | MatchConfidence im Script auf zwei Nachkommastellen runden, damit die Ausgabe übersichtlicher wird |

Screenshot: siehe [Terminal-Ausgabe der Tests 1, 2 und 5](#terminal-ausgabe-der-tests-1-2-und-5)

## Test 5: Falsches Dateiformat (.docx statt Bild)
Word-Dokument statt Bild

```bash
bash tests/test.sh "tests/test-protokolle/testskript/testdateien/test.docx"
```

| Angabe | Wert |
|---|---|
| Testperson | Kiano Polet |
| Testzeitpunkt | 16.12.2026, ca. 19:45 Uhr |
| Datei | [test.docx](testdateien/test.docx) |
| Erwartetes Ergebnis | «Kein Ergebnis nach 60 Sekunden», es entsteht keine JSON-Datei |
| Tatsächliches Ergebnis | «Kein Ergebnis nach 60 Sekunden», keine JSON-Datei vorhanden |
| Fazit | Bestanden: Eine ungültige Datei erzeugt kein falsches Ergebnis, und das Script bricht mit einer verständlichen Meldung ab |
| Empfehlung | Dateiendung schon vor dem Hochladen im Script prüfen, damit man bei einem falschen Format nicht 60 Sekunden warten muss |

Screenshot: siehe [Terminal-Ausgabe der Tests 1, 2 und 5](#terminal-ausgabe-der-tests-1-2-und-5)

## Terminal-Ausgabe der Tests 1, 2 und 5

![Terminal-Ausgabe der Tests 1, 2 und 5](bilder/test1-2-5.png)

*Die drei Tests wurden direkt nacheinander ausgeführt. Oben stehen die Befehle, darunter die Ausgaben in derselben Reihenfolge: eine Person, zwei Personen und kein Ergebnis bei der Word-Datei.*

## Test 8: Falsche Bedienung
Script ohne Argument oder mit nicht vorhandener Datei ausführen

```bash
tests/test.sh
tests/test.sh test.png
```

| Angabe | Wert |
|---|---|
| Testperson | Alexander Wolf |
| Testzeitpunkt | 16.12.2026 |
| Datei | Keine bzw. `test.png` (nicht vorhanden) |
| Erwartetes Ergebnis | Hinweis zur Verwendung, Abbruch ohne AWS-Aufruf |
| Tatsächliches Ergebnis | Bei beiden Aufrufen erscheint «Verwendung: tests/test.sh &lt;pfad-zur-datei&gt;» |
| Fazit | Bestanden: Das Script fängt beide Bedienungsfehler ab, bevor etwas hochgeladen wird |
| Empfehlung | Bei einer nicht vorhandenen Datei zusätzlich «Datei nicht gefunden» ausgeben, damit die Ursache klar ist |

### Screenshots Test 8

![Test-Script ohne Argument](bilder/test8-ohne-argument.png)

*Aufruf ohne Argument*

![Test-Script mit nicht vorhandener Datei](bilder/test8-datei-fehlt.png)

*Aufruf mit nicht vorhandener Datei*
