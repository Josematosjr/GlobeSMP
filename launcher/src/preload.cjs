const { contextBridge, ipcRenderer } = require('electron');
const events = ['update', 'launcher', 'game', 'signed-out', 'second'];
contextBridge.exposeInMainWorld('globe', {
  call: (name, ...args) => ipcRenderer.invoke('call', name, args),
  on: (name, fn) => { if (events.includes(name)) ipcRenderer.on(name, (_e, v) => fn(v)); },
});
