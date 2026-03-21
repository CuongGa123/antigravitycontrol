// Gemini AI Agent — real AI-powered coding agent with function calling
const { GoogleGenerativeAI, FunctionCallingMode } = require('@google/generative-ai');

const MAX_AGENT_TURNS = 5;

// Tool definitions for Gemini function calling
const TOOL_DECLARATIONS = [
  {
    name: 'read_file',
    description:
      'Read content of a file in the workspace. Use relative paths from workspace root.',
    parameters: {
      type: 'object',
      properties: {
        path: {
          type: 'string',
          description:
            'Relative path to the file (e.g. "lib/main.dart", "server/server.js")',
        },
      },
      required: ['path'],
    },
  },
  {
    name: 'write_file',
    description:
      'Create or overwrite a file in the workspace. Parent directories will be created automatically.',
    parameters: {
      type: 'object',
      properties: {
        path: {
          type: 'string',
          description: 'Relative path for the file to create or overwrite',
        },
        content: {
          type: 'string',
          description: 'Full content to write into the file',
        },
      },
      required: ['path', 'content'],
    },
  },
  {
    name: 'list_files',
    description:
      'List all files and subdirectories inside a directory in the workspace.',
    parameters: {
      type: 'object',
      properties: {
        path: {
          type: 'string',
          description:
            'Relative directory path (e.g. "lib", "lib/models"). Use "." for workspace root.',
        },
      },
      required: ['path'],
    },
  },
  {
    name: 'search_files',
    description:
      'Search for files whose name contains the query string inside the workspace.',
    parameters: {
      type: 'object',
      properties: {
        query: {
          type: 'string',
          description: 'Search term to match against file and directory names',
        },
      },
      required: ['query'],
    },
  },
  {
    name: 'run_terminal',
    description:
      'Execute a shell command in the workspace root directory. Use for build, test, git, etc.',
    parameters: {
      type: 'object',
      properties: {
        command: {
          type: 'string',
          description:
            'The shell command to execute (e.g. "flutter analyze", "ls -la")',
        },
      },
      required: ['command'],
    },
  },
];

const SYSTEM_PROMPT = `Bạn là **AG-AI**, trợ lý lập trình AI trong CuongVH Agent AI Controller.

## Quy tắc QUAN TRỌNG
- **Luôn hành động ngay** — khi user yêu cầu tạo file, sửa file, hoặc thao tác gì → gọi tool ngay lập tức, KHÔNG hỏi lại.
- Khi cần biết cấu trúc project → gọi list_files và read_file để tự tìm hiểu.
- Khi tạo file → gọi write_file với nội dung đầy đủ, chất lượng cao.
- Trả lời bằng tiếng Việt, trừ khi user dùng tiếng Anh.
- Dùng Markdown cho phần text, code blocks với ngôn ngữ phù hợp.
- Giữ câu trả lời ngắn gọn, tập trung vào kết quả.
- Nếu tạo hoặc sửa file, luôn nói rõ đường dẫn file.

## Workspace
- Root: {workspaceRoot}
- Project type: {projectType}
- Dùng đường dẫn tương đối từ workspace root.
`;

class GeminiAgent {
  /**
   * @param {object} opts
   * @param {string} opts.apiKey
   * @param {import('./file_service')} opts.fileService
   * @param {import('./terminal_service')} opts.terminalService
   * @param {string} opts.workspaceRoot
   * @param {string} opts.projectType
   * @param {string} [opts.model]
   */
  constructor(opts) {
    this.fileService = opts.fileService;
    this.terminalService = opts.terminalService;
    this.workspaceRoot = opts.workspaceRoot;
    this.projectType = opts.projectType;

    const genAI = new GoogleGenerativeAI(opts.apiKey);
    const modelName = opts.model || 'gemini-2.0-flash';

    this.model = genAI.getGenerativeModel({
      model: modelName,
      systemInstruction: SYSTEM_PROMPT
        .replace('{workspaceRoot}', opts.workspaceRoot)
        .replace('{projectType}', opts.projectType),
      tools: [{ functionDeclarations: TOOL_DECLARATIONS }],
    });

    this.modelLabel = modelName;

    // Conversation history (per-session, resets on server restart)
    this._history = [];
  }

