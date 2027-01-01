const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const ctx=vm.createContext({});
vm.runInContext(fs.readFileSync(__dirname+'/Noori.gs','utf8'),ctx);
const row=(day,count,name='A')=>({dimensionValues:['C20261201',name,day].map(value=>({value})),metricValues:[{value:count}]});
const result=ctx.nooriRows({rows:[row('0007','4'),row('0000','10'),row('0001','0'),row('0000','3','=1+1')]});
assert.deepEqual(Array.from(result[0]),['20261201','A',10,0,0,4,0.4,'','']);
assert.equal(result[1][1],"'=1+1");
assert.throws(()=>ctx.nooriRows({rowCount:3,rows:[]}));
assert.throws(()=>ctx.nooriRows({rows:[row('7',1)]}));
assert.throws(()=>ctx.nooriRows({metadata:{subjectToThresholding:true}}));
assert.throws(()=>ctx.nooriRows({rows:[row('0',2),row('1',3)]}));
console.log('Noori cohort checks passed');
const header=vm.runInContext('playHeaders',ctx);
const play=(...rows)=>ctx.nooriPlayRows([header,...rows]);
const sample=['2026-12-01','2026-12-28','BD-01',100,15];
const variant=(...parts)=>[...sample.slice(0,2),...parts];
const ranking=play(sample,variant('FR-01',200,18),variant('ID-01',0,0));
assert.equal(ranking[0][2],'FR-01');
assert.equal(ranking[1][5],0.15);
assert.equal(ranking[2][5],'');
for(const bad of [sample,variant('fake',2,3),variant('unknown','',0),
  variant('=1+1',2,1),['2026-12-02',sample[1],'B',3,1],
  ['2026-02-30',sample[1],'C',2,1]]) assert.throws(()=>play(sample,bad));
assert.throws(()=>play());
console.log('Play acquisition checks passed');
