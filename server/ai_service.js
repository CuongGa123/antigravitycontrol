// AI Code Generation Service for Mobile IDE
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn, spawnSync } = require('child_process');
const GeminiAgent = require('./gemini_agent');
const OpenAIAgent = require('./openai_agent');

const CODEX_RESPONSE_SCHEMA_PATH = path.join(
  __dirname,
  'codex_response_schema.json',
);
const CODEX_EXEC_TIMEOUT_MS = 15000;

// Code templates for common patterns
const TEMPLATES = {
  // Dart/Flutter templates
  'dart_model': (name, fields) => {
    const className = capitalize(name);
    const fieldDefs = fields.map(f => `  final ${f.type} ${f.name};`).join('\n');
    const constructorParams = fields.map(f => `    required this.${f.name},`).join('\n');
    const fromJsonFields = fields.map(f => {
      if (f.type === 'int') return `      ${f.name}: (json['${f.name}'] ?? 0).toInt(),`;
      if (f.type === 'double') return `      ${f.name}: (json['${f.name}'] ?? 0.0).toDouble(),`;
      if (f.type === 'bool') return `      ${f.name}: json['${f.name}'] ?? false,`;
      return `      ${f.name}: json['${f.name}'] ?? '',`;
    }).join('\n');
    const toJsonFields = fields.map(f => `      '${f.name}': ${f.name},`).join('\n');

    return `class ${className} {
${fieldDefs}

  const ${className}({
${constructorParams}
  });

  factory ${className}.fromJson(Map<String, dynamic> json) {
    return ${className}(
${fromJsonFields}
    );
  }

  Map<String, dynamic> toJson() {
    return {
${toJsonFields}
    };
  }

  @override
  String toString() => '${className}(${fields.map(f => `${f.name}: \$${f.name}`).join(', ')})';
}
`;
  },

  'dart_stateless_widget': (name) => {
    const className = capitalize(name);
    return `import 'package:flutter/material.dart';

class ${className} extends StatelessWidget {
  const ${className}({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      child: const Center(
        child: Text('${className}'),
      ),
    );
  }
}
`;
  },

  'dart_stateful_widget': (name) => {
    const className = capitalize(name);
    return `import 'package:flutter/material.dart';

class ${className} extends StatefulWidget {
  const ${className}({super.key});

  @override
  State<${className}> createState() => _${className}State();
}

class _${className}State extends State<${className}> {
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      child: const Center(
        child: Text('${className}'),
      ),
    );
  }
}
`;
  },

  'dart_provider': (name) => {
    const className = capitalize(name) + 'Provider';
    return `import 'package:flutter/material.dart';

class ${className} extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void setError(String? error) {
    _error = error;
    notifyListeners();
  }

  Future<void> fetchData() async {
    setLoading(true);
    setError(null);
    try {
      // TODO: Implement data fetching
      await Future.delayed(const Duration(seconds: 1));
    } catch (e) {
      setError(e.toString());
    } finally {
      setLoading(false);
    }
  }
}
`;
  },

  'dart_service': (name) => {
    const className = capitalize(name) + 'Service';
    return `class ${className} {
  static final ${className} _instance = ${className}._internal();
  factory ${className}() => _instance;
  ${className}._internal();

  Future<void> init() async {
    // TODO: Initialize service
  }

  Future<void> dispose() async {
    // TODO: Clean up resources
  }
}
`;
  },

  // JavaScript/Node templates
  'js_express_route': (name) => {
    return `const express = require('express');
const router = express.Router();

// GET /${name}
router.get('/', async (req, res) => {
  try {
    res.json({ message: '${capitalize(name)} list' });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// GET /${name}/:id
router.get('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    res.json({ message: '${capitalize(name)} detail', id });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// POST /${name}
router.post('/', async (req, res) => {
  try {
    const data = req.body;
    res.status(201).json({ message: '${capitalize(name)} created', data });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
`;
  },

  'js_model': (name, fields) => {
    const className = capitalize(name);
    const constructorFields = fields.map(f => `    this.${f.name} = ${f.name};`).join('\n');
    const params = fields.map(f => f.name).join(', ');
    return `class ${className} {
  constructor(${params}) {
${constructorFields}
  }

  toJSON() {
    return {
${fields.map(f => `      ${f.name}: this.${f.name},`).join('\n')}
    };
  }

  static fromJSON(json) {
    return new ${className}(
${fields.map(f => `      json.${f.name}`).join(',\n')}
    );
  }
}

module.exports = ${className};
`;
  },
};

