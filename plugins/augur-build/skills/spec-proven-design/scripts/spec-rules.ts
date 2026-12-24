// Calls a spec's generated rules (`spec-proven.ts generate` writes them as a `.cjs`): JSON values in, true
// or false out. It decides nothing.
import { createRequire } from "node:module";
import { resolve } from "node:path";

/** Something the person running a command has to fix: printed as it is, exit code 2. */
export class UserError extends Error {}

/** One rule's parameters, in order: name and Dafny type. */
export type Params = [name: string, type: string][];
export type Facts = Record<string, unknown>;

/** What a generated `.cjs` exports. */
interface Generated {
  BigNumber: new (n: number) => unknown;
  dafny: { Seq: { of: (...items: unknown[]) => unknown } };
  model: Record<string, (...args: unknown[]) => unknown>;
  rules: Record<string, Params>;
}

export function isRecord(v: unknown): v is Record<string, unknown> {
  return typeof v === "object" && v !== null && !Array.isArray(v);
}

const ITEM = /^seq<(.+)>$/;

/** The types a JSON value can hold, besides a list, and which values each takes. */
const FITS: Record<string, (value: unknown) => boolean> = {
  string: (value) => typeof value === "string",
  bool: (value) => typeof value === "boolean",
  int: (value) => Number.isSafeInteger(value),
  nat: (value) => Number.isSafeInteger(value) && Number(value) >= 0,
};

/** True for a type a JSON example can hold. */
export function isJsonType(type: string): boolean {
  const item = ITEM.exec(type);
  return item ? isJsonType(String(item[1])) : Object.hasOwn(FITS, type);
}

export class Rules {
  readonly #file: Generated;

  constructor(path: string) {
    this.#file = createRequire(import.meta.url)(resolve(path)) as Generated;
  }

  /** The rule numbers it holds. */
  numbers(): string[] {
    return Object.keys(this.#file.rules);
  }

  /** The model's own function, for values already in its form. */
  call(name: string, ...args: unknown[]): unknown {
    return this.#file.model[name]!(...args);
  }

  texts(items: string[]): unknown {
    return this.#file.dafny.Seq.of(...items);
  }

  /** Whether the facts meet rule `number`; `where` names them in an error. */
  holds(number: string, facts: unknown, where: string): boolean {
    const params = this.#file.rules[number];
    if (!params) throw new UserError(`${where}: the generated rules have no rule ${number}`);
    if (!isRecord(facts)) throw new UserError(`${where}: expected an object`);
    const names = params.map(([name]) => name);
    const extra = Object.keys(facts).filter((key) => !names.includes(key));
    if (extra.length > 0)
      throw new UserError(
        `${where}: the rule has no ${extra.join(", ")}, only ${names.join(", ")}`,
      );
    const args = params.map(([name, type]) => this.#value(type, facts[name], `${where}: ${name}`));
    return this.call(`R${number}`, ...args) as boolean;
  }

  #value(type: string, value: unknown, where: string): unknown {
    const item = ITEM.exec(type);
    if (item) {
      if (!Array.isArray(value)) throw new UserError(`${where} must be a list`);
      const items = value.map((v) => this.#value(String(item[1]), v, where));
      return this.#file.dafny.Seq.of(...items);
    }
    if (!FITS[type]!(value)) throw new UserError(`${where} must be a ${type}`);
    return typeof value === "number" ? new this.#file.BigNumber(value) : value;
  }
}
