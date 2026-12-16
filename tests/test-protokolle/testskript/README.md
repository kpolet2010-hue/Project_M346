# Testprotokoll: Test-Script

Alle Tests sind für den Lauf mit [tests/test.sh](../../test.sh) vorgesehen. Die Befehle sind ab dem Hauptordner des Repositories ausführbar. Zu jedem Test steht zusätzlich, was beim manuellen Vorabtest beobachtet wurde (AWS CLI oder [lokale GUI](../../../gui/README.md)). Die manuellen Ergebnisse stammen **nicht** von `test.sh`, die Screenshots dazu liegen in den Ordnern `test1-manuell` bis `test8-manuell`. Nur Test 8 lief schon mit `test.sh`.

| Ordner | Inhalt |
|---|---|
| `testdateien/` | Hochgeladene Testdateien |
| `ergebnisse/` | JSON-Ergebnisse aus `tests/output/` |
| `bilder/` | Screenshots der Läufe mit `test.sh` |

| Nr. | Testfall | Manuell beobachtet | Lauf mit `test.sh` |
|---|---|---|---|
| 1 | [Eine bekannte Person](#test-1-eine-bekannte-person) | Dwayne Johnson 99.88 % | TODO |
| 2 | [Zwei bekannte Personen](#test-2-zwei-bekannte-personen-auf-einem-bild) | Zwei Personen erkannt | TODO |
| 3 | [Gesicht ohne Namen](#test-3-gesicht-ohne-namen) | Ein Gesicht ohne Namen | TODO |
| 4 | [Zweites Bildformat](#test-4-zweites-bildformat-png) | Sean Combs 100.00 % | TODO |
| 5 | [Falsches Format](#test-5-falsches-dateiformat-docx-statt-bild) | Kein Ergebnis nach 60 s | TODO |
| 6 | [Dateiname mit Leerzeichen](#test-6-dateiname-mit-leerzeichen) | Jeff Bezos 100.00 % | TODO |
| 7 | [Zwei Läufe gleichzeitig](#test-7-zwei-läufe-gleichzeitig) | Beide Läufe mit Ergebnis | TODO |
| 8 | [Falsche Bedienung](#test-8-falsche-bedienung) | Verwendungshinweis | Vorhanden, Angaben fehlen |

## Test 1: Eine bekannte Person

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [The-Rock-1434824716.jpg](testdateien/The-Rock-1434824716.jpg) |

Befehl:

```bash
./tests/test.sh tests/test-protokolle/testskript/testdateien/The-Rock-1434824716.jpg
```

**Erwartetes Ergebnis:** Der Name der abgebildeten Person wird mit hoher MatchConfidence ausgegeben. Die Ausgabe zeigt «Erkannte Personen: 1».

**Manuell beobachtet (nicht mit `test.sh`):** Dwayne Johnson, MatchConfidence 99.88 %. Das Ergebnis erscheint im Output-Bucket (Zeitstempel 2026-12-16 10:16:12). Ergebnisdatei: [The-Rock-1434824716.jpg.json](../test1-manuell/The-Rock-1434824716.jpg.json).

![Manueller Test 1](../test1-manuell/bilder/1.png)

*Abbildung 1: Manueller Test mit der AWS CLI. Upload in den Input-Bucket, Ergebnis im Output-Bucket.*


**Ergebnis mit `test.sh`:** TODO (Ausgabe von `test.sh` und Screenshot). JSON-Ergebnis: [The-Rock-1434824716.jpg.json](ergebnisse/The-Rock-1434824716.jpg.json). Screenshot: `bilder/test1-konsole.png`.

**Fazit und Empfehlung:** TODO

## Test 2: Zwei bekannte Personen auf einem Bild

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [15470109_epstein-trump-img-2906927314.jpg](testdateien/15470109_epstein-trump-img-2906927314.jpg) |

Befehl:

```bash
./tests/test.sh tests/test-protokolle/testskript/testdateien/15470109_epstein-trump-img-2906927314.jpg
```

**Erwartetes Ergebnis:** Beide Personen werden mit Namen und je einer MatchConfidence ausgegeben. Die Ausgabe zeigt «Erkannte Personen: 2».

**Manuell beobachtet (nicht mit `test.sh`):** Zwei Personen erkannt: Jeffrey Epstein 100.00 %, Donald Trump 99.81 %. Antwort nach ca. 2 s.

![Manueller Test 2](../test2-manuell/bilder/image.png)

*Abbildung 2: Ergebnis in der GUI mit beiden erkannten Personen.*


**Ergebnis mit `test.sh`:** TODO (Ausgabe von `test.sh` und Screenshot). Screenshot: `bilder/test2-konsole.png`.

**Fazit und Empfehlung:** TODO

## Test 3: Gesicht ohne Namen

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | TODO |

Befehl:

```bash
./tests/test.sh tests/test-protokolle/testskript/testdateien/TODO
```

**Erwartetes Ergebnis:** «Erkannte Personen: 0 (weitere Gesichter ohne Namen: 1)».

**Manuell beobachtet (nicht mit `test.sh`):** «Keine bekannte Person erkannt», ein Gesicht ohne Namen. Antwort nach ca. 5 s.

![Manueller Test 3](../test3-manuell/bilder/image.png)

*Abbildung 3: Ergebnis in der GUI für ein Foto einer unbekannten Person.*


**Ergebnis mit `test.sh`:** TODO (Ausgabe von `test.sh` und Screenshot). Screenshot: `bilder/test3-konsole.png`.

**Fazit und Empfehlung:** TODO

## Test 4: Zweites Bildformat (.png)

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | TODO |

Befehl:

```bash
./tests/test.sh tests/test-protokolle/testskript/testdateien/TODO.png
```

**Erwartetes Ergebnis:** Wie Test 1: Name mit hoher MatchConfidence.

**Manuell beobachtet (nicht mit `test.sh`):** Eine Person erkannt: Sean Combs 100.00 %. Antwort nach ca. 5 s.

![Manueller Test 4](../test4-manuell/bilder/image.png)

*Abbildung 4: Ergebnis in der GUI für eine `.png`-Datei.*


**Ergebnis mit `test.sh`:** TODO (Ausgabe von `test.sh` und Screenshot). Screenshot: `bilder/test4-konsole.png`.

**Fazit und Empfehlung:** TODO

## Test 5: Falsches Dateiformat (.docx statt Bild)

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [testdokument.docx](testdateien/testdokument.docx) |

Befehl:

```bash
./tests/test.sh tests/test-protokolle/testskript/testdateien/testdokument.docx
```

**Erwartetes Ergebnis:** Kein Ergebnis. Das Script meldet nach 60 Sekunden «Kein Ergebnis nach 60 Sekunden» und bricht ab. Im Output-Bucket entsteht keine JSON-Datei. Das ist hier das richtige Verhalten. Im CloudWatch-Log der Lambda steht ein Fehler zur Dateiendung (erlaubt sind `jpg`, `jpeg` und `png`).

**Manuell beobachtet (nicht mit `test.sh`):** «Kein Ergebnis nach 60 Sekunden». Die GUI verweist für die Ursache auf die CloudWatch-Logs.

![Manueller Test 5](../test5-manuell/bilder/image.png)

*Abbildung 5: Meldung der GUI nach 60 Sekunden ohne Ergebnis.*


**Ergebnis mit `test.sh`:** TODO (Ausgabe von `test.sh` und Screenshot). Zusätzlich Screenshot des CloudWatch-Logs: `bilder/test5-cloudwatch.png`.

**Fazit und Empfehlung:** TODO

## Test 6: Dateiname mit Leerzeichen

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | TODO (`jeff bezos.jpg`) |

Befehl:

```bash
./tests/test.sh tests/test-protokolle/testskript/testdateien/'jeff bezos.jpg'
```

**Erwartetes Ergebnis:** Wie Test 1, das Ergebnis heisst `jeff bezos.jpg.json`.

**Manuell beobachtet (nicht mit `test.sh`):** Eine Person erkannt: Jeff Bezos 100.00 %, das Ergebnis heisst `jeff bezos.jpg.json`. Antwort nach ca. 5 s.

![Manueller Test 6](../test6-manuell/bilder/image.png)

*Abbildung 6: Ergebnis in der GUI für eine Datei mit Leerzeichen im Namen.*


**Ergebnis mit `test.sh`:** TODO (Ausgabe von `test.sh` und Screenshot). Screenshot: `bilder/test6-konsole.png`.

**Fazit und Empfehlung:** TODO

## Test 7: Zwei Läufe gleichzeitig

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | TODO (zwei gültige Dateien) |

Befehl:

```bash
# Zwei Terminals, beide Befehle möglichst gleichzeitig
./tests/test.sh tests/test-protokolle/testskript/testdateien/<datei1>
./tests/test.sh tests/test-protokolle/testskript/testdateien/<datei2>
```

**Erwartetes Ergebnis:** Beide Läufe funktionieren fehlerfrei.

**Manuell beobachtet (nicht mit `test.sh`):** Beide Läufe lieferten ein Ergebnis: Jeff Bezos 100.00 % und ein Gesicht ohne Namen.

![Manueller Test 7, Lauf 1](../test7-manuell/bilder/1.png)

*Abbildung 7: Erster Lauf in der GUI.*

![Manueller Test 7, Lauf 2](../test7-manuell/bilder/2.png)

*Abbildung 8: Zweiter Lauf in der GUI.*


**Ergebnis mit `test.sh`:** TODO (Ausgabe von `test.sh` und Screenshot). Screenshots: `bilder/test7-konsole1.png`, `bilder/test7-konsole2.png`.

**Fazit und Empfehlung:** TODO

## Test 8: Falsche Bedienung

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | keine Datei bzw. nicht vorhandene Datei |

Befehl:

```bash
./tests/test.sh
./tests/test.sh test.png
```

**Erwartetes Ergebnis:** Hinweis zur Verwendung, Abbruch ohne AWS-Aufruf.

**Manuell beobachtet (nicht mit `test.sh`):** Entfällt: Dieser Test lief bereits mit `test.sh`.


**Ergebnis mit `test.sh`:** Bei beiden Aufrufen erscheint «Verwendung: tests/test.sh <pfad-zur-datei>».

![Test 8 ohne Argument](../test8-manuell/bilder/1.png)

*Abbildung 9: `test.sh` ohne Argument.*

![Test 8 mit nicht vorhandener Datei](../test8-manuell/bilder/2.png)

*Abbildung 10: `test.sh` mit nicht vorhandener Datei.*

**Fazit und Empfehlung:** TODO