class AIService {
  constructor(fileService, terminalService) {
    this.fileService = fileService;
    this.terminalService = terminalService;
    this.workspaceRoot = fileService.workspaceRoot;
    this._geminiAgent = null;
    this._openaiAgent = null;
  }

  getChatEngines() {
    return [this._getCodexEngine(), this._getAntiGravityEngine()];
  }

  getDefaultChatEngineId() {
    return 'codex';
  }

  getChatEngine(engineId) {
    return this.getChatEngines().find((engine) => engine.id === engineId);
  }

  async processInstruction(instruction, options = {}) {
    const engineId = options.engine || this.getDefaultChatEngineId();
    const onProgress = options.onProgress;

    switch (engineId) {
      case 'codex':
        return this._processWithCodex(instruction, { onProgress });
      case 'antigravity':
        return this._processWithAntiGravity(instruction, { onProgress });
      default:
        return this._engineUnavailableResponse({
          id: engineId,
          name: 'Unknown IDE',
          model: 'Unknown',
          unavailableReason: `Engine "${engineId}" không được hỗ trợ.`,
        });
    }
  }

  _getCodexEngine() {
    const hasCli = commandExists('codex');
    const hasGemini = Boolean(process.env.GEMINI_API_KEY);
    let model = 'Built-in Templates';
    let description = 'Built-in code generator — tạo model, widget, provider, service, đọc/ghi file, tìm kiếm.';
    if (hasCli) {
      model = process.env.CODEX_IDE_MODEL_LABEL || 'Codex 5.4';
      description = 'Repo-aware coding agent running through the local Codex CLI.';
    } else if (hasGemini) {
      model = this._getGeminiModelLabel();
      description = 'AI Coding Agent — hiểu ngữ cảnh, đọc/sửa file, chạy terminal, trả lời tự nhiên.';
    }
    return {
      id: 'codex',
      name: 'Codex IDE',
      model,
      description,
      isDefault: true,
      available: true,
      unavailableReason: null,
    };
  }

  _getAntiGravityEngine() {
    const hasAdapter = Boolean(process.env.ANTIGRAVITY_IDE_COMMAND);
    const hasGemini = Boolean(process.env.GEMINI_API_KEY);
    let model = 'Built-in Templates';
    let description = 'Built-in code generator — tạo model, widget, provider, service, đọc/ghi file, tìm kiếm.';
    if (hasAdapter) {
      model = process.env.ANTIGRAVITY_IDE_MODEL_LABEL || 'Opus 4.6';
      description = 'External adapter slot for an Opus-backed coding engine.';
    } else if (hasGemini) {
      model = this._getGeminiModelLabel();
      description = 'AI Coding Agent — hiểu ngữ cảnh, đọc/sửa file, chạy terminal, trả lời tự nhiên.';
    }
    return {
      id: 'antigravity',
      name: 'AntiGravity IDE',
      model,
      description,
      isDefault: false,
      available: true,
      unavailableReason: null,
    };
  }

