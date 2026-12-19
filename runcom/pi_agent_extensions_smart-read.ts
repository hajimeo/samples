import { createReadTool, type ExtensionAPI } from "@mariozechner/pi-coding-agent";
import { Type } from "@sinclair/typebox";
import { execFile } from "node:child_process";
import * as fs from "node:fs";
import * as path from "node:path";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);

const OMLX_URL = process.env.AI_API_URL || "http://localhost:8000/v1/chat/completions";
const OMLX_API_KEY = process.env.OMLX_API_KEY || "admin123";
const FALLBACK_VISION_MODEL = process.env.OMLX_VISION_MODEL || "mlx-community/Qwen3.5-9B-MLX-4bit";
const USE_APPLE_FM = process.env.PI_READ_USE_FM !== "0"; // Set PI_READ_USE_FM=0 to skip Apple fm

const IMAGE_EXTS = new Set([".png", ".jpg", ".jpeg", ".webp", ".gif"]);
const EXTRACTION_PROMPT =
  "Extract all visible text, UI elements, layout structure, diagrams, and technical details from this image in clean, structured Markdown.";

async function transcribeWithAppleFm(imagePath: string): Promise<string> {
  const { stdout } = await execFileAsync(
    "fm",
    [
      "respond",
      "--model",
      "system",
      "--no-stream",
      "--greedy",
      "--image",
      imagePath,
      "--text",
      EXTRACTION_PROMPT,
    ],
    { timeout: 30_000, maxBuffer: 1024 * 1024 * 4 }
  );

  const output = stdout.trim();
  if (!output) {
    throw new Error("Apple fm returned empty output");
  }
  return output;
}

async function transcribeWithOmlx(imagePath: string, ext: string): Promise<string> {
  const mimeType = ext === ".jpg" ? "image/jpeg" : `image/${ext.replace(".", "")}`;
  const base64Image = fs.readFileSync(imagePath).toString("base64");

  const response = await fetch(OMLX_URL, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${OMLX_API_KEY}`,
    },
    body: JSON.stringify({
      model: FALLBACK_VISION_MODEL,
      messages: [
        {
          role: "user",
          content: [
            { type: "text", text: EXTRACTION_PROMPT },
            {
              type: "image_url",
              image_url: { url: `data:${mimeType};base64,${base64Image}` },
            },
          ],
        },
      ],
      max_tokens: 2048,
      temperature: 0.1,
    }),
  });

  if (!response.ok) {
    const errText = await response.text();
    throw new Error(`oMLX Vision API error (${response.status}): ${errText}`);
  }

  const data = (await response.json()) as {
    choices?: Array<{ message?: { content?: string } }>;
  };
  return data.choices?.[0]?.message?.content?.trim() || "No description returned.";
}

export default function (pi: ExtensionAPI) {
  pi.registerTool({
    name: "read",
    label: "Read",
    description:
      "Read the contents of a file. Supports text files (with optional offset and limit) as well as images (PNG, JPG, WEBP, GIF).",
    parameters: Type.Object({
      path: Type.String({ description: "Path to the file to read (relative or absolute)" }),
      offset: Type.Optional(
        Type.Number({ description: "Line number to start reading from (1-indexed, text files only)" })
      ),
      limit: Type.Optional(
        Type.Number({ description: "Maximum number of lines to read (text files only)" })
      ),
    }),

    async execute(toolCallId, params, signal, onUpdate, ctx) {
      const resolvedPath = path.resolve(ctx.cwd, params.path);
      const ext = path.extname(resolvedPath).toLowerCase();

      // 1. Standard text/code files -> Pi's built-in read tool
      if (!IMAGE_EXTS.has(ext)) {
        const builtinRead = createReadTool(ctx.cwd);
        return builtinRead.execute(toolCallId, params, signal, onUpdate);
      }

      // 2. Check file existence before attempting image routing
      if (!fs.existsSync(resolvedPath)) {
        return {
          content: [{ type: "text", text: `Error: File not found at ${resolvedPath}` }],
          isError: true,
        };
      }

      // 3. Active model supports native images (e.g., Qwen4, Inkling 2 Mini, Haiku) -> Built-in read
      const supportsNativeVision = ctx.model?.input?.includes("image") ?? false;
      if (supportsNativeVision) {
        const builtinRead = createReadTool(ctx.cwd);
        return builtinRead.execute(toolCallId, params, signal, onUpdate);
      }

      // 4. Active model is text-only (e.g., Mellum 2.1) -> Try Apple fm first, then oMLX VLM
      let fmError: string | undefined;

      if (USE_APPLE_FM) {
        try {
          const description = await transcribeWithAppleFm(resolvedPath);
          return {
            content: [
              {
                type: "text",
                text: `[Image transcribed via Apple fm (on-device) because active model is text-only]\n\n${description}`,
              },
            ],
          };
        } catch (err) {
          fmError = err instanceof Error ? err.message : String(err);
        }
      }

      try {
        const description = await transcribeWithOmlx(resolvedPath, ext);
        const fallbackNote = fmError
          ? ` (Apple fm skipped: ${fmError})`
          : "";
        return {
          content: [
            {
              type: "text",
              text: `[Image transcribed via ${FALLBACK_VISION_MODEL}${fallbackNote}]\n\n${description}`,
            },
          ],
        };
      } catch (err) {
        const omlxError = err instanceof Error ? err.message : String(err);
        const details = fmError
          ? `Apple fm failed (${fmError}); oMLX fallback also failed (${omlxError})`
          : omlxError;
        return {
          content: [{ type: "text", text: `Error reading image: ${details}` }],
          isError: true,
        };
      }
    },
  });
}

