// OpenAI-compatible AI Agent — works with Qwen, OpenAI, DeepSeek, etc.
const OpenAI = require('openai');

const MAX_AGENT_TURNS = 8;

// Tool definitions (OpenAI function calling format)
const TOOLS = [
  {
    type: 'function',
    function: {
      name: 'read_file',
      description: 'Read content of a file in the workspace. Use relative paths.',
      parameters: {
        type: 'object',
        properties: {
          path: { type: 'string', description: 'Relative path (e.g. "lib/main.dart")' },
        },
        required: ['path'],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'write_file',
      description: 'Create or overwrite a file. Parent dirs auto-created.',
      parameters: {
        type: 'object',
        properties: {
          path: { type: 'string', description: 'Relative path for the file' },
          content: { type: 'string', description: 'Full content to write' },
        },
        required: ['path', 'content'],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'list_files',
      description: 'List files and subdirectories in a directory.',
      parameters: {
        type: 'object',
        properties: {
          path: { type: 'string', description: 'Relative dir path. Use "." for root.' },
        },
        required: ['path'],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'search_files',
      description: 'Search for files by name in the workspace.',
      parameters: {
        type: 'object',
        properties: {
          query: { type: 'string', description: 'Search term for file names' },
        },
        required: ['query'],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'run_terminal',
      description: 'Execute a shell command in the workspace root.',
      parameters: {
        type: 'object',
        properties: {
          command: { type: 'string', description: 'Shell command to run' },
        },
        required: ['command'],
      },
    },
  },
];

const SYSTEM_PROMPT = `Bạn là **AG-AI**, trợ lý lập trình AI trong CuongVH Agent AI Controller.

## Quy tắc QUAN TRỌNG
- **Luôn hành động ngay** — khi user yêu cầu tạo file, sửa file → gọi tool ngay, KHÔNG hỏi lại.
- Khi cần biết cấu trúc project → gọi list_files và read_file để tự tìm hiểu.
- Khi tạo file → gọi write_file với nội dung đầy đủ, chất lượng cao.
- Trả lời bằng tiếng Việt, trừ khi user dùng tiếng Anh.
- Dùng Markdown cho text, code blocks với ngôn ngữ phù hợp.
- Giữ câu trả lời ngắn gọn, tập trung vào kết quả.

## Workspace
- Root: {workspaceRoot}
- Project type: {projectType}
- Dùng đường dẫn tương đối từ workspace root.`;

class OpenAIAgent {
  /**
   * @param {object} opts
   * @param {string} opts.apiKey
   * @param {string} opts.baseURL
   * @param {string} opts.model
   * @param {import('./file_service')} opts.fileService
   * @param {import('./terminal_service')} opts.terminalService
   * @param {string} opts.workspaceRoot
   * @param {string} opts.projectType
   */
  constructor(opts) {
    this.fileService = opts.fileService;
    this.terminalService = opts.terminalService;
    this.workspaceRoot = opts.workspaceRoot;
    this.projectType = opts.projectType;
    this.modelName = opts.model || 'qwen3.5-plus';

    this.client = new OpenAI({
      apiKey: opts.apiKey,
      baseURL: opts.baseURL || 'https://dashscope-intl.aliyuncs.com/compatible-mode/v1',
    });

    this.modelLabel = this.modelName;
    this._history = [];
  }

  async run(instruction, options = {}) {
    const onProgress = options.onProgress || (() => {});
    onProgress({ status: '🧠 Đang suy nghĩ...' });

    try {
      // Add user message to history
      this._history.push({ role: 'user', content: instruction });

      let messages = [
        {
          role: 'system',
          content: SYSTEM_PROMPT
            .replace('{workspaceRoot}', this.workspaceRoot)
            .replace('{projectType}', this.projectType),
        },
        ...this._history,
      ];

      let turn = 0;
      let lastWrittenFile = null;

      while (turn < MAX_AGENT_TURNS) {
        turn++;

        const response = await this.client.chat.completions.create({
          model: this.modelName,
          messages,
          tools: TOOLS,
          tool_choice: 'auto',
        });

        const choice = response.choices[0];
        const assistantMsg = choice.message;

        // Add assistant message to conversation
        messages.push(assistantMsg);

        // No tool calls → final response
        if (!assistantMsg.tool_calls || assistantMsg.tool_calls.length === 0) {
          // Save to history
          this._history.push({ role: 'assistant', content: assistantMsg.content });

          const result = {
            success: true,
            message: assistantMsg.content || '✅ Hoàn thành.',
            type: lastWrittenFile ? 'code_generated' : 'assistant_response',
          };

          if (lastWrittenFile) {
            result.filePath = lastWrittenFile;
            result.action = 'created';
            try {
              const file = this.fileService.readFile(lastWrittenFile);
              result.code = file.content;
              result.language = file.language;
            } catch (_) {}
          }

          return result;
        }

        // Execute tool calls
        for (const toolCall of assistantMsg.tool_calls) {
          const fnName = toolCall.function.name;
          let args;
          try {
            args = JSON.parse(toolCall.function.arguments);
          } catch {
            args = {};
          }

          console.log(`  🔧 [Turn ${turn}] Tool: ${fnName}(${JSON.stringify(args).slice(0, 100)})`);
          onProgress({ status: this._toolProgressLabel(fnName, args) });

          const result = await this._executeTool(fnName, args);
          console.log(`  ✅ [Turn ${turn}] ${fnName} → ${result.success ? 'OK' : 'FAIL'}`);

          if (fnName === 'write_file' && args.path) {
            lastWrittenFile = args.path;
          }

          // Add tool result to messages
          messages.push({
            role: 'tool',
            tool_call_id: toolCall.id,
            content: JSON.stringify(result),
          });
        }

        onProgress({ status: '🧠 Đang phân tích kết quả...' });
      }

      // Max turns reached — ask for a final summary without tools
      try {
        const finalResponse = await this.client.chat.completions.create({
          model: this.modelName,
          messages: [...messages, { role: 'user', content: 'Hãy tổng kết lại những gì bạn đã làm.' }],
        });
        const summary = finalResponse.choices[0]?.message?.content || '✅ Hoàn thành.';
        return {
          success: true,
          message: summary,
          type: lastWrittenFile ? 'code_generated' : 'assistant_response',
          ...(lastWrittenFile ? { filePath: lastWrittenFile, action: 'created' } : {}),
        };
      } catch (_) {
        return {
          success: true,
          message: '✅ Đã thực hiện xong các thao tác.',
          type: lastWrittenFile ? 'code_generated' : 'assistant_response',
          ...(lastWrittenFile ? { filePath: lastWrittenFile, action: 'created' } : {}),
        };
      }
    } catch (error) {
      const errMsg = error.message || String(error);
      return {
        success: false,
        message: `❌ Lỗi AI Agent: ${errMsg}`,
        type: 'error',
      };
    }
  }

  resetHistory() {
    this._history = [];
  }

  // ── Tool execution ──────────────────────────────────────────

  async _executeTool(name, args) {
    try {
      switch (name) {
        case 'read_file': {
          const file = this.fileService.readFile(args.path);
          return { success: true, path: file.path, language: file.language, lineCount: file.lineCount, content: file.content };
        }
        case 'write_file': {
          const result = this.fileService.writeFile(args.path, args.content);
          return { success: true, path: result.path, action: result.action, lineCount: result.lineCount };
        }
        case 'list_files': {
          const result = this.fileService.listDirectory(args.path || '.');
          return { success: true, path: result.path, items: result.items.map(i => ({ name: i.name, isDirectory: i.isDirectory })) };
        }
        case 'search_files': {
          const result = this.fileService.searchFiles(args.query);
          return { success: true, query: args.query, results: result.results.map(r => ({ name: r.name, path: r.path, isDirectory: r.isDirectory })) };
        }
        case 'run_terminal': {
          const result = await this.terminalService.execute(args.command, this.workspaceRoot);
          let output = result.output || '';
          if (output.length > 4000) {
            output = output.slice(0, 2000) + '\n... (truncated) ...\n' + output.slice(-1500);
          }
          return { success: result.exitCode === 0, exitCode: result.exitCode, output };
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
      case 'read_file': return `📖 Đang đọc file ${args.path}...`;
      case 'write_file': return `✍️ Đang ghi file ${args.path}...`;
      case 'list_files': return `📂 Đang xem thư mục ${args.path || '.'}...`;
      case 'search_files': return `🔍 Đang tìm kiếm "${args.query}"...`;
      case 'run_terminal': return `💻 Đang chạy: ${args.command}`;
      default: return `⚙️ Đang thực thi ${name}...`;
    }
  }
}

module.exports = OpenAIAgent;