  async _processWithCodex(instruction, options = {}) {
    const engine = this._getCodexEngine();
    const hasCli = commandExists('codex');

    // If Gemini is available, prefer it over a potentially broken Codex CLI
    const geminiAgent = this._getOrCreateGeminiAgent();
    if (geminiAgent) {
      return this._processWithGemini(geminiAgent, engine, instruction, options);
    }

    // If codex CLI is available (and no Gemini), use it
    if (hasCli) {
      options.onProgress?.({
        status: 'Đang chuẩn bị workspace cho Codex IDE...',
        agentName: engine.name,
        model: engine.model,
      });

      const outputFile = path.join(
        os.tmpdir(),
        `antigravity_codex_${Date.now()}_${Math.random().toString(36).slice(2)}.json`,
      );
      const args = [
        'exec',
        '--skip-git-repo-check',
        '-s',
        'workspace-write',
        '-c',
        "reasoning.effort='high'",
        '--output-schema',
        CODEX_RESPONSE_SCHEMA_PATH,
        '-o',
        outputFile,
        '-C',
        this.workspaceRoot,
      ];

      const configuredModel = process.env.CODEX_IDE_MODEL;
      if (configuredModel) {
        args.push('-m', configuredModel);
      }

      args.push(this._buildCodexPrompt(instruction));

      try {
        options.onProgress?.({
          status: 'Đang chạy Codex IDE trên repo hiện tại...',
          agentName: engine.name,
          model: engine.model,
        });
        const result = await this._runProcess({
          command: 'codex',
          args,
          cwd: this.workspaceRoot,
        });

        if (result.exitCode !== 0) {
          throw new Error(this._extractProcessError(result.stderr));
        }

        const raw = await fs.promises.readFile(outputFile, 'utf8');
        const payload = JSON.parse(raw);
        options.onProgress?.({
          status: 'Đang đọc kết quả và mở file liên quan...',
          agentName: engine.name,
          model: engine.model,
        });
        return this._buildEngineResponse(engine, payload);
      } catch (error) {
        // Codex CLI failed — try Gemini agent as fallback
        const geminiAgent = this._getOrCreateGeminiAgent();
        if (geminiAgent) {
          console.log(`⚠️ Codex CLI failed (${error.message}), falling back to Gemini agent`);
          return this._processWithGemini(geminiAgent, engine, instruction, options);
        }
        return {
          success: false,
          message:
              '❌ Codex IDE không xử lý được yêu cầu này.\n\n' +
              `${error.message}`,
          type: 'error',
          engine: engine.id,
          agentName: engine.name,
          model: engine.model,
        };
      } finally {
        fs.promises.unlink(outputFile).catch(() => {});
      }
    }

    // Built-in template engine fallback
    const sendProgress = (status) => {
      options.onProgress?.({ status, agentName: engine.name, model: engine.model });
    };

    sendProgress('🔍 Đang phân tích yêu cầu của bạn...');
    await new Promise(r => setTimeout(r, 300 + Math.random() * 200));

    const lower = instruction.toLowerCase();
    const action = this._parseAction(lower, instruction);

    if (!action) {
      sendProgress('❓ Không nhận diện được lệnh, đang hiển thị hướng dẫn...');
      await new Promise(r => setTimeout(r, 200));
      const result = this._processLocalInstruction(instruction);
      return { ...result, engine: engine.id, agentName: engine.name, model: engine.model };
    }

    const actionLabels = {
      'dart_model':            '🎯 Đang sinh code Dart Model...',
      'dart_stateless_widget': '📱 Đang sinh StatelessWidget...',
      'dart_stateful_widget':  '📱 Đang sinh StatefulWidget...',
      'dart_provider':         '🔄 Đang sinh ChangeNotifier Provider...',
      'dart_service':          '⚙️ Đang sinh Service singleton...',
      'js_express_route':      '🌐 Đang sinh Express Router...',
      'js_model':              '📦 Đang sinh JS Model...',
      'create_file':           '📝 Đang tạo file mới...',
      'read_file':             '📖 Đang đọc nội dung file...',
      'list_files':            '📂 Đang liệt kê file trong thư mục...',
      'search':                '🔍 Đang tìm kiếm trong workspace...',
    };
    sendProgress(actionLabels[action.type] || '⚙️ Đang thực thi lệnh...');
    await new Promise(r => setTimeout(r, 300 + Math.random() * 300));

    const result = this._executeAction(action);

    if (result.filePath && result.action === 'created') {
      sendProgress(`✍️ Đang ghi file ${result.filePath}...`);
      await new Promise(r => setTimeout(r, 200 + Math.random() * 200));
      sendProgress('📄 Đang chuẩn bị preview code...');
      await new Promise(r => setTimeout(r, 150));
    } else if (result.action === 'read') {
      sendProgress('📄 Đang mở file trong Code Viewer...');
      await new Promise(r => setTimeout(r, 200));
    } else if (result.type === 'file_list' || result.type === 'search_result') {
      sendProgress('📋 Đang hiển thị kết quả...');
      await new Promise(r => setTimeout(r, 150));
    }

    return {
      ...result,
      engine: engine.id,
      agentName: engine.name,
      model: engine.model,
    };
  }

