# Testprotokoll: Test-Script

Protokoll der Tests mit [tests/test.sh](../../test.sh). Alle Befehle werden im Hauptordner des Repositories ausgeführt. Die Testdateien liegen in den Ordnern der manuellen Tests, die Screenshots in `bilder/`.

## Test 1: Eine bekannte Person
Eine bekannte Person (`.jpg`)

```bash
bash tests/test.sh "tests/test-protokolle/test1-manuell/The-Rock-1434824716.jpg"
```

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [The-Rock-1434824716.jpg](../test1-manuell/The-Rock-1434824716.jpg) |
| Erwartetes Ergebnis | «Erkannte Personen: 1», Dwayne Johnson mit hoher MatchConfidence |
| Tatsächliches Ergebnis | TODO |
| Fazit | TODO |
| Empfehlung | TODO |

### Screenshot Test 1

TODO: `bilder/test1.png`

## Test 2: Zwei bekannte Personen auf einem Bild
Zwei bekannte Personen im selben Bild

```bash
bash tests/test.sh "tests/test-protokolle/test2-manuell/15470109_epstein-trump-img-2906927314.jpg"
```

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [15470109_epstein-trump-img-2906927314.jpg](../test2-manuell/15470109_epstein-trump-img-2906927314.jpg) |
| Erwartetes Ergebnis | «Erkannte Personen: 2», beide Namen mit je einer MatchConfidence |
| Tatsächliches Ergebnis | TODO |
| Fazit | TODO |
| Empfehlung | TODO |

### Screenshot Test 2

TODO: `bilder/test2.png`

## Test 3: Gesicht ohne Namen
Foto einer unbekannten Person

```bash
bash tests/test.sh "tests/test-protokolle/test3-manuell/Image.jpeg"
```

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [Image.jpeg](../test3-manuell/Image.jpeg) |
| Erwartetes Ergebnis | «Erkannte Personen: 0 (weitere Gesichter ohne Namen: 1)» |
| Tatsächliches Ergebnis | TODO |
| Fazit | TODO |
| Empfehlung | TODO |

### Screenshot Test 3

TODO: `bilder/test3.png`

## Test 4: Zweites Bildformat (.png)
Eine bekannte Person als `.png`

```bash
bash tests/test.sh "tests/test-protokolle/test4-manuell/1_Sean-Combs-PDiddy-24353781596558-731960679.png"
```

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [1_Sean-Combs-PDiddy-24353781596558-731960679.png](../test4-manuell/1_Sean-Combs-PDiddy-24353781596558-731960679.png) |
| Erwartetes Ergebnis | «Erkannte Personen: 1», Sean Combs mit hoher MatchConfidence |
| Tatsächliches Ergebnis | TODO |
| Fazit | TODO |
| Empfehlung | TODO |

### Screenshot Test 4

TODO: `bilder/test4.png`

## Test 5: Falsches Dateiformat (.docx statt Bild)
Word-Dokument statt Bild

```bash
bash tests/test.sh "tests/test-protokolle/test5-manuell/test.docx"
```

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [test.docx](../test5-manuell/test.docx) |
| Erwartetes Ergebnis | «Kein Ergebnis nach 60 Sekunden», es entsteht keine JSON-Datei |
| Tatsächliches Ergebnis | TODO |
| Fazit | TODO |
| Empfehlung | TODO |

### Screenshot Test 5

TODO: `bilder/test5.png`

## Test 6: Dateiname mit Leerzeichen
Bild mit Leerzeichen im Dateinamen

```bash
bash tests/test.sh "tests/test-protokolle/test6-manuell/jeff bezos.jpg"
```

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [jeff bezos.jpg](../test6-manuell/jeff%20bezos.jpg) |
| Erwartetes Ergebnis | «Erkannte Personen: 1», Jeff Bezos, das Ergebnis heisst `jeff bezos.jpg.json` |
| Tatsächliches Ergebnis | TODO |
| Fazit | TODO |
| Empfehlung | TODO |

### Screenshot Test 6

TODO: `bilder/test6.png`

## Test 7: Zwei Läufe gleichzeitig
Script in zwei Terminals gleichzeitig ausführen

```bash
bash tests/test.sh "tests/test-protokolle/test7-manuell/jeff bezos.jpg"
bash tests/test.sh "tests/test-protokolle/test7-manuell/Image.jpeg"
```

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | TODO |
| Datei | [jeff bezos.jpg](../test7-manuell/jeff%20bezos.jpg), [Image.jpeg](../test7-manuell/Image.jpeg) |
| Erwartetes Ergebnis | Beide Läufe funktionieren fehlerfrei und liefern je ihr eigenes Ergebnis |
| Tatsächliches Ergebnis | TODO |
| Fazit | TODO |
| Empfehlung | TODO |

### Screenshots Test 7

TODO: `bilder/test7-lauf1.png`

TODO: `bilder/test7-lauf2.png`

## Test 8: Falsche Bedienung
Script ohne Argument oder mit nicht vorhandener Datei ausführen

```bash
tests/test.sh
tests/test.sh test.png
```

| Angabe | Wert |
|---|---|
| Testperson | TODO |
| Testzeitpunkt | 16.12.2026 |
| Datei | Keine bzw. `test.png` (nicht vorhanden) |
| Erwartetes Ergebnis | Hinweis zur Verwendung, Abbruch ohne AWS-Aufruf |
| Tatsächliches Ergebnis | Bei beiden Aufrufen erscheint «Verwendung: tests/test.sh &lt;pfad-zur-datei&gt;» |
| Fazit | Bestanden: Das Script fängt beide Bedienungsfehler ab, bevor etwas hochgeladen wird |
| Empfehlung | Bei einer nicht vorhandenen Datei zusätzlich «Datei nicht gefunden» ausgeben, damit die Ursache klar ist |

### Screenshots Test 8

![Test-Script ohne Argument](../test8-manuell/bilder/1.png)

*Aufruf ohne Argument*

![Test-Script mit nicht vorhandener Datei](../test8-manuell/bilder/2.png)

*Aufruf mit nicht vorhandener Datei*
