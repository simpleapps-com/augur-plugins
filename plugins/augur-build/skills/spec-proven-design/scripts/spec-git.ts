// Asks git about the repo a folder is in: its files, and their texts at a revision.
import { execFileSync } from "node:child_process";
import { existsSync } from "node:fs";
import { basename, join } from "node:path";

const LIMIT_MS = 30_000;
const MOST_BYTES = 64 * 1024 * 1024;

/** What a git command prints; undefined when it fails, as it does outside a repo. */
export function git(folder: string, args: string[]): string | undefined {
  try {
    return execFileSync("git", ["-C", folder, ...args], {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "ignore"],
      timeout: LIMIT_MS,
      maxBuffer: MOST_BYTES,
    });
  } catch {
    return undefined;
  }
}

/**
 * The repo's files whose names end so, committed or not, as paths from the folder. A file that git
 * ignores is left out, and one that is deleted. Undefined outside a git repo.
 */
export function repoFiles(folder: string, ending: string): string[] | undefined {
  const every = ["ls-files", "-z", "--cached", "--others", "--exclude-standard"];
  const listed = git(folder, [...every, "--", `:/*${ending}`]);
  return listed?.split("\0").filter((file) => file !== "" && existsSync(join(folder, file)));
}

/** Those with exactly this name. */
export const repoFilesNamed = (folder: string, name: string): string[] =>
  (repoFiles(folder, name) ?? []).filter((file) => basename(file) === name);