  async _processWithAntiGravity(instruction, options = {}) {
    const engine = this._getAntiGravityEngine();
    const command = process.env.ANTIGRAVITY_IDE_COMMAND;

    // If Gemini is available, prefer it
    const geminiAgent = this._getOrCreateGeminiAgent();
    if (geminiAgent) {
      return this._processWithGemini(geminiAgent, engine, instruction, options);
    }

    // If external adapter is configured, use it
    if (command) {
      try {
        options.onProgress?.({
          status: 'Đang gửi yêu cầu sang AntiGravity IDE...',
          agentName: engine.name,
          model: engine.model,
        });
        const result = await this._runProcess({
          command: '/bin/zsh',
          args: ['-lc', command],
          cwd: this.workspaceRoot,
          stdin: this._buildExternalEnginePrompt(engine, instruction),
        });

        if (result.exitCode !== 0) {
          throw new Error(this._extractProcessError(result.stderr));
        }

        const payload = JSON.parse(result.stdout.trim());
        options.onProgress?.({
          status: 'Đang đọc phản hồi từ AntiGravity IDE...',
          agentName: engine.name,
          model: engine.model,
        });
        return this._buildEngineResponse(engine, payload);
      } catch (error) {
        // External adapter failed — try Gemini agent as fallback
        const geminiAgent = this._getOrCreateGeminiAgent();
        if (geminiAgent) {
          console.log(`⚠️ AntiGravity adapter failed (${error.message}), falling back to Gemini agent`);
          return this._processWithGemini(geminiAgent, engine, instruction, options);
        }
        return {
          success: false,
          message:
              `❌ ${engine.name} chưa trả về phản hồi hợp lệ.\n\n` +
              `${error.message}`,
          type: 'error',
          engine: engine.id,
          agentName: engine.name,
          model: engine.model,
        };
      }
    }

    // Built-in template engine fallback
    const sendProgress = (status) => {
      options.onProgress?.({ status, agentName: engine.name, model: engine.model });
    };

    // Step 1: Parse instruction
    sendProgress('🔍 Đang phân tích yêu cầu của bạn...');
    await new Promise(r => setTimeout(r, 300 + Math.random() * 200));

    const lower = instruction.toLowerCase();
    const action = this._parseAction(lower, instruction);

    if (!action) {
      sendProgress('❓ Không nhận diện được lệnh, đang hiển thị hướng dẫn...');
      await new Promise(r => setTimeout(r, 200));
      const result = this._processLocalInstruction(instruction);
      return { ...result, engine: engine.id, agentName: engine.name, model: engine.model };
    }

    // Step 2: Action-specific progress
    const actionLabels = {
      'dart_model':            '🎯 Đang sinh code Dart Model...',
      'dart_stateless_widget': '📱 Đang sinh StatelessWidget...',
      'dart_stateful_widget':  '📱 Đang sinh StatefulWidget...',
      'dart_provider':         '🔄 Đang sinh ChangeNotifier Provider...',
      'dart_service':          '⚙️ Đang sinh Service singleton...',
      'js_express_route':      '🌐 Đang sinh Express Router...',
      'js_model':              '📦 Đang sinh JS Model...',
      'create_file':           '📝 Đang tạo file mới...',
      'read_file':             '📖 Đang đọc nội dung file...',
      'list_files':            '📂 Đang liệt kê file trong thư mục...',
      'search':                '🔍 Đang tìm kiếm trong workspace...',
    };
    sendProgress(actionLabels[action.type] || '⚙️ Đang thực thi lệnh...');
    await new Promise(r => setTimeout(r, 300 + Math.random() * 300));

    // Step 3: Execute
    const result = this._executeAction(action);

    // Step 4: Post-processing progress
    if (result.filePath && result.action === 'created') {
      sendProgress(`✍️ Đang ghi file ${result.filePath}...`);
      await new Promise(r => setTimeout(r, 200 + Math.random() * 200));
      sendProgress('📄 Đang chuẩn bị preview code...');
      await new Promise(r => setTimeout(r, 150));
    } else if (result.action === 'read') {
      sendProgress('📄 Đang mở file trong Code Viewer...');
      await new Promise(r => setTimeout(r, 200));
    } else if (result.type === 'file_list' || result.type === 'search_result') {
      sendProgress('📋 Đang hiển thị kết quả...');
      await new Promise(r => setTimeout(r, 150));
    }

    return {
      ...result,
      engine: engine.id,
      agentName: engine.name,
      model: engine.model,
    };
  }

