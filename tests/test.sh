#!/bin/bash
# Datum: 2026-12-02
# Autor: David Krnetic
#
# Quellen:
# - AWS CLI, s3 cp: https://docs.aws.amazon.com/cli/latest/reference/s3/cp.html
# - AWS CLI, s3 rm: https://docs.aws.amazon.com/cli/latest/reference/s3/rm.html
# - AWS CLI, s3api head-object: https://docs.aws.amazon.com/cli/latest/reference/s3api/head-object.html
# - Rekognition, Antwort von RecognizeCelebrities: https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html
# - jq Manual: https://jqlang.github.io/jq/manual/
# - KI-Unterstützung: Claude Code, Details siehe Abschnitt "KI-Nutzung" im README.md
#
# Test-Script: Datei hochladen, auf Analyse warten, Ergebnis ausgeben
# Gedacht für Sonderfälle: z.B. docx statt jpg oder zwei Personen im Bild
# Voraussetzungen: AWS CLI, jq, ausgefuellte .env im Hauptordner

# Bei einem Fehler sofort abbrechen
set -e

# Namen der Buckets und Region aus der .env lesen
cd "$(dirname "$0")/.."
source .env

# Datei aus dem 1. Argument, sonst Hinweis und Abbruch
FOTO="$1"
if [ ! -f "$FOTO" ]; then
  echo "Verwendung: $0 <pfad-zur-datei>"
  exit 1
fi

NAME=$(basename "$FOTO")
ERGEBNIS="$NAME.json"   # So speichert Lambda das Ergebnis

# Altes Ergebnis löschen, damit wir nicht ein altes Resultat lesen (mehrfach ausführbar)
aws s3 rm "s3://$OUTPUT_BUCKET/$ERGEBNIS" --region "$REGION" > /dev/null

echo "Lade $NAME in $INPUT_BUCKET hoch ..."
aws s3 cp "$FOTO" "s3://$INPUT_BUCKET/$NAME" --region "$REGION" > /dev/null

# Alle 2 Sekunden prüfen, ob das Ergebnis da ist (max 60s)
echo "Warte auf Analyse ..."
GEFUNDEN=nein
for i in $(seq 1 30); do
  if aws s3api head-object --bucket "$OUTPUT_BUCKET" --key "$ERGEBNIS" --region "$REGION" > /dev/null 2>&1; then
    GEFUNDEN=ja
    break
  fi
  sleep 2
done

# Nach 60s ohne Ergebnis abbrechen
if [ "$GEFUNDEN" = "nein" ]; then
  echo "Kein Ergebnis nach 60 Sekunden. Die Lambda hat die Datei nicht verarbeiten können"
  echo "(z.B. kein gültiges Bild). Details: Logs der Lambda in CloudWatch."
  exit 1
fi

# JSON herunterladen (in tests/output, der Ordner ist in .gitignore)
mkdir -p tests/output
ZIEL="tests/output/$ERGEBNIS"
aws s3 cp "s3://$OUTPUT_BUCKET/$ERGEBNIS" "$ZIEL" --region "$REGION" > /dev/null
echo "Ergebnis gespeichert: $ZIEL"

# Ausgabe: erkannte Personen und Gesichter, die keiner bekannten Person zugeordnet wurden
ANZAHL=$(jq '.CelebrityFaces | length' "$ZIEL")
UNBEKANNT=$(jq '.UnrecognizedFaces | length' "$ZIEL")
echo "Erkannte Personen: $ANZAHL (weitere Gesichter ohne Namen: $UNBEKANNT)"
jq -r '.CelebrityFaces[] | "  \(.Name): \(.MatchConfidence)%"' "$ZIEL"
