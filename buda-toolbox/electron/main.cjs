// ============================================================================
// BudaToolBox Desktop — Electron Main Process (Hardened Zero-Trust IPC)
// Segurança Própria: nodeIntegration=false, contextIsolation=true, sandbox=true
// Nenhuma string arbitrária vinda da UI é passada ao shell; apenas IDs auditados!
// ============================================================================

const { app, BrowserWindow, ipcMain } = require('electron');
const path = require('path');
const { execFile } = require('child_process');

const SCRIPTS_ROOT = path.resolve(__dirname, '..', '..', 'iso-builder');

const ALLOWLISTED_ACTIONS = {
  'sentinel:status': {
    script: path.join(SCRIPTS_ROOT, 'security', 'BudaShield-Sentinel.ps1'),
    args: ['-Status', '-JsonOutput'],
  },
  'sentinel:verify-hashes': {
    script: path.join(SCRIPTS_ROOT, 'security', 'BudaShield-Sentinel.ps1'),
    args: ['-VerifyIntegrity'],
  },
  'sentinel:killswitch-on': {
    script: path.join(SCRIPTS_ROOT, 'security', 'BudaShield-Sentinel.ps1'),
    args: ['-EnableKillSwitch'],
  },
  'sentinel:killswitch-off': {
    script: path.join(SCRIPTS_ROOT, 'security', 'BudaShield-Sentinel.ps1'),
    args: ['-DisableKillSwitch'],
  },
  'sentinel:usb-lock': {
    script: path.join(SCRIPTS_ROOT, 'security', 'BudaShield-Sentinel.ps1'),
    args: ['-LockUSB'],
  },
  'sentinel:usb-unlock': {
    script: path.join(SCRIPTS_ROOT, 'security', 'BudaShield-Sentinel.ps1'),
    args: ['-UnlockUSB'],
  },
  'playbook:apply-performance': {
    script: path.join(SCRIPTS_ROOT, 'modules', '02-Performance-Nirvana.ps1'),
    args: ['-Online'],
  },
  'playbook:apply-fortress': {
    script: path.join(SCRIPTS_ROOT, 'modules', '03-BudaShield-Fortress.ps1'),
    args: ['-Online'],
  },
  'gpu:deeptune': {
    script: path.join(SCRIPTS_ROOT, 'modules', '05-GPU-Hardware-DeepTune.ps1'),
    args: [],
  },
  'browser:harden': {
    script: path.join(SCRIPTS_ROOT, 'modules', '06-Browser-System-Cleaner.ps1'),
    args: [],
  },
  'apps:runtimes': {
    script: path.join(SCRIPTS_ROOT, 'modules', '07-App-Runtimes-Installer.ps1'),
    args: [],
  },
  'revert:timer': {
    script: path.join(SCRIPTS_ROOT, 'reverts', 'Revert-Timer-05ms.ps1'),
    args: [],
  },
  'revert:firewall-standard': {
    script: path.join(SCRIPTS_ROOT, 'reverts', 'Revert-Firewall-Outbound.ps1'),
    args: [],
  },
};

function createWindow() {
  const win = new BrowserWindow({
    width: 1380,
    height: 880,
    minWidth: 1080,
    minHeight: 700,
    backgroundColor: '#07090e',
    autoHideMenuBar: true,
    title: 'BudaOS 10 Nirvana — BudaToolBox & BudaShield Zero-Trust Studio',
    webPreferences: {
      preload: path.join(__dirname, 'preload.cjs'),
      nodeIntegration: false,
      contextIsolation: true,
      sandbox: true,
      webSecurity: true,
    },
  });

  const devUrl = process.env.VITE_DEV_SERVER_URL;
  if (devUrl) {
    win.loadURL(devUrl);
  } else {
    win.loadFile(path.join(__dirname, '..', 'dist', 'index.html'));
  }
}

ipcMain.handle('buda:invokeAction', async (_event, actionId) => {
  if (process.platform !== 'win32') {
    return {
      ok: false,
      simulated: true,
      message: 'Execução nativa PowerShell disponível quando rodando em Windows 10 x64.',
    };
  }
  const entry = ALLOWLISTED_ACTIONS[actionId];
  if (!entry) {
    return { ok: false, message: `Ação bloqueada pela política Zero-Trust IPC: ${actionId}` };
  }

  return new Promise((resolve) => {
    execFile(
      'powershell.exe',
      ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', entry.script, ...entry.args],
      { windowsHide: true, timeout: 120000 },
      (error, stdout, stderr) => {
        resolve({
          ok: !error,
          stdout: (stdout || '').trim(),
          stderr: (stderr || '').trim(),
        });
      }
    );
  });
});

app.whenReady().then(createWindow);
app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});
