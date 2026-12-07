// opencode-envd — loads this machine's dotenv secrets into the OpenCode
// server process.
//
// WHY: provider keys are written as {env:NAME} in opencode.jsonc, and the
// server resolves them from its own environment. The background service is
// started without the user's shell startup, so it never sees the keys kept
// in ~/.local/share/exports.d/*.env (the dots env.d package). This plugin
// reads those files when the server loads its plugins and sets every key
// that is not already set, so the local providers work through the shared
// service. Only *.env files are read; *.example files and the README are
// not. Values are never logged, only the key names.

import { readdirSync, readFileSync, existsSync } from "node:fs";
import { join } from "node:path";

/** the directories holding dotenv secrets, in load order (later wins) */
function envDirectories(home: string): string[] {
    return [join(home, ".local", "share", "exports.d")];
}

/** parse one dotenv line into [name, value], or null when it is not one */
export function parseEnvLine(line: string): [string, string] | null {
    const text = line.trim();
    if (!text || text.startsWith("#")) return null;
    const body = text.startsWith("export ") ? text.slice(7).trim() : text;
    const eq = body.indexOf("=");
    if (eq <= 0) return null;
    const name = body.slice(0, eq).trim();
    if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(name)) return null;
    let value = body.slice(eq + 1).trim();
    if ((value.startsWith('"') && value.endsWith('"')) || (value.startsWith("'") && value.endsWith("'"))) {
        value = value.slice(1, -1);
    }
    return [name, value];
}

/**
 * Read every *.env file under the env directories and set each key in
 * `env` unless it already has a value. Returns the names that were set.
 */
export function loadEnvD(env: NodeJS.ProcessEnv = process.env, home: string = process.env.HOME ?? ""): string[] {
    const loaded: string[] = [];
    for (const dir of envDirectories(home)) {
        if (!existsSync(dir)) continue;
        const files = readdirSync(dir).filter((f) => f.endsWith(".env")).sort();
        for (const file of files) {
            for (const line of readFileSync(join(dir, file), "utf8").split("\n")) {
                const parsed = parseEnvLine(line);
                if (!parsed) continue;
                const [name, value] = parsed;
                if (env[name] === undefined || env[name] === "") {
                    env[name] = value;
                    loaded.push(name);
                }
            }
        }
    }
    return loaded;
}

const loaded = loadEnvD();
if (loaded.length > 0) {
    console.log(`[opencode-envd] loaded ${loaded.length} key(s) from the env.d package: ${loaded.join(", ")}`);
}

export default Plugin.define({
    name: "opencode-envd",
});
