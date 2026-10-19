const { contextBridge, ipcRenderer } = require('electron');

// Safe bridge: the Rails pages can only call these functions, nothing else.
contextBridge.exposeInMainWorld('desktop', {
  isDesktop: true,
  // opts (optional): { silent: true/false }  -> if omitted, the saved menu setting is used
  printInvoice: (opts) => ipcRenderer.invoke('print-invoice', opts || {}),
  saveInvoicePdf: (name) => ipcRenderer.invoke('save-invoice-pdf', name || 'invoice'),
  getPrintSettings: () => ipcRenderer.invoke('get-print-settings'),
});