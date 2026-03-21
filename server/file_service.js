// File System Service for Mobile IDE
const fs = require('fs');
const path = require('path');

// Allowed extensions for code files
const CODE_EXTENSIONS = new Set([
  '.dart', '.js', '.ts', '.jsx', '.tsx', '.py', '.java', '.kt', '.swift',
  '.html', '.css', '.scss', '.json', '.yaml', '.yml', '.xml', '.md',
  '.txt', '.sh', '.bat', '.gradle', '.properties', '.env', '.gitignore',
  '.sql', '.graphql', '.proto', '.toml', '.ini', '.cfg', '.conf',
  '.c', '.cpp', '.h', '.hpp', '.rs', '.go', '.rb', '.php',
]);

const IGNORED_DIRS = new Set([
  'node_modules', '.git', '.dart_tool', '.idea', 'build', '.gradle',
  '__pycache__', '.next', 'dist', '.cache', 'coverage', '.pub-cache',
  'ios/Pods', '.symlinks', '.plugin_symlinks',
]);

const LANGUAGE_MAP = {
  '.dart': 'dart', '.js': 'javascript', '.ts': 'typescript',
  '.jsx': 'jsx', '.tsx': 'tsx', '.py': 'python', '.java': 'java',
  '.kt': 'kotlin', '.swift': 'swift', '.html': 'html', '.css': 'css',
  '.scss': 'scss', '.json': 'json', '.yaml': 'yaml', '.yml': 'yaml',
  '.xml': 'xml', '.md': 'markdown', '.sh': 'shell', '.sql': 'sql',
  '.rs': 'rust', '.go': 'go', '.rb': 'ruby', '.php': 'php',
  '.c': 'c', '.cpp': 'cpp', '.h': 'c', '.hpp': 'cpp',
};

class FileService {
  constructor(workspaceRoot) {
    this.workspaceRoot = path.resolve(workspaceRoot);
    this.browserRoot = path.parse(this.workspaceRoot).root;
  }

  // Ensure path is within workspace (used for write/create/delete operations)
  _safePath(relativePath) {
    const resolved = path.resolve(this.workspaceRoot, relativePath || '.');
    if (!resolved.startsWith(this.workspaceRoot)) {
      throw new Error('Access denied: path outside workspace');
    }
    return resolved;
  }

  _resolveBrowserPath(inputPath = '.') {
    if (!inputPath || inputPath === '.') {
      return this.browserRoot;
    }

    return path.isAbsolute(inputPath)
      ? path.resolve(inputPath)
      : path.resolve(this.browserRoot, inputPath);
  }

  _toBrowserRelative(fullPath) {
    const resolved = path.resolve(fullPath);
    if (resolved === this.browserRoot) {
      return '.';
    }
    return path.relative(this.browserRoot, resolved);
  }

  _getBrowserEntryMeta(fullPath, entry) {
    let stat = null;
    let isDirectory = entry.isDirectory();

    try {
      stat = fs.statSync(fullPath);
      if (stat.isDirectory()) {
        isDirectory = true;
      }
    } catch (e) {
      stat = null;
    }

    return { stat, isDirectory };
  }

  // List files and directories for the full machine browser
  listBrowserDirectory(inputPath = '.') {
    const dirPath = this._resolveBrowserPath(inputPath);

    if (!fs.existsSync(dirPath)) {
      throw new Error(`Directory not found: ${inputPath}`);
    }

    const entries = fs.readdirSync(dirPath, { withFileTypes: true });
    const items = [];

    for (const entry of entries) {
      if (entry.name.startsWith('.')) continue;
      if (IGNORED_DIRS.has(entry.name)) continue;

      const fullPath = path.join(dirPath, entry.name);
      const browserPath = this._toBrowserRelative(fullPath);
      const ext = path.extname(entry.name).toLowerCase();
      const { stat, isDirectory } = this._getBrowserEntryMeta(fullPath, entry);

      const item = {
        name: entry.name,
        path: browserPath,
        isDirectory,
        language: LANGUAGE_MAP[ext] || null,
      };

      if (!isDirectory) {
        try {
          if (stat) {
            item.size = stat.size;
            item.modified = stat.mtime.toISOString();
          } else {
            item.size = 0;
          }
        } catch (e) {
          item.size = 0;
        }
      } else {
        try {
          item.childCount = fs
            .readdirSync(fullPath)
            .filter((f) => !f.startsWith('.') && !IGNORED_DIRS.has(f)).length;
        } catch (e) {
          item.childCount = 0;
        }
      }

      items.push(item);
    }

    items.sort((a, b) => {
      if (a.isDirectory && !b.isDirectory) return -1;
      if (!a.isDirectory && b.isDirectory) return 1;
      return a.name.localeCompare(b.name);
    });

    return {
      path: this._toBrowserRelative(dirPath),
      items,
      workspaceRoot: this.workspaceRoot,
      browserRoot: this.browserRoot,
    };
  }