  _buildCodexPrompt(instruction) {
    return [
      'You are Codex IDE embedded in a mobile Flutter IDE.',
      `Workspace root: ${this.workspaceRoot}`,
      'Inspect and edit files inside the workspace when needed to satisfy the request.',
      'Keep the final user-facing message concise and actionable.',
      'If one file should be opened in the mobile code viewer, set primaryFile to its relative path.',
      'If no file should be opened, set primaryFile to null.',
      'Return only JSON that matches the provided schema.',
      `User request:\n${instruction}`,
    ].join('\n\n');
  }

  _buildExternalEnginePrompt(engine, instruction) {
    return [
      `You are ${engine.name} inside the AntiGravity mobile IDE.`,
      `Model label: ${engine.model}`,
      `Workspace root: ${this.workspaceRoot}`,
      'Read this prompt from stdin and reply with JSON matching the same schema as Codex IDE.',
      `User request:\n${instruction}`,
    ].join('\n\n');
  }

  _buildEngineResponse(engine, payload) {
    const action = payload.action || 'none';
    const primaryFile = typeof payload.primaryFile === 'string' &&
            payload.primaryFile.trim().length > 0
        ? payload.primaryFile
        : null;

    let file = null;
    if (primaryFile != null) {
      try {
        file = this.fileService.readFile(primaryFile);
      } catch (_) {
        file = null;
      }
    }

    return {
      success: true,
      message: payload.message,
      filePath: file?.path,
      code: file?.content,
      language: file?.language,
      action,
      type: file == null
          ? 'assistant_response'
          : action === 'read'
              ? 'file_read'
              : 'code_generated',
      engine: engine.id,
      agentName: engine.name,
      model: engine.model,
    };
  }

  _engineUnavailableResponse(engine) {
    return {
      success: false,
      message:
          `⚠️ ${engine.name} (${engine.model}) chưa sẵn sàng.\n\n` +
          `${engine.unavailableReason}`,
      type: 'error',
      engine: engine.id,
      agentName: engine.name,
      model: engine.model,
    };
  }

  _extractProcessError(stderr) {
    const lines = stderr
        .split('\n')
        .map((line) => line.trim())
        .filter(Boolean);
    return lines.length === 0
        ? 'Command exited with an unknown error.'
        : lines[lines.length - 1];
  }

  _runProcess({ command, args, cwd, stdin }) {
    return new Promise((resolve, reject) => {
      const child = spawn(command, args, {
        cwd,
        env: process.env,
        stdio: 'pipe',
      });
      let stdout = '';
      let stderr = '';
      let finished = false;

      const timeout = setTimeout(() => {
        if (finished) return;
        finished = true;
        child.kill('SIGTERM');
        reject(new Error('Timed out while waiting for the engine response.'));
      }, CODEX_EXEC_TIMEOUT_MS);

      child.stdout.on('data', (chunk) => {
        stdout += chunk.toString();
      });
      child.stderr.on('data', (chunk) => {
        stderr += chunk.toString();
      });
      child.on('error', (error) => {
        if (finished) return;
        finished = true;
        clearTimeout(timeout);
        reject(error);
      });
      child.on('close', (exitCode) => {
        if (finished) return;
        finished = true;
        clearTimeout(timeout);
        resolve({ exitCode: exitCode ?? 1, stdout, stderr });
      });

      if (stdin && stdin.length > 0) {
        child.stdin.write(stdin);
      }
      child.stdin.end();
    });
  }

