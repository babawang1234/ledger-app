const { app, BrowserWindow, shell, Menu } = require('electron');
const path = require('path');

function createWindow(){
  const win = new BrowserWindow({
    width: 1280,
    height: 900,
    minWidth: 960,
    minHeight: 640,
    backgroundColor: '#ffffff',
    title: '理财本',
    icon: path.join(__dirname, 'app', 'icon.png'),
    autoHideMenuBar: true,
    webPreferences: { contextIsolation: true, nodeIntegration: false, spellcheck: false }
  });
  win.loadFile(path.join(__dirname, 'app', 'ledger.html'));
  win.webContents.setWindowOpenHandler(function(info){
    if(/^https?:/i.test(info.url)) shell.openExternal(info.url);
    return { action: 'deny' };
  });
}

Menu.setApplicationMenu(null);

app.whenReady().then(function(){
  createWindow();
  app.on('activate', function(){
    if(BrowserWindow.getAllWindows().length === 0) createWindow();
  });
});

app.on('window-all-closed', function(){
  if(process.platform !== 'darwin') app.quit();
});
