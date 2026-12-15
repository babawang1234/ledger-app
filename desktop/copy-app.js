// 打包前把网页文件复制到 desktop/app，供 Electron 以本地文件方式加载
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const out = path.join(__dirname, 'app');

fs.mkdirSync(out, { recursive: true });
['ledger.html', 'index.html', 'icon.svg', 'icon.png'].forEach(function(f){
  const src = path.join(root, f);
  if(fs.existsSync(src)) fs.copyFileSync(src, path.join(out, f));
});
console.log('已复制页面文件到 desktop/app');
