/*
    Autor: Kiano Polet
    Datum: 2026-12-16
    Beschreibung: Lokaler Webserver für manuelle Tests des FaceRecognition-Service.
    Er liefert die Oberfläche (index.html) aus und ruft für jeden Test die AWS CLI auf,
    gleich wie tests/test.sh: altes Ergebnis löschen, Datei hochladen, auf das JSON warten.

    Verwendung: node gui/server.js

    Quellen:
    - Node.js HTTP: https://nodejs.org/api/http.html
    - Node.js Child Process: https://nodejs.org/api/child_process.html
    - AWS CLI: https://docs.aws.amazon.com/cli/latest/reference/
    - KI-Unterstützung: Claude Code (https://claude.ai/code)
*/

const http = require("node:http");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { execFile } = require("node:child_process");

const PORT = Number(process.env.PORT) || 3460;
const ENV_FILE = process.env.ENV_FILE || path.join(__dirname, "..", ".env");
const ENV_TEMPLATE = path.join(__dirname, "..", ".env.example");
// Alle Variablen, die deployment/main.sh und tests/test.sh brauchen
const ENV_KEYS = [
    "INPUT_BUCKET", "OUTPUT_BUCKET", "REGION", "FUNCTION_NAME",
    "RUNTIME", "HANDLER", "SOURCE_FOLDER", "ZIP_FILE"
];
const REQUIRED = ["REGION", "INPUT_BUCKET", "OUTPUT_BUCKET", "FUNCTION_NAME"];
const MAX_UPLOAD = 20 * 1024 * 1024;
// Wie in tests/test.sh: alle 2 Sekunden prüfen, maximal 60 Sekunden
const POLL_INTERVAL = 2000;
const POLL_TIMEOUT = 60000;

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// Liest die Variablen aus dem Inhalt einer .env-Datei
function parseEnv(text) {
    const config = {};
    for (const line of text.split(/\r?\n/)) {
        const match = line.match(/^\s*([A-Z_]+)=(.*)$/);
        if (match) config[match[1]] = match[2].trim().replace(/^(["'])(.*)\1$/, "$2");
    }
    return config;
}

// Liefert die Werte für das Formular, ohne .env die Beispielwerte aus .env.example
function readEnvForm() {
    const exists = fs.existsSync(ENV_FILE);
    const defaults = parseEnv(fs.readFileSync(ENV_TEMPLATE, "utf8"));
    const current = exists ? parseEnv(fs.readFileSync(ENV_FILE, "utf8")) : {};
    const complete = ENV_KEYS.every((key) => current[key]);
    return { exists, complete, values: ENV_KEYS.map((key) => [key, current[key] || defaults[key] || ""]) };
}

// Prüft die Werte und schreibt sie in die .env, Kommentare und weitere Variablen bleiben erhalten
function saveEnvForm(input) {
    const values = {};
    for (const key of ENV_KEYS) {
        const value = String(input?.[key] ?? "").trim();
        if (!value) throw new Error(`${key} darf nicht leer sein`);
        // Die Scripts laden die .env als Bash-Code, deshalb sind nur unkritische Zeichen erlaubt
        if (!/^[A-Za-z0-9._/-]+$/.test(value)) {
            throw new Error(`${key}: nur Buchstaben, Zahlen, Punkt, Schrägstrich, Binde- und Unterstrich sind erlaubt`);
        }
        if (key.endsWith("_BUCKET") && !/^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$/.test(value)) {
            throw new Error(`${key}: 3 bis 63 Zeichen, nur Kleinbuchstaben, Zahlen und Bindestriche`);
        }
        values[key] = value;
    }
    // Mit demselben Bucket würde jedes Ergebnis die Lambda-Funktion erneut auslösen
    if (values.INPUT_BUCKET === values.OUTPUT_BUCKET) {
        throw new Error("Input- und Output-Bucket müssen verschieden sein");
    }

    const source = fs.existsSync(ENV_FILE) ? ENV_FILE : ENV_TEMPLATE;
    const open = new Set(ENV_KEYS);
    const lines = fs.readFileSync(source, "utf8").trimEnd().split(/\r?\n/).map((line) => {
        const key = line.match(/^\s*([A-Z_]+)=/)?.[1];
        if (!(key in values)) return line;
        open.delete(key);
        return `${key}=${values[key]}`;
    });
    for (const key of open) lines.push(`${key}=${values[key]}`);
    fs.writeFileSync(ENV_FILE, `${lines.join("\n")}\n`);
}

// Liest die .env bei jedem Aufruf neu, damit Änderungen ohne Neustart gelten
function loadConfig() {
    if (!fs.existsSync(ENV_FILE)) {
        throw new Error(".env fehlt. Bitte zuerst die Konfiguration ausfüllen und speichern.");
    }
    const config = parseEnv(fs.readFileSync(ENV_FILE, "utf8"));
    const missing = REQUIRED.filter((name) => !config[name]);
    if (missing.length) throw new Error(`In der .env fehlen Werte: ${missing.join(", ")}`);
    return config;
}

// Führt einen AWS-CLI-Befehl ohne Shell aus, damit Dateinamen keine Befehle auslösen können
function aws(config, args) {
    return new Promise((resolve, reject) => {
        const options = {
            env: { ...process.env, AWS_PAGER: "" },
            maxBuffer: 20 * 1024 * 1024,
            timeout: 60000
        };
        execFile("aws", [...args, "--region", config.REGION], options, (error, stdout, stderr) => {
            if (!error) return resolve(stdout);
            if (error.code === "ENOENT") return reject(new Error("AWS CLI nicht gefunden. Ist sie installiert?"));
            reject(new Error(stderr.trim() || error.message));
        });
    });
}

async function awsJson(config, args) {
    const output = await aws(config, [...args, "--output", "json"]);
    return output.trim() ? JSON.parse(output) : {};
}

// Prüft Zugangsdaten, Buckets, Lambda und Trigger einzeln
async function checkService() {
    const config = loadConfig();
    const check = async (name, run) => {
        try {
            return { name, ok: true, detail: await run() };
        } catch (error) {
            return { name, ok: false, detail: error.message };
        }
    };

    const credentials = await check("AWS-Zugangsdaten", async () => {
        const identity = await awsJson(config, ["sts", "get-caller-identity"]);
        return `Account ${identity.Account}`;
    });
    // Ohne Anmeldung würden alle weiteren Prüfungen mit demselben Fehler enden
    if (!credentials.ok) return [credentials];

    const bucket = (name) => async () => {
        await aws(config, ["s3api", "head-bucket", "--bucket", name]);
        return name;
    };
    const rest = await Promise.all([
        check("Input-Bucket", bucket(config.INPUT_BUCKET)),
        check("Output-Bucket", bucket(config.OUTPUT_BUCKET)),
        check("Lambda-Funktion", async () => {
            const lambda = await awsJson(config, [
                "lambda", "get-function-configuration", "--function-name", config.FUNCTION_NAME
            ]);
            return `${lambda.FunctionName}, ${lambda.Runtime}, ${lambda.Timeout} s, ${lambda.MemorySize} MB`;
        }),
        check("S3-Trigger", async () => {
            const notification = await awsJson(config, [
                "s3api", "get-bucket-notification-configuration", "--bucket", config.INPUT_BUCKET
            ]);
            const trigger = (notification.LambdaFunctionConfigurations || []).find((entry) =>
                entry.LambdaFunctionArn.split(":")[6] === config.FUNCTION_NAME
            );
            if (!trigger) throw new Error("Kein Trigger vom Input-Bucket auf die Lambda-Funktion");
            return trigger.Events.join(", ");
        })
    ]);
    return [credentials, ...rest];
}

// Führt einen Test durch und meldet jeden Schritt über send() an den Browser
async function runTest(fileName, content, send) {
    const config = loadConfig();
    const resultKey = `${fileName}.json`;
    const tempDir = fs.mkdtempSync(path.join(os.tmpdir(), "m346-gui-"));

    try {
        const uploadFile = path.join(tempDir, "upload");
        const resultFile = path.join(tempDir, "result.json");
        fs.writeFileSync(uploadFile, content);

        send({ step: "cleanup" });
        await aws(config, ["s3api", "delete-object", "--bucket", config.OUTPUT_BUCKET, "--key", resultKey]);

        send({ step: "upload" });
        await aws(config, [
            "s3api", "put-object", "--bucket", config.INPUT_BUCKET, "--key", fileName, "--body", uploadFile
        ]);

        send({ step: "wait" });
        const start = Date.now();
        while (true) {
            try {
                await aws(config, ["s3api", "head-object", "--bucket", config.OUTPUT_BUCKET, "--key", resultKey]);
                break;
            } catch (error) {
                // Nur "noch nicht vorhanden" bedeutet weiter warten, andere Fehler abbrechen
                if (!/404|Not Found/i.test(error.message)) throw error;
            }
            if (Date.now() - start > POLL_TIMEOUT) {
                send({ step: "timeout" });
                return;
            }
            await sleep(POLL_INTERVAL);
        }
        const seconds = (Date.now() - start) / 1000;

        send({ step: "download" });
        await aws(config, [
            "s3api", "get-object", "--bucket", config.OUTPUT_BUCKET, "--key", resultKey, resultFile
        ]);
        send({ step: "done", seconds, resultKey, result: JSON.parse(fs.readFileSync(resultFile, "utf8")) });
    } finally {
        fs.rmSync(tempDir, { recursive: true, force: true });
    }
}

// Holt die CloudWatch-Logs der Lambda-Funktion ab einem Zeitpunkt (Millisekunden)
async function loadLogs(since) {
    const config = loadConfig();
    const logs = await awsJson(config, [
        "logs", "filter-log-events",
        "--log-group-name", `/aws/lambda/${config.FUNCTION_NAME}`,
        "--start-time", String(since)
    ]);
    return (logs.events || []).map((event) => event.message.trimEnd());
}

function readBody(request) {
    return new Promise((resolve, reject) => {
        const chunks = [];
        let size = 0;
        request.on("data", (chunk) => {
            size += chunk.length;
            if (size <= MAX_UPLOAD) chunks.push(chunk);
        });
        request.on("end", () => size > MAX_UPLOAD
            ? reject(new Error("Die Datei ist grösser als 20 MB"))
            : resolve(Buffer.concat(chunks)));
        request.on("error", reject);
    });
}

function sendJson(response, status, data) {
    response.writeHead(status, { "Content-Type": "application/json; charset=utf-8" });
    response.end(JSON.stringify(data));
}

const server = http.createServer(async (request, response) => {
    // Nur Anfragen der eigenen Oberfläche zulassen, damit keine fremde Webseite Tests auslöst
    const hosts = [`localhost:${PORT}`, `127.0.0.1:${PORT}`];
    const origin = request.headers.origin;
    if (!hosts.includes(request.headers.host) || (origin && !hosts.includes(origin.replace("http://", "")))) {
        return sendJson(response, 403, { error: "Zugriff verweigert" });
    }

    const url = new URL(request.url, `http://localhost:${PORT}`);
    const route = `${request.method} ${url.pathname}`;

    try {
        if (route === "GET /") {
            response.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
            response.end(fs.readFileSync(path.join(__dirname, "index.html")));
        } else if (route === "GET /api/config") {
            sendJson(response, 200, readEnvForm());
        } else if (route === "POST /api/config") {
            saveEnvForm(JSON.parse((await readBody(request)).toString("utf8")));
            sendJson(response, 200, readEnvForm());
        } else if (route === "GET /api/status") {
            sendJson(response, 200, await checkService());
        } else if (route === "GET /api/logs") {
            sendJson(response, 200, await loadLogs(Number(url.searchParams.get("since")) || Date.now()));
        } else if (route === "POST /api/test") {
            const fileName = path.basename(url.searchParams.get("name") || "");
            const content = await readBody(request);
            if (!fileName || !content.length) throw new Error("Keine Datei erhalten oder Datei ist leer");

            // Jeder Schritt wird als eigene JSON-Zeile gesendet
            response.writeHead(200, { "Content-Type": "application/x-ndjson; charset=utf-8" });
            const send = (message) => response.write(`${JSON.stringify(message)}\n`);
            try {
                await runTest(fileName, content, send);
            } catch (error) {
                send({ step: "error", error: error.message });
            }
            response.end();
        } else {
            sendJson(response, 404, { error: "Nicht gefunden" });
        }
    } catch (error) {
        sendJson(response, 500, { error: error.message });
    }
});

server.on("error", (error) => {
    console.error(error.code === "EADDRINUSE"
        ? `Port ${PORT} ist besetzt. Anderen Port wählen, z. B.: PORT=3461 node gui/server.js`
        : error.message);
    process.exit(1);
});

// Nur auf dem eigenen Rechner erreichbar
server.listen(PORT, "127.0.0.1", () => console.log(`Test-GUI läuft: http://localhost:${PORT}`));
