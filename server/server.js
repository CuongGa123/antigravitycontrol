// CuongVH Agent AI Controller — Mobile IDE Server
// WebSocket + REST API for remote IDE control

const express = require('express');
const http = require('http');
const { WebSocketServer } = require('ws');
const cors = require('cors');
const path = require('path');

const FileService = require('./file_service');
const TerminalService = require('./terminal_service');
const AIService = require('./ai_service');

const app = express();
const server = http.createServer(app);
const wss = new WebSocketServer({ server });

app.use(cors());
app.use(express.json({ limit: '5mb' }));

// Strip cPanel Passenger URL prefix (e.g., /agentai → /)
const BASE_PATH = process.env.BASE_PATH || '';
if (BASE_PATH) {
  app.use((req, res, next) => {
    if (req.url.startsWith(BASE_PATH)) {
      req.url = req.url.slice(BASE_PATH.length) || '/';
    }
    next();
  });
}

// Workspace root = parent project directory
const WORKSPACE = path.resolve(__dirname, '..');
const fileService = new FileService(WORKSPACE);
const terminalService = new TerminalService();
const aiService = new AIService(fileService, terminalService);

// Track connected clients
const clients = new Set();

// ============= WebSocket =============
wss.on('connection', (ws, req) => {
  console.log('🔌 Client connected');
  clients.add(ws);

  // Send welcome + workspace info
  const info = fileService.getWorkspaceInfo();
  ws.send(JSON.stringify({
    type: 'connected',
    message: `🚀 Kết nối thành công!\nWorkspace: ${info.name} (${info.projectType})\n${info.fileCount} files, ${info.dirCount} thư mục`,
    workspace: info,
    chatEngines: aiService.getChatEngines(),
    defaultChatEngine: aiService.getDefaultChatEngineId(),
    timestamp: new Date().toISOString(),
  }));

  ws.on('message', (data) => {
    try {
      const parsed = JSON.parse(data.toString());
      handleWsMessage(ws, parsed);
    } catch (err) {
      ws.send(JSON.stringify({ type: 'error', message: err.message }));
    }
  });

  ws.on('close', () => {
    console.log('🔌 Client disconnected');
    clients.delete(ws);
  });
});

async function handleWsMessage(ws, msg) {
  const { action, data } = msg;

  switch (action) {
    case 'chat': {
      const engine =
        aiService.getChatEngine(data.engine) ||
        aiService.getChatEngine(aiService.getDefaultChatEngineId());
      const sendTyping = (payload) => {
        ws.send(
          JSON.stringify({
            type: 'typing',
            isTyping: true,
            agentName: engine?.name,
            model: engine?.model,
            ...payload,
          }),
        );
      };

      // AI chat for code generation
      sendTyping({ status: 'Đang phân tích yêu cầu...' });

      // Simulate processing
      await new Promise(r => setTimeout(r, 300 + Math.random() * 500));

      const result = await aiService.processInstruction(data.message, {
        engine: data.engine,
        onProgress: sendTyping,
      });

      ws.send(JSON.stringify({
        type: 'ai_response',
        ...result,
        timestamp: new Date().toISOString(),
      }));

      // Broadcast file change if code was generated
      if (result.filePath) {
        broadcast({ type: 'file_changed', filePath: result.filePath, action: result.action });
      }
      break;
    }

    case 'terminal': {
      // Execute terminal command with streaming
      const cmdId = terminalService.executeStream(
        data.command,
        WORKSPACE,
        (chunk) => {
          ws.send(JSON.stringify({
            type: 'terminal_output',
            ...chunk,
            timestamp: new Date().toISOString(),
          }));
        },
        (result) => {
          ws.send(JSON.stringify({
            type: 'terminal_done',
            ...result,
            timestamp: new Date().toISOString(),
          }));
        }
      );
      ws.send(JSON.stringify({
        type: 'terminal_started',
        id: cmdId,
        command: data.command,
      }));
      break;
    }

    case 'list_files': {
      try {
        const result = fileService.listBrowserDirectory(data.path || '.');
        ws.send(JSON.stringify({ type: 'file_list', ...result }));
      } catch (e) {
        ws.send(JSON.stringify({ type: 'error', message: e.message }));
      }
      break;
    }

    case 'read_file': {
      try {
        const result = fileService.readBrowserFile(data.path);
        ws.send(JSON.stringify({ type: 'file_content', ...result }));
      } catch (e) {
        ws.send(JSON.stringify({ type: 'error', message: e.message }));
      }
      break;
    }

    case 'write_file': {
      try {
        const result = fileService.writeFile(data.path, data.content);
        ws.send(JSON.stringify({ type: 'file_saved', ...result }));
        broadcast({ type: 'file_changed', filePath: data.path, action: result.action });
      } catch (e) {
        ws.send(JSON.stringify({ type: 'error', message: e.message }));
      }
      break;
    }

    case 'search': {
      try {
        const result = fileService.searchBrowserFiles(data.query, data.path || '.');
        ws.send(JSON.stringify({ type: 'search_result', ...result }));
      } catch (e) {
        ws.send(JSON.stringify({ type: 'error', message: e.message }));
      }
      break;
    }
  }
}

