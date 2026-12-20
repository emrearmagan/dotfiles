/**
 * Atlas Notes Extension
 *
 * Provides tools that let the LLM list, add, update and delete private Atlas
 * review notes through the `atlas-notes` CLI, on a pull request or on a branch before there is one. A note can be an issue, suggestion, note or praise and
 * is shown on its file, or next to its lines, in Atlas.
 *
 * Usage:
 *   Ask the LLM: "review this PR and leave Atlas notes on anything risky"
 *   Ask the LLM: "review my branch and leave Atlas notes before I open the PR"
 *
 * Requires:
 *   atlas-notes on PATH
 */

import { spawn } from "node:child_process";
import { Type } from "@sinclair/typebox";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

type ToolResult = {
  content: Array<{ type: "text"; text: string }>;
  details: Record<string, unknown>;
};

type RunResult = {
  code: number | null;
  stdout: string;
  stderr: string;
};

type Target = { target?: string; branch?: string };

const NOTE_TYPE = Type.Union([
  Type.Literal("issue"),
  Type.Literal("suggestion"),
  Type.Literal("note"),
  Type.Literal("praise"),
]);

const TARGET = Type.Optional(
  Type.String({
    minLength: 1,
    description:
      "Pull request URL or canonical Atlas target. Use this or branch.",
  }),
);

const BRANCH = Type.Optional(
  Type.String({
    minLength: 1,
    description:
      "Branch of the repository pi runs in, for notes before there is a pull request. Use this or target.",
  }),
);

const ID = Type.String({
  minLength: 1,
  description: "Note id from atlas_notes_list.",
});

function runAtlasNotes(
  args: string[],
  signal?: AbortSignal,
): Promise<RunResult> {
  return new Promise((resolve, reject) => {
    const child = spawn("atlas-notes", args, {
      cwd: process.cwd(),
      env: process.env,
      signal,
    });
    let stdout = "";
    let stderr = "";

    child.stdout.setEncoding("utf8");
    child.stderr.setEncoding("utf8");
    child.stdout.on("data", (chunk) => {
      stdout += chunk;
    });
    child.stderr.on("data", (chunk) => {
      stderr += chunk;
    });
    child.on("error", reject);
    child.on("close", (code) => resolve({ code, stdout, stderr }));
  });
}

function output(
  success: boolean,
  text: string,
  details: Record<string, unknown>,
): ToolResult {
  return {
    content: [{ type: "text", text }],
    details: { success, ...details },
  };
}

function targetArgs({ target, branch }: Target): string[] {
  if (branch) return ["--branch", branch];
  return target ? ["--target", target] : [];
}

async function execute(
  args: string[],
  signal?: AbortSignal,
): Promise<ToolResult> {
  try {
    const result = await runAtlasNotes(args, signal);
    if (result.code !== 0) {
      return output(false, result.stderr.trim() || "atlas-notes failed", {
        command: args,
        exitCode: result.code,
      });
    }

    const value = JSON.parse(result.stdout);
    return output(true, JSON.stringify(value, null, 2), {
      command: args,
      result: value,
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    return output(false, message, { command: args, error: message });
  }
}

export default function atlasNotesExtension(pi: ExtensionAPI): void {
  pi.registerTool({
    name: "atlas_notes_list",
    label: "Atlas Notes List",
    description:
      "List local Atlas review notes, optionally limited to one pull request or branch.",
    parameters: Type.Object({ target: TARGET, branch: BRANCH }),
    async execute(_toolCallId, params, signal) {
      return execute(["list", ...targetArgs(params as Target)], signal);
    },
  });

  pi.registerTool({
    name: "atlas_notes_add",
    label: "Atlas Notes Add",
    description:
      "Add a private Atlas note to the diff of a pull request or branch.",
    parameters: Type.Object({
      target: TARGET,
      branch: BRANCH,
      commit: Type.String({
        minLength: 1,
        description:
          "Commit the note's lines refer to: the pull request head, or HEAD for a branch. For lines that are not committed yet, use the output of `git stash create`.",
      }),
      file: Type.String({
        minLength: 1,
        description: "Repository-relative file path.",
      }),
      start_line: Type.Optional(
        Type.Integer({
          minimum: 1,
          description:
            "First line of the note, 1-based, in that commit. Omit for a file note.",
        }),
      ),
      end_line: Type.Optional(
        Type.Integer({
          minimum: 1,
          description:
            "Last line of a multi-line note. Defaults to start_line.",
        }),
      ),
      body: Type.String({
        minLength: 1,
        description: "Review note body.",
      }),
      context: Type.Optional(
        Type.String({
          description:
            "Source lines of the note, separated by newlines. Shown with the note in Atlas. Needs start_line.",
        }),
      ),
      type: Type.Optional(NOTE_TYPE),
    }),
    async execute(_toolCallId, params, signal) {
      const note = params as Target & {
        commit: string;
        file: string;
        start_line?: number;
        end_line?: number;
        body: string;
        context?: string;
        type?: string;
      };
      const args = [
        "add",
        ...targetArgs(note),
        "--commit",
        note.commit,
        "--file",
        note.file,
        "--body",
        note.body,
      ];
      if (note.start_line !== undefined)
        args.push("--start-line", String(note.start_line));
      if (note.end_line !== undefined)
        args.push("--end-line", String(note.end_line));
      if (note.context !== undefined) args.push("--context", note.context);
      if (note.type) args.push("--type", note.type);
      return execute(args, signal);
    },
  });

  pi.registerTool({
    name: "atlas_notes_update",
    label: "Atlas Notes Update",
    description:
      "Change the body, type, or resolved state of an Atlas note. Its file and lines cannot change.",
    parameters: Type.Object({
      target: TARGET,
      branch: BRANCH,
      id: ID,
      body: Type.Optional(
        Type.String({ minLength: 1, description: "New note body." }),
      ),
      type: Type.Optional(NOTE_TYPE),
      resolved: Type.Optional(
        Type.Boolean({ description: "Mark the note resolved or open." }),
      ),
    }),
    async execute(_toolCallId, params, signal) {
      const note = params as Target & {
        id: string;
        body?: string;
        type?: string;
        resolved?: boolean;
      };
      const args = ["update", ...targetArgs(note), "--id", note.id];
      if (note.body !== undefined) args.push("--body", note.body);
      if (note.type) args.push("--type", note.type);
      if (note.resolved !== undefined)
        args.push("--resolved", String(note.resolved));
      return execute(args, signal);
    },
  });

  pi.registerTool({
    name: "atlas_notes_delete",
    label: "Atlas Notes Delete",
    description: "Delete an Atlas note.",
    parameters: Type.Object({ target: TARGET, branch: BRANCH, id: ID }),
    async execute(_toolCallId, params, signal) {
      const note = params as Target & { id: string };
      return execute(["delete", ...targetArgs(note), "--id", note.id], signal);
    },
  });
}
