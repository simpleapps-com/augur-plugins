#!/usr/bin/env node
// Spec-proven: checks specs, generates their proofs and rules, and checks a system's facts against
// them. `node <skill>/scripts/spec-proven.ts` prints the commands. Node 22.18 or later (type
// stripping); only `generate` needs Dafny. The logic: spec-cli.ts.
import { runSpec } from "./spec-cli.ts";

const result = runSpec(process.argv.slice(2));
process.stdout.write(`${result.output}\n`);
process.exitCode = result.code;