  // Built-in template engine for AntiGravity IDE.
  _processLocalInstruction(instruction) {
    const lower = instruction.toLowerCase();

    // Parse the instruction to determine action
    const action = this._parseAction(lower, instruction);

    if (!action) {
      return {
        success: false,
        message: '❌ Không hiểu yêu cầu. Hãy thử các mẫu sau:\n\n' +
          '• "Tạo model User với name, email, age"\n' +
          '• "Tạo StatefulWidget LoginScreen"\n' +
          '• "Tạo Provider cho Authentication"\n' +
          '• "Tạo service ApiService"\n' +
          '• "Tạo file lib/utils/helpers.dart"\n' +
          '• "Đọc file lib/main.dart"\n' +
          '• "Liệt kê files trong lib/"\n' +
          '• "Tìm file main"',
        type: 'help',
      };
    }

    return this._executeAction(action);
  }

  _parseAction(lower, original) {
    // Create model
    let match = lower.match(/(?:tạo|create)\s+(?:model|lớp|class)\s+(\w+)(?:\s+(?:với|with|có|gồm|fields?)\s+(.+))?/i);
    if (match) {
      const name = match[1];
      const fieldsStr = match[2] || 'id, name';
      const fields = this._parseFields(fieldsStr);
      const isJs = lower.includes('js') || lower.includes('javascript') || lower.includes('node');
      return { type: isJs ? 'js_model' : 'dart_model', name, fields };
    }

    // Create StatefulWidget
    match = lower.match(/(?:tạo|create)\s+(?:stateful\s*widget|widget\s+stateful|stateful)\s+(\w+)/i);
    if (match) {
      return { type: 'dart_stateful_widget', name: match[1] };
    }

    // Create StatelessWidget
    match = lower.match(/(?:tạo|create)\s+(?:stateless\s*widget|widget\s+stateless|widget|screen|page|view)\s+(\w+)/i);
    if (match) {
      return { type: 'dart_stateless_widget', name: match[1] };
    }

    // Create Provider
    match = lower.match(/(?:tạo|create)\s+(?:provider|state)\s+(?:cho\s+|for\s+)?(\w+)/i);
    if (match) {
      return { type: 'dart_provider', name: match[1] };
    }

    // Create Service
    match = lower.match(/(?:tạo|create)\s+(?:service|dịch vụ)\s+(\w+)/i);
    if (match) {
      return { type: 'dart_service', name: match[1] };
    }

    // Create Express route
    match = lower.match(/(?:tạo|create)\s+(?:route|api|endpoint)\s+(\w+)/i);
    if (match) {
      return { type: 'js_express_route', name: match[1] };
    }

    // Create file with path
    match = lower.match(/(?:tạo|create)\s+file\s+([^\s]+)/i);
    if (match) {
      return { type: 'create_file', path: match[1] };
    }

    // Read file
    match = lower.match(/(?:đọc|read|xem|view|mở|open)\s+(?:file\s+)?([^\s]+)/i);
    if (match) {
      return { type: 'read_file', path: match[1] };
    }

    // List files
    match = lower.match(/(?:liệt kê|list|ls|xem)\s+(?:files?|thư mục|folder|dir)?\s*(?:trong\s+|in\s+)?([^\s]*)/i);
    if (match) {
      return { type: 'list_files', path: match[1] || '.' };
    }

    // Search files
    match = lower.match(/(?:tìm|search|find)\s+(?:file\s+)?(\w+)/i);
    if (match) {
      return { type: 'search', query: match[1] };
    }

    return null;
  }

  _parseFields(fieldsStr) {
    // Parse "name, email String, age int" into typed fields
    const parts = fieldsStr.split(/[,;]+/).map(s => s.trim()).filter(Boolean);
    return parts.map(part => {
      const tokens = part.split(/\s+/);
      if (tokens.length >= 2) {
        const name = tokens[0];
        const type = this._mapType(tokens[1]);
        return { name, type };
      }
      // Default to String type
      const name = tokens[0].replace(/[^a-zA-Z0-9_]/g, '');
      return { name, type: 'String' };
    });
  }

