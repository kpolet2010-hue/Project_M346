/*
    Autor: Kiano Polet
    Beschreibung: Diese Datei implementiert eine AWS-Lambda-Funktion, 
    welche hochgeladene Bilder analysiert, um bekannte Persönlichkeiten mithilfe von Amazon Rekognition zu erkennen. 
    Das Ergebnis der Analyse wird anschliessend als JSON-Datei serialisiert und im definierten S3-Output-Bucket gespeichert.

*/

// Imports der AWS Services und Clients
import { S3Client, PutObjectCommand } from "@aws-sdk/client-s3";
import {
    RekognitionClient,
    RecognizeCelebritiesCommand,
    ContentType$
} from "@aws-sdk/client-rekognition";

// AWS Clients
const s3 = new S3Client({});
const rekognitionClient = new RekognitionClient({});

// Lambda Handler
export async function handler(event) {

    const inputBucket = event.Records[0].s3.bucket.name;
    const imageKey = event.Records[0].s3.object.key;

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

    const celebrities = result.CelebrityFaces || [];


    celebrities.forEach((celebrity) => {
        console.log(
            `Name: ${celebrity.Name}, Confidence: ${celebrity.MatchConfidence}%`
        );
    });

    await saveResult(result, event);

    console.log("Recognition completed!");

    
}

async function saveResult(result, event) {
    const outputBucket = process.env.OUTPUT_BUCKET;
    const imageKey = event.Records[0].s3.object.key;
    const outputKey = `${imageKey}.json`;
    const jsonData = JSON.stringify(result, null, 2);
    const command = new PutObjectCommand({
        Bucket: outputBucket,
        Key: outputKey,
        Body: jsonData,
        ContentType: "application/json"
    })

    // Speichert das serialisierte Rekognition-Ergebnis als JSON-Datei im Output-Bucket.
    await s3.send(command);

    console.log(`Saved successful in output bucket ${outputBucket}, output key: ${outputKey}`);
}

