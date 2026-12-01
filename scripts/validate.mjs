import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

const pluginRoot = path.resolve(process.argv[2] || "plugins/nebu-cli");
const fail = (message) => {
  process.stderr.write(`error: ${message}\n`);
  process.exit(1);
};
const readJson = (relative) => {
  const filename = path.join(pluginRoot, relative);
  if (!fs.existsSync(filename)) fail(`missing ${relative}`);
  try {
    return JSON.parse(fs.readFileSync(filename, "utf8"));
  } catch (error) {
    fail(`invalid JSON in ${relative}: ${error.message}`);
  }
};
const requireFile = (relative) => {
  const filename = path.join(pluginRoot, relative);
  if (!fs.statSync(filename, { throwIfNoEntry: false })?.isFile()) {
    fail(`missing file ${relative}`);
  }
  return filename;
};

const portable = readJson("plugin.json");
const codex = readJson(".codex-plugin/plugin.json");
const claude = readJson(".claude-plugin/plugin.json");
const npmPackage = readJson("package.json");
const manifests = [portable, codex, claude, npmPackage];
const versionPattern = /^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/;

for (const manifest of manifests) {
  if (manifest.name && manifest.name !== "nebu-cli" && manifest.name !== "@nebusec/nebu-plugin") {
    fail(`unexpected package or plugin name: ${manifest.name}`);
  }
  if (!versionPattern.test(manifest.version || "")) fail("manifest version is not strict semver");
}
if (new Set(manifests.map((manifest) => manifest.version)).size !== 1) {
  fail("plugin and package versions do not match");
}
if (portable.$schema !== "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json") {
  fail("portable plugin schema is missing or unexpected");
}
if (codex.skills !== "./skills/") fail("Codex manifest must declare ./skills/");
if (JSON.stringify(portable.extensions?.["com.openai"]?.interface) !== JSON.stringify(codex.interface)) {
  fail("OpenAI listing fields differ between the two manifests");
}
if (codex.interface?.shortDescription?.length > 30) fail("Codex subtitle exceeds 30 characters");
if (!codex.author?.name || !codex.interface?.displayName || !codex.interface?.shortDescription || !codex.interface?.longDescription) {
  fail("Codex listing metadata is incomplete");
}
if (!Array.isArray(codex.interface.defaultPrompt) || codex.interface.defaultPrompt.length < 1 || codex.interface.defaultPrompt.length > 3) {
  fail("Codex defaultPrompt must contain one to three prompts");
}
for (const prompt of codex.interface.defaultPrompt) {
  if (typeof prompt !== "string" || prompt.length > 128) fail("Codex starter prompt is invalid or longer than 128 characters");
}
for (const field of ["websiteURL", "supportURL", "privacyPolicyURL", "termsOfServiceURL"]) {
  if (!String(codex.interface[field] || "").startsWith("https://")) fail(`Codex ${field} must be HTTPS`);
}
for (const field of ["composerIcon", "logo"]) {
  requireFile(codex.interface[field].replace(/^\.\//, ""));
}

for (const relative of [
  "README.md",
  "VERSION",
  "bin/nebu",
  "scripts/nebu-launcher.sh",
  "skills/nebu-cli/SKILL.md",
  "skills/nebu-cli/agents/openai.yaml",
  "skills/nebu-cli/scripts/nebu",
]) requireFile(relative);

for (const relative of ["bin/nebu", "scripts/nebu-launcher.sh", "skills/nebu-cli/scripts/nebu"]) {
  if ((fs.statSync(path.join(pluginRoot, relative)).mode & 0o111) === 0) fail(`${relative} is not executable`);
}

const skill = fs.readFileSync(path.join(pluginRoot, "skills/nebu-cli/SKILL.md"), "utf8");
if (!skill.startsWith("---\n") || !skill.includes("\nname: nebu-cli\n") || !skill.includes("\ndescription:")) {
  fail("skill frontmatter is incomplete");
}
// Accept the safety wording in both the bundled skill and the CLI-owned skill.
// The latter is copied into this package on every CLI release.
for (const [rule, alternatives] of Object.entries({
  cost_limit: ["--max-cost"],
  unbounded_consent: ["never use unconditional `--yes`", "not `--yes`"],
  no_agent_chat: ["Never invoke `nebu chat`", "`nebu chat` is a full-screen program for people; never start it"],
  state_change_confirmation: ["obtain confirmation", "a request that names the change is the confirmation"],
})) {
  if (!alternatives.some((text) => skill.includes(text))) fail(`skill safety instruction is missing: ${rule}`);
}
for (const [, relative] of skill.matchAll(/\]\((references\/[^)]+\.md)\)/g)) {
  requireFile(`skills/nebu-cli/${relative}`);
}

const platforms = ["linux-x64", "linux-arm64", "darwin-x64", "darwin-arm64"];
const hasRuntime = platforms.some((key) => fs.existsSync(path.join(pluginRoot, "libexec", key, "nebu")));
if (hasRuntime) {
  const checksumPath = requireFile("SHA256SUMS");
  const checksums = new Map(
    fs.readFileSync(checksumPath, "utf8").trim().split("\n").filter(Boolean).map((line) => {
      const match = line.match(/^([0-9a-f]{64})  (libexec\/(?:linux|darwin)-(?:x64|arm64)\/nebu)$/);
      if (!match) fail(`invalid checksum line: ${line}`);
      return [match[2], match[1]];
    }),
  );
  for (const key of platforms) {
    const relative = `libexec/${key}/nebu`;
    const filename = requireFile(relative);
    if ((fs.statSync(filename).mode & 0o111) === 0) fail(`${relative} is not executable`);
    const actual = crypto.createHash("sha256").update(fs.readFileSync(filename)).digest("hex");
    if (checksums.get(relative) !== actual) fail(`checksum mismatch for ${relative}`);
  }
}

process.stdout.write(`validated ${pluginRoot}\n`);
