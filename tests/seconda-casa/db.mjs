import { PGlite } from "@electric-sql/pglite";
import { readFileSync } from "node:fs";
export const read = path => readFileSync(new URL(path, import.meta.url), "utf8");
export const db = new PGlite();
for (const sql of ["schema-test.sql","../../supabase/migrations/20260821174500_finalize_stripe_payment.sql","../../supabase/migrations/20261220221916_faberio_second_home.sql"]) {
  try { await db.exec(read(sql)) } catch(e) { console.error(sql, e.message, e.position, e.where);process.exit(1) }
}
export const uuid = n => "00000000-0000-4000-8000-"+String(n).padStart(12,"0");
export async function as(id) {
  await db.exec("reset role");
  await db.query("select set_config('request.jwt.claim.sub',$1,false)", [id>0 ? uuid(id) : ""]);
  if(id!==null) await db.exec(id>0 ? 'set role authenticated':'set role anon');
}
export async function rows(q, params=[]) {return (await db.query(q,params)).rows}
export async function rpc(name, data={}) {
  if(!['get_second_home_details','create_second_home_request','get_accepted_job_contacts'].includes(name))throw Error(name);
  const argNames=Object.keys(data).map((k,i)=>k+' => $'+(i+1)).join(',');
  const result=await rows('select * from public.'+name+'('+argNames+')',Object.values(data));
  return JSON.parse(JSON.stringify(name==='create_second_home_request'?result[0][name]:result));
}
await db.exec(`
insert into profiles(id,role,pro_status,full_name,phone,address) values
 ('${uuid(1)}','cliente','none','Cliente demo','0000000000','Residenza demo 71'),
 ('${uuid(2)}','cliente','none','Altro cliente',null,null),
 ('${uuid(3)}','pro','approved','Professionista scelto',null,null),
 ('${uuid(4)}','pro','approved','Professionista alternativo',null,null),
 ('${uuid(5)}','pro','pending','In attesa',null,null),
 ('${uuid(6)}','pro','approved','Altra categoria',null,null),
 ('${uuid(7)}','pro','approved','Incassi disattivati',null,null),
 ('${uuid(8)}','admin','none','Amministratore',null,null);
insert into pro_profiles values
 ('${uuid(3)}','{Elettricista}',true), ('${uuid(4)}','{Elettricista}',true),
 ('${uuid(5)}','{Elettricista}',true), ('${uuid(6)}','{Idraulico}',true),
 ('${uuid(7)}','{Elettricista}',false);
`);
