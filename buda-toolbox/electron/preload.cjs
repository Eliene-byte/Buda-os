const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('budaBridge', {
  isDesktopWindows: process.platform === 'win32',
  invokeAction: (actionId) => ipcRenderer.invoke('buda:invokeAction', actionId),
});
