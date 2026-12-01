// Scale regression for the user's ~258k-file catalog; no real user data.
import assert from 'node:assert/strict';
import {mkdtemp,rm,stat} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {createUsnCache} from '../usn-cache.mjs';
const root=await mkdtemp(path.join(tmpdir(),'usn-scale-'));
try {
 const count=258000,volume_id='\\\\?\\Volume{12345678-1234-1234-1234-123456789abc}\\';
 const journal={volume_id,serial:'1234567890',journal_id:'1234567890123456789',first_usn:'0',next_usn:'1234567890123456',lowest_valid_usn:'0'};
 const snapshot={device:'\\\\?\\GLOBALROOT\\Device\\HarddiskVolumeShadowCopy1',volume:'C:\\',usn:journal};
 const files=Array.from({length:count},(_,i)=>({absolute:snapshot.device+'\\source\\file'+i,path:'Projetos/Manuais e procedimentos/'+('pasta-de-documentos/').repeat(7)+'arquivo-'+i+'.pdf',size:3n,mtime:1700000000000000000n}));
 const stamp=['1234567890','1234567890123456789','123456789012345','3','133444736000000000','132000000000000000'];
 const opts={files,snapshots:[snapshot],scopeKey:'scale',device:'test',encryption:{dataKey:Buffer.alloc(32,7)},cacheFile:path.join(root,'cache.bde'),platform:'win32',readStamps:async()=>new Map(files.map((_,i)=>[i,stamp])),confirmJournals:async()=>new Map([[volume_id,journal]])};
 const hash='a'.repeat(64),cache=await createUsnCache(opts);
 for(const file of files)cache.remember(file,hash);
 await cache.save();assert.notEqual(cache.stats.reason,'cache-write-failed');
 const bytes=(await stat(opts.cacheFile)).size;assert.ok(bytes>128*1024*1024,'Fixture must exercise the old 128 MiB limit.');
 const loaded=await createUsnCache(opts);assert.equal(loaded.get(files[0]),hash);assert.equal(loaded.get(files.at(-1)),hash);
 console.log(JSON.stringify({files:count,encrypted_cache_bytes:bytes,reload_and_reuse:true}));
}finally{await rm(root,{recursive:true,force:true})}