function broadcast(msg) {
  const data = JSON.stringify(msg);
  clients.forEach(c => { if (c.readyState === 1) c.send(data); });
}

// ============= REST API =============

app.get('/health', (req, res) => {
  res.json({
    status: 'healthy',
    server: 'CuongVH Agent AI Server',
    version: '3.0',
    workspace: fileService.getWorkspaceInfo(),
    chatEngines: aiService.getChatEngines(),
    clients: clients.size,
  });
});

app.get('/workspace', (req, res) => {
  res.json(fileService.getWorkspaceInfo());
});

app.get('/files', (req, res) => {
  try {
    const result = fileService.listBrowserDirectory(req.query.path || '.');
    res.json(result);
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

app.get('/file', (req, res) => {
  try {
    const result = fileService.readBrowserFile(req.query.path);
    res.json(result);
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

app.post('/file', (req, res) => {
  try {
    const result = fileService.writeFile(req.body.path, req.body.content);
    broadcast({ type: 'file_changed', filePath: req.body.path, action: result.action });
    res.json(result);
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

app.delete('/file', (req, res) => {
  try {
    const result = fileService.deleteFile(req.query.path);
    broadcast({ type: 'file_changed', filePath: req.query.path, action: 'deleted' });
    res.json(result);
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

app.get('/search', (req, res) => {
  try {
    const result = fileService.searchBrowserFiles(req.query.q || '', req.query.path || '.');
    res.json(result);
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

app.post('/terminal', async (req, res) => {
  try {
    const result = await terminalService.execute(req.body.command, WORKSPACE);
    res.json(result);
  } catch (e) {
    res.status(500).json({ error: e.message || e });
  }
});

app.post('/ai/generate', async (req, res) => {
  try {
    const result = await aiService.processInstruction(req.body.instruction, {
      engine: req.body.engine,
    });
    if (result.filePath) {
      broadcast({ type: 'file_changed', filePath: result.filePath, action: result.action });
    }
    res.json(result);
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ============= Start =============
const PORT = process.env.PORT || 3000;
server.listen(PORT, '0.0.0.0', () => {
  const info = fileService.getWorkspaceInfo();
  console.log('');
  console.log('╔═════════════════════════════════════════╗');
  console.log('║   🖥️  CuongVH Agent AI Server v3.0    ║');
  console.log('╠═════════════════════════════════════════╣');
  console.log(`║   HTTP:      http://0.0.0.0:${PORT}          ║`);
  console.log(`║   WS:        ws://0.0.0.0:${PORT}            ║`);
  console.log(`║   Workspace: ${info.name.padEnd(23)}    ║`);
  console.log(`║   Type:      ${info.projectType.padEnd(23)}    ║`);
  console.log(`║   Files:     ${String(info.fileCount).padEnd(23)}    ║`);
  console.log('║   Status:    Ready                       ║');
  console.log('╚═════════════════════════════════════════╝');
  console.log('');
});
