import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const version = fs.readFileSync(path.join(root, "VERSION"), "utf8").trim();
const cliVersion = fs.readFileSync(path.join(root, "NEBU_CLI_VERSION"), "utf8").trim();
if (!/^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/.test(cliVersion)) {
  throw new Error(`NEBU_CLI_VERSION is not strict semver: ${cliVersion}`);
}
const expectedSource = {
  source: "npm",
  package: "@nebusec/nebu-plugin",
  version,
};
const files = [
  ".agents/plugins/marketplace.json",
  ".claude-plugin/marketplace.json",
];

for (const relative of files) {
  const data = JSON.parse(fs.readFileSync(path.join(root, relative), "utf8"));
  const entry = data.plugins?.find((candidate) => candidate.name === "nebu-cli");
  if (!entry) throw new Error(`${relative} has no nebu-cli entry`);
  for (const [key, value] of Object.entries(expectedSource)) {
    if (entry.source?.[key] !== value) {
      throw new Error(`${relative} source.${key} must be ${value}`);
    }
  }
}

const versions = [
  JSON.parse(fs.readFileSync(path.join(root, "package.json"), "utf8")).version,
  JSON.parse(fs.readFileSync(path.join(root, "plugins/nebu-cli/package.json"), "utf8")).version,
  JSON.parse(fs.readFileSync(path.join(root, "plugins/nebu-cli/plugin.json"), "utf8")).version,
  JSON.parse(fs.readFileSync(path.join(root, "plugins/nebu-cli/.codex-plugin/plugin.json"), "utf8")).version,
  JSON.parse(fs.readFileSync(path.join(root, "plugins/nebu-cli/.claude-plugin/plugin.json"), "utf8")).version,
  fs.readFileSync(path.join(root, "plugins/nebu-cli/VERSION"), "utf8").trim(),
];
if (versions.some((candidate) => candidate !== version)) {
  throw new Error(`repository versions are not all ${version}: ${versions.join(", ")}`);
}

process.stdout.write(`validated plugin ${version} with nebu CLI ${cliVersion}\n`);