  _mapType(typeStr) {
    const t = typeStr.toLowerCase();
    if (['int', 'integer', 'số', 'number'].includes(t)) return 'int';
    if (['double', 'float', 'decimal'].includes(t)) return 'double';
    if (['bool', 'boolean', 'logic'].includes(t)) return 'bool';
    if (['list', 'array', 'mảng'].includes(t)) return 'List<dynamic>';
    if (['map', 'dict', 'object'].includes(t)) return 'Map<String, dynamic>';
    if (['datetime', 'date', 'time', 'ngày'].includes(t)) return 'DateTime';
    return 'String';
  }

  _executeAction(action) {
    try {
      switch (action.type) {
        case 'dart_model': {
          const code = TEMPLATES.dart_model(action.name, action.fields);
          const fileName = toSnakeCase(action.name) + '.dart';
          const filePath = `lib/models/${fileName}`;
          this.fileService.writeFile(filePath, code);
          return {
            success: true,
            message: `✅ Đã tạo model **${capitalize(action.name)}** tại \`${filePath}\``,
            filePath,
            code,
            action: 'created',
            type: 'code_generated',
          };
        }

        case 'dart_stateless_widget': {
          const code = TEMPLATES.dart_stateless_widget(action.name);
          const fileName = toSnakeCase(action.name) + '.dart';
          const filePath = `lib/widgets/${fileName}`;
          this.fileService.writeFile(filePath, code);
          return {
            success: true,
            message: `✅ Đã tạo StatelessWidget **${capitalize(action.name)}** tại \`${filePath}\``,
            filePath,
            code,
            action: 'created',
            type: 'code_generated',
          };
        }

        case 'dart_stateful_widget': {
          const code = TEMPLATES.dart_stateful_widget(action.name);
          const fileName = toSnakeCase(action.name) + '.dart';
          const filePath = `lib/screens/${fileName}`;
          this.fileService.writeFile(filePath, code);
          return {
            success: true,
            message: `✅ Đã tạo StatefulWidget **${capitalize(action.name)}** tại \`${filePath}\``,
            filePath,
            code,
            action: 'created',
            type: 'code_generated',
          };
        }

        case 'dart_provider': {
          const code = TEMPLATES.dart_provider(action.name);
          const fileName = toSnakeCase(action.name) + '_provider.dart';
          const filePath = `lib/providers/${fileName}`;
          this.fileService.writeFile(filePath, code);
          return {
            success: true,
            message: `✅ Đã tạo Provider **${capitalize(action.name)}Provider** tại \`${filePath}\``,
            filePath,
            code,
            action: 'created',
            type: 'code_generated',
          };
        }

        case 'dart_service': {
          const code = TEMPLATES.dart_service(action.name);
          const fileName = toSnakeCase(action.name) + '_service.dart';
          const filePath = `lib/services/${fileName}`;
          this.fileService.writeFile(filePath, code);
          return {
            success: true,
            message: `✅ Đã tạo Service **${capitalize(action.name)}Service** tại \`${filePath}\``,
            filePath,
            code,
            action: 'created',
            type: 'code_generated',
          };
        }

        case 'js_express_route': {
          const code = TEMPLATES.js_express_route(action.name);
          const filePath = `routes/${action.name}.js`;
          this.fileService.writeFile(filePath, code);
          return {
            success: true,
            message: `✅ Đã tạo Express route **${action.name}** tại \`${filePath}\``,
            filePath,
            code,
            action: 'created',
            type: 'code_generated',
          };
        }

        case 'js_model': {
          const code = TEMPLATES.js_model(action.name, action.fields);
          const filePath = `models/${action.name}.js`;
          this.fileService.writeFile(filePath, code);
          return {
            success: true,
            message: `✅ Đã tạo JS Model **${capitalize(action.name)}** tại \`${filePath}\``,
            filePath,
            code,
            action: 'created',
            type: 'code_generated',
          };
        }

        case 'create_file': {
          this.fileService.writeFile(action.path, '// TODO: Implement\n');
          return {
            success: true,
            message: `✅ Đã tạo file \`${action.path}\``,
            filePath: action.path,
            action: 'created',
            type: 'file_created',
          };
        }

        case 'read_file': {
          const file = this.fileService.readFile(action.path);
          return {
            success: true,
            message: `📄 **${file.name}** (${file.language}, ${file.lineCount} dòng)`,
            filePath: file.path,
            code: file.content,
            language: file.language,
            action: 'read',
            type: 'file_read',
          };
        }

        case 'list_files': {
          const result = this.fileService.listDirectory(action.path);
          const list = result.items.map(item => {
            if (item.isDirectory) return `📁 ${item.name}/ (${item.childCount} items)`;
            return `📄 ${item.name} (${item.language || 'text'})`;
          }).join('\n');
          return {
            success: true,
            message: `📂 **${action.path}**\n\n${list}`,
            items: result.items,
            action: 'listed',
            type: 'file_list',
          };
        }

        case 'search': {
          const result = this.fileService.searchFiles(action.query);
          if (result.results.length === 0) {
            return { success: true, message: `🔍 Không tìm thấy "${action.query}"`, type: 'search_result' };
          }
          const list = result.results.map(r =>
            `${r.isDirectory ? '📁' : '📄'} ${r.path}`
          ).join('\n');
          return {
            success: true,
            message: `🔍 Tìm thấy **${result.results.length}** kết quả cho "${action.query}":\n\n${list}`,
            results: result.results,
            type: 'search_result',
          };
        }

        default:
          return { success: false, message: '❌ Action không hỗ trợ', type: 'error' };
      }
    } catch (error) {
      return { success: false, message: `❌ Lỗi: ${error.message}`, type: 'error' };
    }
  }
  // ── Gemini agent helpers ─────────────────────────────────

