#!/bin/bash
# Datum: 2026-12-02
# Autor: David Krnetic
#
# Test-Script: Foto hochladen, auf Analyse warten, Ergebnis ausgeben
# Voraussetzungen: AWS CLI, jq, ausgefuellte .env im Hauptordner

# Bei einem Fehler sofort abbrechen
set -e

# Namen der Buckets und Region aus der .env lesen
cd "$(dirname "$0")/.."
source .env

# Foto aus dem 1. Argument, sonst Hinweis und Abbruch
FOTO="$1"
if [ ! -f "$FOTO" ]; then
  echo "Verwendung: $0 <pfad-zum-foto.jpg>"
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
  echo "Fehler: Nach 60 Sekunden kein Ergebnis in $OUTPUT_BUCKET. Logs der Lambda in CloudWatch prüfen."
  exit 1
fi

# JSON herunterladen (in tests/output, der Ordner ist in .gitignore)
mkdir -p tests/output
ZIEL="tests/output/$ERGEBNIS"
aws s3 cp "s3://$OUTPUT_BUCKET/$ERGEBNIS" "$ZIEL" --region "$REGION" > /dev/null
echo "Ergebnis gespeichert: $ZIEL"

# Ausgabe
echo "Erkannte Personen:"
ANZAHL=$(jq '.CelebrityFaces | length' "$ZIEL")
if [ "$ANZAHL" -eq 0 ]; then
  echo "  keine bekannte Person erkannt"
else
  jq -r '.CelebrityFaces[] | "  \(.Name): \(.MatchConfidence)%"' "$ZIEL"
fi
