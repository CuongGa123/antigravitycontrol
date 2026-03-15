// Terminal Service for Mobile IDE
const { spawn } = require('child_process');

class TerminalService {
  constructor() {
    this.processes = new Map(); // id -> process info
    this.maxProcesses = 5;
    this.nextId = 1;
  }

  // Execute a command and return output
  async execute(command, cwd) {
    return new Promise((resolve, reject) => {
      const id = this.nextId++;
      let output = '';
      let errorOutput = '';

      const parts = command.match(/(?:[^\s"']+|"[^"]*"|'[^']*')+/g) || [];
      const cmd = parts[0];
      const args = parts.slice(1).map(a => a.replace(/^['"]|['"]$/g, ''));

      const proc = spawn(cmd, args, {
        cwd: cwd,
        shell: true,
        env: { ...process.env, PAGER: 'cat' },
        timeout: 60000, // 60s timeout
      });

      this.processes.set(id, {
        id, command, pid: proc.pid, startTime: Date.now(), status: 'running'
      });

      proc.stdout.on('data', (data) => {
        output += data.toString();
      });

      proc.stderr.on('data', (data) => {
        errorOutput += data.toString();
      });

      proc.on('close', (code) => {
        const info = this.processes.get(id);
        if (info) {
          info.status = code === 0 ? 'done' : 'error';
          info.exitCode = code;
          info.duration = Date.now() - info.startTime;
        }

        resolve({
          id,
          command,
          exitCode: code,
          output: output.trim(),
          error: errorOutput.trim(),
          duration: info ? info.duration : 0,
          success: code === 0,
        });
      });

      proc.on('error', (err) => {
        const info = this.processes.get(id);
        if (info) info.status = 'error';
        reject({
          id,
          command,
          error: err.message,
          success: false,
        });
      });
    });
  }

  // Execute with real-time streaming via callback
  executeStream(command, cwd, onData, onDone) {
    const id = this.nextId++;
    const parts = command.match(/(?:[^\s"']+|"[^"]*"|'[^']*')+/g) || [];
    const cmd = parts[0];
    const args = parts.slice(1).map(a => a.replace(/^['"]|['"]$/g, ''));

    const proc = spawn(cmd, args, {
      cwd: cwd,
      shell: true,
      env: { ...process.env, PAGER: 'cat' },
      timeout: 120000,
    });

    this.processes.set(id, {
      id, command, pid: proc.pid, startTime: Date.now(), status: 'running', process: proc
    });

    let fullOutput = '';

    proc.stdout.on('data', (data) => {
      const text = data.toString();
      fullOutput += text;
      if (onData) onData({ type: 'stdout', data: text });
    });

    proc.stderr.on('data', (data) => {
      const text = data.toString();
      fullOutput += text;
      if (onData) onData({ type: 'stderr', data: text });
    });

    proc.on('close', (code) => {
      const info = this.processes.get(id);
      if (info) {
        info.status = code === 0 ? 'done' : 'error';
        info.exitCode = code;
        info.duration = Date.now() - info.startTime;
        delete info.process;
      }
      if (onDone) onDone({ id, exitCode: code, output: fullOutput, success: code === 0 });
    });

    proc.on('error', (err) => {
      if (onDone) onDone({ id, error: err.message, success: false });
    });

    return id;
  }

  // Kill a running process
  killProcess(id) {
    const info = this.processes.get(id);
    if (info && info.process) {
      info.process.kill('SIGTERM');
      info.status = 'killed';
      return { id, action: 'killed' };
    }
    return { id, action: 'not_found' };
  }

  // Get process list
  getProcesses() {
    const list = [];
    for (const [id, info] of this.processes) {
      list.push({
        id: info.id,
        command: info.command,
        status: info.status,
        duration: Date.now() - info.startTime,
        pid: info.pid,
      });
    }
    return list;
  }

  // Cleanup finished processes
  cleanup() {
    for (const [id, info] of this.processes) {
      if (['done', 'error', 'killed'].includes(info.status)) {
        this.processes.delete(id);
      }
    }
  }
}

module.exports = TerminalService;