  /**
   * Run the agent loop for a user instruction.
   * @param {string} instruction
   * @param {object} [options]
   * @param {(p: object) => void} [options.onProgress]
   * @returns {Promise<object>}
   */
  async run(instruction, options = {}) {
    const onProgress = options.onProgress || (() => {});

    onProgress({ status: '🧠 Đang suy nghĩ...' });

    try {
      // Start or continue a chat
      const chat = this.model.startChat({ history: this._history });

      let response = await this._sendWithRetry(chat, instruction, onProgress);
      let turn = 0;
      let lastWrittenFile = null;

      while (turn < MAX_AGENT_TURNS) {
        turn++;
        const candidate = response.response.candidates?.[0];
        if (!candidate) break;

        const parts = candidate.content?.parts || [];

        // Check for function calls
        const functionCalls = parts.filter((p) => p.functionCall);
        if (functionCalls.length === 0) break; // Final text response

        // Execute all function calls
        const toolResults = [];
        for (const part of functionCalls) {
          const { name, args } = part.functionCall;
          console.log(`  🔧 [Turn ${turn}] Tool: ${name}(${JSON.stringify(args).slice(0, 100)})`);
          onProgress({
            status: this._toolProgressLabel(name, args),
          });

          const result = await this._executeTool(name, args);
          console.log(`  ✅ [Turn ${turn}] ${name} → ${result.success ? 'OK' : 'FAIL'}`);
          if (name === 'write_file' && args.path) {
            lastWrittenFile = args.path;
          }

          toolResults.push({
            functionResponse: {
              name,
              response: result,
            },
          });
        }

        // Send tool results back to Gemini
        onProgress({ status: '🧠 Đang phân tích kết quả...' });
        response = await this._sendWithRetry(chat, toolResults, onProgress);
      }

      // Extract final text
      const finalParts = response.response.candidates?.[0]?.content?.parts || [];
      const message = finalParts
        .filter((p) => p.text)
        .map((p) => p.text)
        .join('\n');

      // Persist history for multi-turn
      this._history = await chat.getHistory();

      // Build response
      const result = {
        success: true,
        message: message || '✅ Hoàn thành.',
        type: lastWrittenFile ? 'code_generated' : 'assistant_response',
      };

      if (lastWrittenFile) {
        result.filePath = lastWrittenFile;
        result.action = 'created';
        try {
          const file = this.fileService.readFile(lastWrittenFile);
          result.code = file.content;
          result.language = file.language;
        } catch (_) {
          // file may have been deleted or moved
        }
      }

      return result;
    } catch (error) {
      const errMsg = error.message || String(error);
      // Surface quota / auth errors clearly
      if (errMsg.includes('API_KEY') || errMsg.includes('PERMISSION')) {
        return {
          success: false,
          message:
            '❌ **Lỗi API Key**\n\nGemini API key không hợp lệ hoặc hết quota.\n' +
            'Kiểm tra biến môi trường `GEMINI_API_KEY`.',
          type: 'error',
        };
      }
      return {
        success: false,
        message: `❌ Lỗi AI Agent: ${errMsg}`,
        type: 'error',
      };
    }
  }

  /** Reset conversation history */
  resetHistory() {
    this._history = [];
  }

  // ── Retry helper for rate limits ───────────────────────────

  async _sendWithRetry(chat, message, onProgress, maxRetries = 2) {
    for (let attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await chat.sendMessage(message);
      } catch (error) {
        const is429 = error.message && (error.message.includes('429') || error.message.includes('quota'));
        if (is429 && attempt < maxRetries) {
          const waitSec = (attempt + 1) * 5;
          console.log(`  ⏳ Rate limited, retrying in ${waitSec}s (attempt ${attempt + 1}/${maxRetries})`);
          onProgress?.({ status: `⏳ Đang chờ API (${waitSec}s)...` });
          await new Promise(r => setTimeout(r, waitSec * 1000));
        } else {
          throw error;
        }
      }
    }
  }

  // ── Tool execution ──────────────────────────────────────────

  async _executeTool(name, args) {
    try {
      switch (name) {
        case 'read_file': {
          const file = this.fileService.readFile(args.path);
          return {
            success: true,
            path: file.path,
            language: file.language,
            lineCount: file.lineCount,
            content: file.content,
          };
        }

        case 'write_file': {
          const result = this.fileService.writeFile(args.path, args.content);
          return {
            success: true,
            path: result.path,
            action: result.action,
            lineCount: result.lineCount,
          };
        }

        case 'list_files': {
          const result = this.fileService.listDirectory(args.path || '.');
          const items = result.items.map((item) => ({
            name: item.name,
            isDirectory: item.isDirectory,
            language: item.language,
          }));
          return { success: true, path: result.path, items };
        }

        case 'search_files': {
          const result = this.fileService.searchFiles(args.query);
          return {
            success: true,
            query: args.query,
            results: result.results.map((r) => ({
              name: r.name,
              path: r.path,
              isDirectory: r.isDirectory,
            })),
          };
        }

        case 'run_terminal': {
          const result = await this.terminalService.execute(
            args.command,
            this.workspaceRoot,
          );
          // Truncate very long output to stay within token budget
          let output = result.output || '';
          if (output.length > 4000) {
            output =
              output.slice(0, 2000) +
              '\n... (truncated) ...\n' +
              output.slice(-1500);
          }
          return {
            success: result.exitCode === 0,
            exitCode: result.exitCode,
            output,
          };
        }

        default:
          return { success: false, error: `Unknown tool: ${name}` };
      }
    } catch (error) {
      return { success: false, error: error.message };
    }
  }

  _toolProgressLabel(name, args) {
    switch (name) {
      case 'read_file':
        return `📖 Đang đọc file ${args.path}...`;
      case 'write_file':
        return `✍️ Đang ghi file ${args.path}...`;
      case 'list_files':
        return `📂 Đang xem thư mục ${args.path || '.'}...`;
      case 'search_files':
        return `🔍 Đang tìm kiếm "${args.query}"...`;
      case 'run_terminal':
        return `💻 Đang chạy: ${args.command}`;
      default:
        return `⚙️ Đang thực thi ${name}...`;
    }
  }
}

module.exports = GeminiAgent;
