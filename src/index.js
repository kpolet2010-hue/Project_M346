/*
    Autor: Kiano Polet
    Datum: 2026-12-09
    Beschreibung: Diese Datei implementiert eine AWS-Lambda-Funktion, 
    welche hochgeladene Bilder analysiert, um bekannte Persönlichkeiten mithilfe von Amazon Rekognition zu erkennen. 
    Das Ergebnis der Analyse wird anschliessend als JSON-Datei serialisiert und im definierten S3-Output-Bucket gespeichert.

    Quellen:
    - Rekognition, Erkennung bekannter Persönlichkeiten: https://docs.aws.amazon.com/rekognition/latest/dg/celebrities.html
    - Rekognition API, RecognizeCelebrities: https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html
    - Lambda mit Node.js: https://docs.aws.amazon.com/lambda/latest/dg/lambda-nodejs.html
    - Lambda mit S3-Trigger: https://docs.aws.amazon.com/lambda/latest/dg/with-s3.html
    - AWS SDK für JavaScript v3, Rekognition: https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/
    - AWS SDK für JavaScript v3, S3: https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/s3/
    - AbortController (Timeout): https://developer.mozilla.org/en-US/docs/Web/API/AbortController
    - KI-Unterstützung: ChatGPT (https://chatgpt.com/), Details siehe Abschnitt "KI-Nutzung" im README.md
*/

// Imports der AWS Services und Clients
import { S3Client, PutObjectCommand } from "@aws-sdk/client-s3";
import {
    RekognitionClient,
    RecognizeCelebritiesCommand,
} from "@aws-sdk/client-rekognition";

// AWS Clients
const s3 = new S3Client({});
const rekognitionClient = new RekognitionClient({});

// Einstiegspunkt der Lambda-Funktion: wird beim Hochladen eines Bildes durch das S3-Event gestartet,
// lässt das Bild von Rekognition analysieren und speichert das Ergebnis
export async function handler(event) {
    const { outputBucket, inputBucket, imageKey } = validateEnvironment(event); 

    const command = new RecognizeCelebritiesCommand({
        Image: {
            S3Object: {
                Bucket: inputBucket,
                Name: imageKey
            }
        }
    });

    // Startet die Celebrity-Erkennung mit dem hochgeladenen Bild im Input-Bucket.
    const result = await rekognitionClient.send(command);

    // Prüft, ob Rekognition ein Ergebnis zurückgegeben hat
    if (!result) {
        throw new Error("Rekognition did not return a result");
    }

    const celebrities = result.CelebrityFaces || [];


    celebrities.forEach((celebrity) => {
        console.log(
            `Name: ${celebrity.Name}, Confidence: ${celebrity.MatchConfidence}%`
        );
    });

    await saveResult(result, outputBucket, imageKey);
    console.log("Recognition completed!");
}

// Speichert das Analyseergebnis als JSON-Datei (<Bildname>.json) im Output-Bucket
async function saveResult(result, outputBucket, imageKey) {
    const outputKey = `${imageKey}.json`;
    const jsonData = JSON.stringify(result, null, 2);

    const command = new PutObjectCommand({
        Bucket: outputBucket,
        Key: outputKey,
        Body: jsonData,
        ContentType: "application/json"
    });

    // Erstellt einen AbortController, damit ein laufender S3-Request abgebrochen werden kann
    const controller = new AbortController();
    // Startet einen Timer, der den S3-Request nach 15 Sekunden abbricht
    const timeout = setTimeout(() => controller.abort(), 15000);

    try {
        // Sendet den PutObject-Request an S3
        // Das AbortSignal ermöglicht es, den Request bei einem Timeout abzubrechen
        await s3.send(command, {
            abortSignal: controller.signal
        });
    } catch (error) {
        // Gibt den aufgetretenen Fehler in der CloudWatch-Konsole aus
        console.error("Failed to save result to S3:", error);
        // Wirft den Fehler erneut, damit AWS Lambda den fehlgeschlagenen Aufruf erkennt
        throw error;
    } finally {
        // Entfernt den Timer, sobald der Request abgeschlossen oder fehlgeschlagen ist
        clearTimeout(timeout);
    }
}

// Funktion, um die Dateiendung eines Dateinamens herauszufinden
function getFileEnding(fileName) {
    // split(".") teilt den Dateinamen an jedem Punkt in ein Array auf.
    // pop() gibt das letzte Element zurück, also die Dateiendung.
    // toLowerCase() wandelt diese in Kleinbuchstaben um.    
    return fileName.split(".").pop().toLowerCase();
}

// Validiert die wichtigsten Input/Output Parameter der Lambda Funktion 
function validateEnvironment(event) {

    // Prüft, ob das S3-Event vorhanden ist
    // ?. prüft, ob der Wert links davon null oder undefined ist
    if (!event?.Records?.length) {
        throw new Error("Invalid S3 Event");
    }

    const outputBucket = process.env.OUTPUT_BUCKET;
    const record = event.Records[0];
    const s3Event = record?.s3;

    const inputBucket = s3Event?.bucket?.name;

    // Dekodiert den S3 Object-Key, damit Sonderzeichen und Leerzeichen korrekt verarbeitet werden
    const imageKey = decodeURIComponent(s3Event?.object?.key?.replace(/\+/g, " ") || "");

    // Prüft, ob der Output-Bucket vorhanden ist
    if (!outputBucket) {
        throw new Error("Environment variable OUTPUT_BUCKET not set");
    }

    // Prüft, ob Input-Bucket und Image-Key vorhanden sind
    if (!inputBucket || !imageKey) {
        throw new Error("Input bucket or image key not set");
    }

    // Ermittelt die Dateiendung
    const fileEnding = getFileEnding(imageKey);

    // Prüft, ob die Dateiendung unterstützt wird
    if (!["jpg", "jpeg", "png"].includes(fileEnding)) {
        throw new Error("Face Rekognition only allows file extensions: jpg, jpeg and png");
    }

    return {
        outputBucket,
        inputBucket,
        imageKey
    };
}