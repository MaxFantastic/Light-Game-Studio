// BALANCE v1.4.9 reproducible standalone with all audio embedded.
const fs=require('fs'),path=require('path');
const ts=require('typescript');
const root=path.resolve(__dirname,'..');
const read=p=>fs.readFileSync(path.join(root,p),'utf8');
const scriptFiles=[];
function visit(dir){for(const child of fs.readdirSync(path.join(root,dir),{withFileTypes:true})){
  const id=dir+'/'+child.name;
  if(child.isDirectory())visit(id);else if(id.endsWith('.js'))scriptFiles.push(id);
}}
visit('js');scriptFiles.sort();
let tracks=read('js/data/tracks.js');
tracks=tracks.replace(/(["'])(assets\/music\/[^"'\n]+)\1/g,(_all,quote,src)=>{
  const bytes=fs.readFileSync(path.join(root,src));
  return `${quote}data:audio/mpeg;base64,${bytes.toString('base64')}${quote}`;
});
const modules=scriptFiles.map(id=>{
  let src=id==='js/data/tracks.js'?tracks:read(id);
  const transpiled=ts.transpileModule(src,{compilerOptions:{allowJs:true,module:ts.ModuleKind.CommonJS,target:ts.ScriptTarget.ES2022},fileName:id});
  return `${JSON.stringify(id)}:function(require,module,exports){\n${transpiled.outputText}\n}`;
});
const bundle=`(function(){\nconst modules={\n${modules.join(',\n')}\n};\nconst cache={};\nfunction load(id){if(cache[id])return cache[id].exports;const fn=modules[id];if(!fn)throw Error('Module not in bundle: '+id);const module={exports:{}};cache[id]=module;function localRequire(rel){const parts=id.split('/');parts.pop();for(const segment of rel.split('/')){if(segment==='.'||!segment)continue;if(segment==='..')parts.pop();else parts.push(segment)}return load(parts.join('/'))}fn(localRequire,module,module.exports);return module.exports;}\nload('js/main.js');\n})();`;
let html=read('index.html').replace(/<link rel="stylesheet" href="([^"]+)">/g,(_,file)=>`<style>\n${read(file)}\n</style>`);
html=html.replace('<script type="module" src="js/main.js"></script>',`<script>\n${bundle.replace(/<\/script/gi,'<\\/script')}\n</script>`);
const target=path.join(root,'artifacts/browser-compatibility/BALANCE_v1.4.9_Standalone.html');
fs.mkdirSync(path.dirname(target),{recursive:true});
fs.writeFileSync(target,html);
console.log('Internal browser regression fixture: ',(fs.statSync(target).size/1024/1024).toFixed(2),'MB; modules:',scriptFiles.length);