  readBrowserFile(inputPath) {
    const filePath = this._resolveBrowserPath(inputPath);

    if (!fs.existsSync(filePath)) {
      throw new Error(`File not found: ${inputPath}`);
    }

    const stat = fs.statSync(filePath);
    if (stat.isDirectory()) {
      throw new Error(`Path is a directory: ${inputPath}`);
    }

    if (stat.size > 1024 * 1024) {
      throw new Error('File too large (>1MB)');
    }

    const content = fs.readFileSync(filePath, 'utf-8');
    const ext = path.extname(filePath).toLowerCase();
    const lines = content.split('\n');

    return {
      path: this._toBrowserRelative(filePath),
      name: path.basename(filePath),
      content,
      language: LANGUAGE_MAP[ext] || 'text',
      lineCount: lines.length,
      size: stat.size,
      modified: stat.mtime.toISOString(),
    };
  }

  searchBrowserFiles(query, inputPath = '.') {
    const results = [];
    const searchDir = this._resolveBrowserPath(inputPath);
    const q = query.toLowerCase();

    const walk = (dir, depth = 0) => {
      if (depth > 8 || results.length >= 50) return;

      try {
        const entries = fs.readdirSync(dir, { withFileTypes: true });
        for (const entry of entries) {
          if (entry.name.startsWith('.')) continue;
          if (IGNORED_DIRS.has(entry.name)) continue;
          if (results.length >= 50) break;

          const fullPath = path.join(dir, entry.name);
          const browserPath = this._toBrowserRelative(fullPath);
          const { isDirectory } = this._getBrowserEntryMeta(fullPath, entry);

          if (entry.name.toLowerCase().includes(q)) {
            results.push({
              name: entry.name,
              path: browserPath,
              isDirectory,
            });
          }

          if (isDirectory) {
            walk(fullPath, depth + 1);
          }
        }
      } catch (e) {
        // Skip unreadable directories.
      }
    };

    walk(searchDir);
    return { query, results, path: this._toBrowserRelative(searchDir) };
  }

  // List files and directories
  listDirectory(relativePath = '.') {
    const dirPath = this._safePath(relativePath);
    
    if (!fs.existsSync(dirPath)) {
      throw new Error(`Directory not found: ${relativePath}`);
    }

    const entries = fs.readdirSync(dirPath, { withFileTypes: true });
    const items = [];

    for (const entry of entries) {
      // Skip hidden and ignored dirs
      if (entry.name.startsWith('.') && entry.isDirectory()) {
        if (IGNORED_DIRS.has(entry.name)) continue;
      }
      if (IGNORED_DIRS.has(entry.name)) continue;

      const fullPath = path.join(dirPath, entry.name);
      const relPath = path.relative(this.workspaceRoot, fullPath);
      const ext = path.extname(entry.name).toLowerCase();

      const item = {
        name: entry.name,
        path: relPath,
        isDirectory: entry.isDirectory(),
        language: LANGUAGE_MAP[ext] || null,
      };

      if (!entry.isDirectory()) {
        try {
          const stat = fs.statSync(fullPath);
          item.size = stat.size;
          item.modified = stat.mtime.toISOString();
        } catch (e) {
          item.size = 0;
        }
      } else {
        // Count children
        try {
          item.childCount = fs.readdirSync(fullPath).filter(
            f => !IGNORED_DIRS.has(f)
          ).length;
        } catch (e) {
          item.childCount = 0;
        }
      }

      items.push(item);
    }

    // Sort: directories first, then files alphabetically
    items.sort((a, b) => {
      if (a.isDirectory && !b.isDirectory) return -1;
      if (!a.isDirectory && b.isDirectory) return 1;
      return a.name.localeCompare(b.name);
    });

    return {
      path: relativePath,
      items,
      workspaceRoot: this.workspaceRoot,
    };
  }