  _getOrCreateGeminiAgent() {
    // Priority: DashScope/OpenAI-compatible > Gemini
    const dashscopeKey = process.env.DASHSCOPE_API_KEY;
    if (dashscopeKey) {
      if (!this._openaiAgent) {
        const info = this.fileService.getWorkspaceInfo();
        this._openaiAgent = new OpenAIAgent({
          apiKey: dashscopeKey,
          baseURL: process.env.OPENAI_BASE_URL || 'https://dashscope-intl.aliyuncs.com/compatible-mode/v1',
          model: process.env.AI_MODEL || 'qwen3.5-plus',
          fileService: this.fileService,
          terminalService: this.terminalService,
          workspaceRoot: this.workspaceRoot,
          projectType: info.projectType,
        });
        console.log(`🤖 OpenAI Agent initialized (model: ${this._openaiAgent.modelLabel}, base: ${process.env.OPENAI_BASE_URL || 'dashscope-intl'})`);
      }
      return this._openaiAgent;
    }

    const geminiKey = process.env.GEMINI_API_KEY;
    if (!geminiKey) return null;

    if (!this._geminiAgent) {
      const info = this.fileService.getWorkspaceInfo();
      this._geminiAgent = new GeminiAgent({
        apiKey: geminiKey,
        fileService: this.fileService,
        terminalService: this.terminalService,
        workspaceRoot: this.workspaceRoot,
        projectType: info.projectType,
        model: process.env.GEMINI_MODEL || undefined,
      });
      console.log(`🤖 Gemini Agent initialized (model: ${this._geminiAgent.modelLabel})`);
    }
    return this._geminiAgent;
  }

  _getGeminiModelLabel() {
    if (process.env.DASHSCOPE_API_KEY) {
      return process.env.AI_MODEL || 'Qwen 3.5 Plus';
    }
    return process.env.GEMINI_MODEL || 'Gemini 2.0 Flash';
  }

  async _processWithGemini(agent, engine, instruction, options = {}) {
    const onProgress = (payload) => {
      options.onProgress?.({
        ...payload,
        agentName: engine.name,
        model: engine.model,
      });
    };

    const result = await agent.run(instruction, { onProgress });

    return {
      ...result,
      engine: engine.id,
      agentName: engine.name,
      model: engine.model,
    };
  }
}

// Helpers
function capitalize(str) {
  return str.charAt(0).toUpperCase() + str.slice(1);
}

function toSnakeCase(str) {
  return str.replace(/([A-Z])/g, '_$1').toLowerCase().replace(/^_/, '');
}

function commandExists(command) {
  const result = spawnSync('which', [command], {
    stdio: 'ignore',
    env: process.env,
  });
  return result.status === 0;
}

module.exports = AIService;
