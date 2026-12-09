const fs=require('fs'),p=require('path'),crypto=require('crypto');
const size=308224, off=813612576, arcSize=1891523888;
const base='a7dd7c9d685683f9e174d824ccac9df93d06999b7104091c44aa6d1ed3f499be', localized='719bca3102e8ad212f57fe583c113aac0161c2e4fba9cf44a44cb5619c387422', oldLocalized='fa6008f653d7d00ae689b70d86e52dcd3294fbacb7bd2208ccb34acb8040de5d';
const h=x=>crypto.createHash('sha256').update(x).digest('hex');
function read(f,at){const b=Buffer.alloc(size);if(fs.readSync(f,b,0,size,at)!==size)throw Error('Arquivo incompleto.');return b;}
function tab(b,k){return b.subarray(b.readUInt32BE(16+4*k),k===7?b.length:b.readUInt32BE(20+4*k));}
function val(t,i){const z=t.readUInt16BE(t.readUInt32BE(20)+i*2),a=t.readUInt32BE(t.readUInt32BE(16)+i*4);if(!a)return null;if(a+2*z+2>t.length||t.readUInt16BE(a+2*z)!==0)throw Error('Texto invalido.');return Buffer.from(t.subarray(a,a+2*z)).swap16().toString('utf16le');}
function packBank(b,delta){const out=Buffer.from(b);for(const [k,rows] of Object.entries(delta)){
const t=tab(b,+k),to=tab(out,+k),n=t.readUInt32BE(12),oi=t.readUInt32BE(16),li=t.readUInt32BE(20),align=x=>(x+15)&~15, start=align(li+2*n);to.fill(0,start);let pos=start;const pool=new Map();
for(let i=0;i<n;i++){const v=Object.hasOwn(rows,i)?rows[i]:val(t,i);if(v===null)continue;let at=pool.get(v);if(at===undefined){const data=Buffer.from(v+'\0','utf16le').swap16();at=pos;pos=align(pos+data.length);if(pos>to.length)throw Error('Limite da tabela excedido.');data.copy(to,at);pool.set(v,at);}to.writeUInt32BE(at,oi+4*i);to.writeUInt16BE(v.length,li+i*2);}
}return out;}
if(require.main===module){let f;try{
 const target=process.argv[2];if(!target||p.basename(target).toLowerCase()!=='d00.arc')throw Error('Informe o caminho de d00.arc. Consulte LEIA-ME.txt.');
 if(process.platform==='win32'){
 const cp=require('child_process').spawnSync('tasklist.exe',['/FO','CSV','/NH'],{windowsHide:true,encoding:'utf8'});
 if(cp.error||cp.status!==0)throw Error('Nao foi possivel confirmar se o jogo esta fechado.');
 if(/"Bakugan(?:Recomp[^"]*|Launcher)\.exe"/i.test(cp.stdout))throw Error('Feche o jogo e o launcher antes de aplicar.');
 }
 f=fs.openSync(target,'r+');if(fs.fstatSync(f).size!==arcSize)throw Error('Arquivo incompativel; esperado jogo americano BLUS30356.');
 const prev=read(f,off),id=h(prev);if(id===localized){console.log('O patch ja esta aplicado.');}
 else {if(id!==base&&id!==oldLocalized)throw Error('Versao nao reconhecida. Nenhum arquivo foi alterado.');
 const out=packBank(prev,JSON.parse(fs.readFileSync(p.join(__dirname,'textos-nk.json'),'utf8')));
 if(h(out)!==localized)throw Error('Falha na verificacao do patch. Nenhum arquivo foi alterado.');
 try{if(fs.writeSync(f,out,0,size,off)!==size)throw Error('Gravacao incompleta');fs.fsyncSync(f);if(h(read(f,off))!==localized)throw Error('Falha ao verificar a gravacao.');}
 catch(e){fs.writeSync(f,prev,0,size,off);fs.fsyncSync(f);throw e;}
 console.log('Patch de traducao PT-BR NK instalado. Abra o launcher e mantenha English.');
 }
}catch(e){console.error(e.message);process.exitCode=1;}finally{if(f!==undefined)fs.closeSync(f);}}