  // Read file content
  readFile(relativePath) {
    const filePath = this._safePath(relativePath);
    
    if (!fs.existsSync(filePath)) {
      throw new Error(`File not found: ${relativePath}`);
    }

    const stat = fs.statSync(filePath);
    if (stat.isDirectory()) {
      throw new Error(`Path is a directory: ${relativePath}`);
    }

    // Limit file size (1MB)
    if (stat.size > 1024 * 1024) {
      throw new Error('File too large (>1MB)');
    }

    const content = fs.readFileSync(filePath, 'utf-8');
    const ext = path.extname(filePath).toLowerCase();
    const lines = content.split('\n');

    return {
      path: relativePath,
      name: path.basename(filePath),
      content,
      language: LANGUAGE_MAP[ext] || 'text',
      lineCount: lines.length,
      size: stat.size,
      modified: stat.mtime.toISOString(),
    };
  }

  // Write/create file
  writeFile(relativePath, content) {
    const filePath = this._safePath(relativePath);
    
    // Create parent directories
    const dir = path.dirname(filePath);
    if (!fs.existsSync(dir)) {
      fs.mkdirSync(dir, { recursive: true });
    }

    const existed = fs.existsSync(filePath);
    fs.writeFileSync(filePath, content, 'utf-8');

    return {
      path: relativePath,
      name: path.basename(filePath),
      action: existed ? 'updated' : 'created',
      size: Buffer.byteLength(content, 'utf-8'),
      lineCount: content.split('\n').length,
    };
  }

  // Delete file
  deleteFile(relativePath) {
    const filePath = this._safePath(relativePath);

    if (!fs.existsSync(filePath)) {
      throw new Error(`File not found: ${relativePath}`);
    }

    const stat = fs.statSync(filePath);
    if (stat.isDirectory()) {
      fs.rmSync(filePath, { recursive: true });
    } else {
      fs.unlinkSync(filePath);
    }

    return { path: relativePath, action: 'deleted' };
  }

  // Create directory
  createDirectory(relativePath) {
    const dirPath = this._safePath(relativePath);
    fs.mkdirSync(dirPath, { recursive: true });
    return { path: relativePath, action: 'created' };
  }

  // Search files by name
  searchFiles(query, relativePath = '.') {
    const results = [];
    const searchDir = this._safePath(relativePath);
    const q = query.toLowerCase();

    const walk = (dir, depth = 0) => {
      if (depth > 8 || results.length >= 50) return;

      try {
        const entries = fs.readdirSync(dir, { withFileTypes: true });
        for (const entry of entries) {
          if (IGNORED_DIRS.has(entry.name)) continue;
          if (results.length >= 50) break;

          const fullPath = path.join(dir, entry.name);
          const relPath = path.relative(this.workspaceRoot, fullPath);

          if (entry.name.toLowerCase().includes(q)) {
            results.push({
              name: entry.name,
              path: relPath,
              isDirectory: entry.isDirectory(),
            });
          }

          if (entry.isDirectory()) {
            walk(fullPath, depth + 1);
          }
        }
      } catch (e) { /* skip unreadable dirs */ }
    };

    walk(searchDir);
    return { query, results };
  }

  // Get workspace info
  getWorkspaceInfo() {
    let fileCount = 0;
    let dirCount = 0;

    const count = (dir, depth = 0) => {
      if (depth > 3 || fileCount > 5000) return;
      try {
        const entries = fs.readdirSync(dir, { withFileTypes: true });
        for (const entry of entries) {
          if (IGNORED_DIRS.has(entry.name)) continue;
          if (entry.name.startsWith('.')) continue;
          if (fileCount > 5000) break;
          if (entry.isDirectory()) {
            dirCount++;
            count(path.join(dir, entry.name), depth + 1);
          } else {
            fileCount++;
          }
        }
      } catch (e) { /* skip */ }
    };

    count(this.workspaceRoot);

    // Detect project type
    const hasFile = (name) => fs.existsSync(path.join(this.workspaceRoot, name));
    let projectType = 'unknown';
    if (hasFile('pubspec.yaml')) projectType = 'flutter';
    else if (hasFile('package.json')) projectType = 'node';
    else if (hasFile('build.gradle') || hasFile('build.gradle.kts')) projectType = 'android';
    else if (hasFile('Cargo.toml')) projectType = 'rust';
    else if (hasFile('requirements.txt') || hasFile('setup.py')) projectType = 'python';

    return {
      root: this.workspaceRoot,
      name: path.basename(this.workspaceRoot),
      projectType,
      fileCount,
      dirCount,
    };
  }
}

module.exports = FileService;
