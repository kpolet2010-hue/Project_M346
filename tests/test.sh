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
for i in $(seq 1 30); do
  if aws s3api head-object --bucket "$OUTPUT_BUCKET" --key "$ERGEBNIS" --region "$REGION" > /dev/null 2>&1; then
    break
  fi
  sleep 2
done

# JSON herunterladen (Timeout nach 60s)
aws s3 cp "s3://$OUTPUT_BUCKET/$ERGEBNIS" "$ERGEBNIS" --region "$REGION" > /dev/null
echo "Ergebnis gespeichert: $ERGEBNIS"

# Ausgabe
echo "Erkannte Personen:"
ANZAHL=$(jq '.CelebrityFaces | length' "$ERGEBNIS")
if [ "$ANZAHL" -eq 0 ]; then
  echo "  keine bekannte Person erkannt"
else
  jq -r '.CelebrityFaces[] | "  \(.Name): \(.MatchConfidence)%"' "$ERGEBNIS"
fi
