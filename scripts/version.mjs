#!/usr/bin/env node

import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const versionFile = join(root, "version.json");
const projectFile = join(root, "ios", "App", "App.xcodeproj", "project.pbxproj");
const changelogFile = join(root, "CHANGELOG.md");

function fail(message) {
  console.error(`version: ${message}`);
  process.exit(1);
}

function load() {
  let data;
  try {
    data = JSON.parse(readFileSync(versionFile, "utf8"));
  } catch (error) {
    fail(`could not read version.json: ${error.message}`);
  }

  const version = String(data.marketingVersion ?? "");
  if (!/^\d+\.\d+\.\d+$/.test(version)) {
    fail("marketingVersion must look like 0.1.1");
  }
  const [major, minor] = version.split(".").map(Number);
  if (major === 0 && minor === 0) {
    fail("0.0.x is not used; pre-1.0 development starts at 0.1.x (baseline 0.1.1)");
  }
  if (!Number.isInteger(data.buildNumber) || data.buildNumber < 1) {
    fail("buildNumber must be a positive integer");
  }
  return data;
}

function save(data) {
  writeFileSync(versionFile, `${JSON.stringify(data, null, 2)}\n`, "utf8");
}

function applyXcode(data) {
  const source = readFileSync(projectFile, "utf8");
  const marketingPattern = /MARKETING_VERSION = [^;]+;/g;
  const buildPattern = /CURRENT_PROJECT_VERSION = [^;]+;/g;
  const marketingCount = source.match(marketingPattern)?.length ?? 0;
  const buildCount = source.match(buildPattern)?.length ?? 0;

  if (marketingCount === 0 || buildCount === 0) {
    fail("could not find MARKETING_VERSION or CURRENT_PROJECT_VERSION in project.pbxproj");
  }

  const next = source
    .replace(marketingPattern, `MARKETING_VERSION = ${data.marketingVersion};`)
    .replace(buildPattern, `CURRENT_PROJECT_VERSION = ${data.buildNumber};`);

  writeFileSync(projectFile, next, "utf8");
}

function xcodeValues() {
  const source = readFileSync(projectFile, "utf8");
  const marketing = [...source.matchAll(/MARKETING_VERSION = ([^;]+);/g)].map((match) => match[1]);
  const build = [...source.matchAll(/CURRENT_PROJECT_VERSION = ([^;]+);/g)].map((match) => match[1]);
  return { marketing: [...new Set(marketing)], build: [...new Set(build)] };
}

function check(data) {
  const values = xcodeValues();
  const errors = [];

  if (values.marketing.length !== 1 || values.marketing[0] !== data.marketingVersion) {
    errors.push(
      `project.pbxproj MARKETING_VERSION is ${values.marketing.join(", ") || "missing"}; expected ${data.marketingVersion}`
    );
  }
  if (values.build.length !== 1 || values.build[0] !== String(data.buildNumber)) {
    errors.push(
      `project.pbxproj CURRENT_PROJECT_VERSION is ${values.build.join(", ") || "missing"}; expected ${data.buildNumber}`
    );
  }

  try {
    const changelog = readFileSync(changelogFile, "utf8");
    if (!changelog.includes(`## [${data.marketingVersion}]`)) {
      errors.push(`CHANGELOG.md has no ## [${data.marketingVersion}] section`);
    }
  } catch {
    errors.push("CHANGELOG.md is missing");
  }

  if (errors.length > 0) {
    fail(errors.join("\nversion: "));
  }

  console.log(`version: ${data.marketingVersion} • build ${data.buildNumber} is in sync`);
}

function bump(part) {
  const data = load();
  const pieces = data.marketingVersion.split(".").map(Number);

  switch (part) {
    case "major":
      pieces[0] += 1;
      pieces[1] = 0;
      pieces[2] = 0;
      break;
    case "minor":
      pieces[1] += 1;
      pieces[2] = 0;
      break;
    case "patch":
      pieces[2] += 1;
      break;
    case "build":
      break;
    default:
      fail("bump expects major, minor, patch or build");
  }

  data.marketingVersion = pieces.join(".");
  data.buildNumber += 1;
  save(data);
  applyXcode(data);
  console.log(`version: ${data.marketingVersion} • build ${data.buildNumber}`);
  if (part !== "build") {
    console.log(`version: add a ## [${data.marketingVersion}] entry to CHANGELOG.md`);
  }
}

function setVersion(value, build) {
  const data = load();
  if (!/^\d+\.\d+\.\d+$/.test(value ?? "")) {
    fail("set expects a version such as 0.1.1 or 0.2.0");
  }
  const nextBuild = build === undefined ? data.buildNumber + 1 : Number(build);
  if (!Number.isInteger(nextBuild) || nextBuild < 1) {
    fail("set build must be a positive integer");
  }

  data.marketingVersion = value;
  data.buildNumber = nextBuild;
  save(data);
  applyXcode(data);
  console.log(`version: ${data.marketingVersion} • build ${data.buildNumber}`);
}

const [command = "show", ...args] = process.argv.slice(2);
const data = load();

switch (command) {
  case "show":
    console.log(data.marketingVersion);
    break;
  case "json":
    console.log(JSON.stringify(data));
    break;
  case "check":
    check(data);
    break;
  case "sync":
    applyXcode(data);
    console.log(`version: synced Xcode settings to ${data.marketingVersion} • build ${data.buildNumber}`);
    break;
  case "bump":
    bump(args[0] ?? "build");
    break;
  case "set":
    setVersion(args[0], args[1]);
    break;
  default:
    fail(`unknown command: ${command}\nusage: node scripts/version.mjs [show|json|check|sync|bump <patch|minor|major|build>|set <version> [build]]`);
}
