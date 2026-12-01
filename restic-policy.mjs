// Audit one deterministic pack partition per active day, per repository. Routine
// count does not multiply the audit; missed days do not skip any partitions.
export const RESTIC_CHECK_PARTITIONS=30;
export const RESTIC_CHECK_INTERVAL_MS=86400000;
export function needsFullCheck(record,repositoryId,now=new Date()){
 const at=Date.parse(record?.last_successful_check_at);
 return record?.status!=='success'||record?.repository_id!==repositoryId||!Number.isFinite(at)||!Number.isFinite(+now)||at>+now+60000||(record.check_mode==='partial'&&(!Number.isInteger(record.subset)||record.subset<1||record.subset>RESTIC_CHECK_PARTITIONS));
}
export function resticCheckPlan(record,repositoryId,now=new Date()){
 if(needsFullCheck(record,repositoryId,now))return {mode:'full',args:['check','--read-data']};
 if(new Date(record.last_successful_check_at).toISOString().slice(0,10)===now.toISOString().slice(0,10))return null;
 const subset=record.check_mode==='partial'?record.subset%RESTIC_CHECK_PARTITIONS+1:1;
 return {mode:'partial',subset,partitions:RESTIC_CHECK_PARTITIONS,args:['check','--read-data-subset='+subset+'/'+RESTIC_CHECK_PARTITIONS]};
}
