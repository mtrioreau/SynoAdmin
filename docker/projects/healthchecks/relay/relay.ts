// Run with Node 22+: node --experimental-strip-types relay.ts [config.json]
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";

type Rule = {
  readonly name: string;
  readonly all: readonly string[];
  readonly none?: readonly string[];
  readonly pingUrl: string;
};

type Config = {
  readonly port: number;
  readonly rules: readonly Rule[];
};

const CONFIG_PATH = process.argv[2] ?? "config.json";

const isStringArray = (value: unknown): value is string[] =>
  Array.isArray(value) && value.every((item) => typeof item === "string");

const parseConfig = (data: unknown): Config => {
  if (typeof data !== "object" || data === null) throw new Error("Invalid config");
  const { port, rules } = data as Record<string, unknown>;
  if (typeof port !== "number") throw new Error("Config: 'port' must be a number");
  if (!Array.isArray(rules)) throw new Error("Config: 'rules' must be an array");

  const parsedRules = rules.map((rule: Record<string, unknown>, index): Rule => {
    const { name, all, none, pingUrl } = rule;
    if (typeof name !== "string") throw new Error(`Rule #${index}: missing 'name'`);
    if (!isStringArray(all) || all.length === 0) throw new Error(`Rule '${name}': 'all' must be a non-empty string array`);
    if (none !== undefined && !isStringArray(none)) throw new Error(`Rule '${name}': 'none' must be a string array`);
    if (typeof pingUrl !== "string") throw new Error(`Rule '${name}': missing 'pingUrl'`);
    return { name, all, none, pingUrl };
  });

  return { port, rules: parsedRules };
};

// Config is re-read on each request, so edits apply without restarting
const loadConfig = async (): Promise<Config> =>
  parseConfig(JSON.parse(await readFile(CONFIG_PATH, "utf8")));

const readBody = async (req: AsyncIterable<Buffer>): Promise<string> => {
  const chunks: Buffer[] = [];
  for await (const chunk of req) chunks.push(chunk);
  return Buffer.concat(chunks).toString("utf8");
};

const tryParseText = (json: string): string | undefined => {
  try {
    const parsed: unknown = JSON.parse(json);
    if (typeof parsed === "object" && parsed !== null) {
      const { text } = parsed as Record<string, unknown>;
      if (typeof text === "string") return text;
    }
  } catch {
    // Not valid JSON
  }
  return undefined;
};

// The DSM webhook sends a JSON body: { "text": "..." }
// DSM may put literal line breaks inside the string (invalid JSON), so retry with escaped ones.
// Falls back to the raw body if nothing works.
const extractText = (rawBody: string): string =>
  tryParseText(rawBody) ?? tryParseText(rawBody.replace(/\r?\n/g, "\\n")) ?? rawBody;

// Make comparisons robust against accents (composed/decomposed), special spaces
// (non-breaking, narrow no-break) and case: "Tâche" matches "tache", "terminée" matches "terminee"
const normalize = (value: string): string =>
  value
    .normalize("NFD")
    .replace(/\p{M}/gu, "")
    .replace(/\s+/g, " ")
    .toLowerCase();

const matches = (rule: Rule, haystack: string): boolean =>
  rule.all.filter((needle) => !haystack.includes(normalize(needle))).length === 0 &&
  !(rule.none ?? []).some((needle) => haystack.includes(normalize(needle)));

const initialConfig = await loadConfig();

createServer(async (req, res) => {
  try {
    const config = await loadConfig();
    const rawBody = await readBody(req);
    const text = extractText(rawBody).trim();
    const haystack = normalize(text);

    const rule = config.rules.find((r) => matches(r, haystack));
    if (rule) {
      console.log(`[match] ${rule.name}`);
      // Forward the original notification text so it appears in the Healthchecks log
      const response = await fetch(rule.pingUrl, { method: "POST", body: text });
      if (!response.ok) console.error(`[ping failed] ${rule.name}: HTTP ${response.status}`);
    } else {
      console.log(`[ignored] ${text}`);
    }
    res.writeHead(200).end("ok");
  } catch (error) {
    console.error(error);
    res.writeHead(500).end("error");
  }
}).listen(initialConfig.port, () => {
  console.log(`Relay listening on :${initialConfig.port}`);
});