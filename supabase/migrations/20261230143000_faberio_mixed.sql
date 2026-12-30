alter table faberio_access.service_prices add column formula integer default 12 not null,add column extra integer default 0 not null,add column hourly numeric default 0 not null;
insert into faberio_access.service_prices(code,total,trade,formula,extra,hourly) values
('iv0',99,'Elettricista',29,0,59),
('mv1',99,'Elettricista',20,0,0),
('mv2',99,'Elettricista',20,0,0),
('mv3',119,'Elettricista',20,0,0),
('mv4',129,'Elettricista',20,0,0),
('mv5',99,'Elettricista',20,0,0),
('mv6',119,'Elettricista',20,0,0),
('mv7',149,'Elettricista',20,0,0),
('mv8',119,'Elettricista',20,0,0),
('mv9',129,'Elettricista',20,0,0),
('iv10',199,'Elettricista',12,0,0),
('iv11',99,'Elettricista',29,0,59),
('mv12',119,'Elettricista',20,0,0),
('iv13',99,'Elettricista',29,0,59),
('mv14',119,'Fabbro',20,0,0),
('mv15',99,'Elettricista',20,0,0),
('mv16',119,'Elettricista',20,0,0),
('mv17',109,'Elettricista',20,0,0),
('mv18',129,'Elettricista',20,0,0),
('iv19',149,'Elettricista',12,0,0),
('mv20',119,'Elettricista',20,0,0),
('iv21',199,'Elettricista',12,0,0),
('iv22',99,'Idraulico',29,0,59),
('mv23',99,'Idraulico',20,0,0),
('mv24',99,'Idraulico',20,0,0),
('mv25',99,'Idraulico',20,0,0),
('mv26',119,'Idraulico',20,0,0),
('mv27',119,'Idraulico',20,0,0),
('mv28',99,'Idraulico',20,0,0),
('mv29',119,'Idraulico',20,0,0),
('mv30',129,'Idraulico',20,0,0),
('iv31',149,'Idraulico',12,0,0),
('iv32',199,'Idraulico',12,0,0),
('mv33',109,'Climatizzazione',20,0,0),
('mv34',149,'Climatizzazione',20,0,0),
('mv35',179,'Climatizzazione',20,0,0),
('mv36',129,'Idraulico',20,0,0),
('iv37',179,'Idraulico',12,0,0),
('mv38',99,'Idraulico',20,0,0),
('mv39',119,'Idraulico',20,0,0),
('mv40',129,'Idraulico',20,0,0),
('iv41',159,'Climatizzazione',12,0,0),
('iv42',449,'Climatizzazione',12,0,0),
('iv43',749,'Climatizzazione',12,0,0),
('mv44',129,'Elettricista',20,0,0),
('mv45',99,'Elettricista',20,0,0),
('mv46',119,'Elettricista',20,0,0),
('mv47',129,'Elettricista',20,0,0),
('mv48',149,'Elettricista',20,0,0),
('iv49',199,'Elettricista',12,0,0),
('iv50',179,'Elettricista',12,0,0),
('mv51',119,'Elettricista',20,0,0),
('mv52',129,'Elettricista',20,0,0),
('mv53',149,'Elettricista',20,0,0),
('iv54',249,'Elettricista',12,0,0),
('iv55',99,'Fabbro',29,0,59),
('mv56',119,'Fabbro',20,0,0),
('iv57',129,'Fabbro',12,0,0),
('mv58',99,'Fabbro',20,0,0),
('mv59',119,'Falegname',20,0,0),
('mv60',99,'Falegname',20,0,0),
('mv61',119,'Falegname',20,0,0),
('mv62',99,'Falegname',20,0,0),
('iv63',149,'Cartongessista',12,0,0),
('iv64',199,'Pittore',12,0,0),
('iv65',149,'Edilizia',12,0,0),
('iv66',99,'Elettrodomestici',29,0,59),
('iv67',99,'Elettrodomestici',29,0,59),
('iv68',99,'Elettrodomestici',29,0,59),
('iv69',99,'Elettrodomestici',29,0,59),
('mv70',109,'Elettrodomestici',20,0,0),
('mv71',119,'Elettricista',20,0,0),
('mv72',99,'Elettrodomestici',20,0,0),
('mv73',119,'Giardiniere',20,0,0),
('mv74',129,'Giardiniere',20,0,0),
('iv75',149,'Giardiniere',12,0,0),
('mv76',129,'Pulizie',20,0,0),
('hv77',99,'',20,0,0),
('hv78',119,'',20,0,0),
('hv79',99,'',20,0,0),
('hv80',109,'',20,0,0),
('hv81',149,'',20,0,0),
('hv82',159,'',12,0,0),
('hv83',109,'',20,0,0),
('hv84',119,'',20,0,0),
('hv85',99,'',20,0,0),
('hv86',119,'',20,0,0),
('hv87',149,'',12,0,0),
('iv88',99,'Pittore',29,0,59),
('iv89',0,'Pittore',12,0,0),
('iv90',0,'Pittore',12,0,0),
('iu0',99,'',29,0,59),
('iu1',119,'',35,0,69),
('iu2',149,'',39,0,79),
('iv0_0_1',158,'Elettricista',29,1,59),
('iv0_0_2',217,'Elettricista',29,2,59),
('iv0_0_3',276,'Elettricista',29,3,59),
('iv0_0_4',335,'Elettricista',29,4,59),
('iv0_0_5',394,'Elettricista',29,5,59),
('iv0_0_6',453,'Elettricista',29,6,59),
('iv0_0_7',512,'Elettricista',29,7,59),
('iv0_1_0',119,'Elettricista',35,0,69),
('iv0_1_1',188,'Elettricista',35,1,69),
('iv0_1_2',257,'Elettricista',35,2,69),
('iv0_1_3',326,'Elettricista',35,3,69),
('iv0_1_4',395,'Elettricista',35,4,69),
('iv0_1_5',464,'Elettricista',35,5,69),
('iv0_1_6',533,'Elettricista',35,6,69),
('iv0_1_7',602,'Elettricista',35,7,69),
('iv0_2_0',149,'Elettricista',39,0,79),
('iv0_2_1',228,'Elettricista',39,1,79),
('iv0_2_2',307,'Elettricista',39,2,79),
('iv0_2_3',386,'Elettricista',39,3,79),
('iv0_2_4',465,'Elettricista',39,4,79),
('iv0_2_5',544,'Elettricista',39,5,79),
('iv0_2_6',623,'Elettricista',39,6,79),
('iv0_2_7',702,'Elettricista',39,7,79),
('iv11_0_1',158,'Elettricista',29,1,59),
('iv11_0_2',217,'Elettricista',29,2,59),
('iv11_0_3',276,'Elettricista',29,3,59),
('iv11_0_4',335,'Elettricista',29,4,59),
('iv11_0_5',394,'Elettricista',29,5,59),
('iv11_0_6',453,'Elettricista',29,6,59),
('iv11_0_7',512,'Elettricista',29,7,59),
('iv11_1_0',119,'Elettricista',35,0,69),
('iv11_1_1',188,'Elettricista',35,1,69),
('iv11_1_2',257,'Elettricista',35,2,69),
('iv11_1_3',326,'Elettricista',35,3,69),
('iv11_1_4',395,'Elettricista',35,4,69),
('iv11_1_5',464,'Elettricista',35,5,69),
('iv11_1_6',533,'Elettricista',35,6,69),
('iv11_1_7',602,'Elettricista',35,7,69),
('iv11_2_0',149,'Elettricista',39,0,79),
('iv11_2_1',228,'Elettricista',39,1,79),
('iv11_2_2',307,'Elettricista',39,2,79),
('iv11_2_3',386,'Elettricista',39,3,79),
('iv11_2_4',465,'Elettricista',39,4,79),
('iv11_2_5',544,'Elettricista',39,5,79),
('iv11_2_6',623,'Elettricista',39,6,79),
('iv11_2_7',702,'Elettricista',39,7,79),
('iv13_0_1',158,'Elettricista',29,1,59),
('iv13_0_2',217,'Elettricista',29,2,59),
('iv13_0_3',276,'Elettricista',29,3,59),
('iv13_0_4',335,'Elettricista',29,4,59),
('iv13_0_5',394,'Elettricista',29,5,59),
('iv13_0_6',453,'Elettricista',29,6,59),
('iv13_0_7',512,'Elettricista',29,7,59),
('iv13_1_0',119,'Elettricista',35,0,69),
('iv13_1_1',188,'Elettricista',35,1,69),
('iv13_1_2',257,'Elettricista',35,2,69),
('iv13_1_3',326,'Elettricista',35,3,69),
('iv13_1_4',395,'Elettricista',35,4,69),
('iv13_1_5',464,'Elettricista',35,5,69),
('iv13_1_6',533,'Elettricista',35,6,69),
('iv13_1_7',602,'Elettricista',35,7,69),
('iv13_2_0',149,'Elettricista',39,0,79),
('iv13_2_1',228,'Elettricista',39,1,79),
('iv13_2_2',307,'Elettricista',39,2,79),
('iv13_2_3',386,'Elettricista',39,3,79),
('iv13_2_4',465,'Elettricista',39,4,79),
('iv13_2_5',544,'Elettricista',39,5,79),
('iv13_2_6',623,'Elettricista',39,6,79),
('iv13_2_7',702,'Elettricista',39,7,79),
('iv22_0_1',158,'Idraulico',29,1,59),
('iv22_0_2',217,'Idraulico',29,2,59),
('iv22_0_3',276,'Idraulico',29,3,59),
('iv22_0_4',335,'Idraulico',29,4,59),
('iv22_0_5',394,'Idraulico',29,5,59),
('iv22_0_6',453,'Idraulico',29,6,59),
('iv22_0_7',512,'Idraulico',29,7,59),
('iv22_1_0',119,'Idraulico',35,0,69),
('iv22_1_1',188,'Idraulico',35,1,69),
('iv22_1_2',257,'Idraulico',35,2,69),
('iv22_1_3',326,'Idraulico',35,3,69),
('iv22_1_4',395,'Idraulico',35,4,69),
('iv22_1_5',464,'Idraulico',35,5,69),
('iv22_1_6',533,'Idraulico',35,6,69),
('iv22_1_7',602,'Idraulico',35,7,69),
('iv22_2_0',149,'Idraulico',39,0,79),
('iv22_2_1',228,'Idraulico',39,1,79),
('iv22_2_2',307,'Idraulico',39,2,79),
('iv22_2_3',386,'Idraulico',39,3,79),
('iv22_2_4',465,'Idraulico',39,4,79),
('iv22_2_5',544,'Idraulico',39,5,79),
('iv22_2_6',623,'Idraulico',39,6,79),
('iv22_2_7',702,'Idraulico',39,7,79),
('iv55_0_1',158,'Fabbro',29,1,59),
('iv55_0_2',217,'Fabbro',29,2,59),
('iv55_0_3',276,'Fabbro',29,3,59),
('iv55_0_4',335,'Fabbro',29,4,59),
('iv55_0_5',394,'Fabbro',29,5,59),
('iv55_0_6',453,'Fabbro',29,6,59),
('iv55_0_7',512,'Fabbro',29,7,59),
('iv55_1_0',119,'Fabbro',35,0,69),
('iv55_1_1',188,'Fabbro',35,1,69),
('iv55_1_2',257,'Fabbro',35,2,69),
('iv55_1_3',326,'Fabbro',35,3,69),
('iv55_1_4',395,'Fabbro',35,4,69),
('iv55_1_5',464,'Fabbro',35,5,69),
('iv55_1_6',533,'Fabbro',35,6,69),
('iv55_1_7',602,'Fabbro',35,7,69),
('iv55_2_0',149,'Fabbro',39,0,79),
('iv55_2_1',228,'Fabbro',39,1,79),
('iv55_2_2',307,'Fabbro',39,2,79),
('iv55_2_3',386,'Fabbro',39,3,79),
('iv55_2_4',465,'Fabbro',39,4,79),
('iv55_2_5',544,'Fabbro',39,5,79),
('iv55_2_6',623,'Fabbro',39,6,79),
('iv55_2_7',702,'Fabbro',39,7,79),
('iv66_0_1',158,'Elettrodomestici',29,1,59),
('iv66_0_2',217,'Elettrodomestici',29,2,59),
('iv66_0_3',276,'Elettrodomestici',29,3,59),
('iv66_0_4',335,'Elettrodomestici',29,4,59),
('iv66_0_5',394,'Elettrodomestici',29,5,59),
('iv66_0_6',453,'Elettrodomestici',29,6,59),
('iv66_0_7',512,'Elettrodomestici',29,7,59),
('iv66_1_0',119,'Elettrodomestici',35,0,69),
('iv66_1_1',188,'Elettrodomestici',35,1,69),
('iv66_1_2',257,'Elettrodomestici',35,2,69),
('iv66_1_3',326,'Elettrodomestici',35,3,69),
('iv66_1_4',395,'Elettrodomestici',35,4,69),
('iv66_1_5',464,'Elettrodomestici',35,5,69),
('iv66_1_6',533,'Elettrodomestici',35,6,69),
('iv66_1_7',602,'Elettrodomestici',35,7,69),
('iv66_2_0',149,'Elettrodomestici',39,0,79),
('iv66_2_1',228,'Elettrodomestici',39,1,79),
('iv66_2_2',307,'Elettrodomestici',39,2,79),
('iv66_2_3',386,'Elettrodomestici',39,3,79),
('iv66_2_4',465,'Elettrodomestici',39,4,79),
('iv66_2_5',544,'Elettrodomestici',39,5,79),
('iv66_2_6',623,'Elettrodomestici',39,6,79),
('iv66_2_7',702,'Elettrodomestici',39,7,79),
('iv67_0_1',158,'Elettrodomestici',29,1,59),
('iv67_0_2',217,'Elettrodomestici',29,2,59),
('iv67_0_3',276,'Elettrodomestici',29,3,59),
('iv67_0_4',335,'Elettrodomestici',29,4,59),
('iv67_0_5',394,'Elettrodomestici',29,5,59),
('iv67_0_6',453,'Elettrodomestici',29,6,59),
('iv67_0_7',512,'Elettrodomestici',29,7,59),
('iv67_1_0',119,'Elettrodomestici',35,0,69),
('iv67_1_1',188,'Elettrodomestici',35,1,69),
('iv67_1_2',257,'Elettrodomestici',35,2,69),
('iv67_1_3',326,'Elettrodomestici',35,3,69),
('iv67_1_4',395,'Elettrodomestici',35,4,69),
('iv67_1_5',464,'Elettrodomestici',35,5,69),
('iv67_1_6',533,'Elettrodomestici',35,6,69),
('iv67_1_7',602,'Elettrodomestici',35,7,69),
('iv67_2_0',149,'Elettrodomestici',39,0,79),
('iv67_2_1',228,'Elettrodomestici',39,1,79),
('iv67_2_2',307,'Elettrodomestici',39,2,79),
('iv67_2_3',386,'Elettrodomestici',39,3,79),
('iv67_2_4',465,'Elettrodomestici',39,4,79),
('iv67_2_5',544,'Elettrodomestici',39,5,79),
('iv67_2_6',623,'Elettrodomestici',39,6,79),
('iv67_2_7',702,'Elettrodomestici',39,7,79),
('iv68_0_1',158,'Elettrodomestici',29,1,59),
('iv68_0_2',217,'Elettrodomestici',29,2,59),
('iv68_0_3',276,'Elettrodomestici',29,3,59),
('iv68_0_4',335,'Elettrodomestici',29,4,59),
('iv68_0_5',394,'Elettrodomestici',29,5,59),
('iv68_0_6',453,'Elettrodomestici',29,6,59),
('iv68_0_7',512,'Elettrodomestici',29,7,59),
('iv68_1_0',119,'Elettrodomestici',35,0,69),
('iv68_1_1',188,'Elettrodomestici',35,1,69),
('iv68_1_2',257,'Elettrodomestici',35,2,69),
('iv68_1_3',326,'Elettrodomestici',35,3,69),
('iv68_1_4',395,'Elettrodomestici',35,4,69),
('iv68_1_5',464,'Elettrodomestici',35,5,69),
('iv68_1_6',533,'Elettrodomestici',35,6,69),
('iv68_1_7',602,'Elettrodomestici',35,7,69),
('iv68_2_0',149,'Elettrodomestici',39,0,79),
('iv68_2_1',228,'Elettrodomestici',39,1,79),
('iv68_2_2',307,'Elettrodomestici',39,2,79),
('iv68_2_3',386,'Elettrodomestici',39,3,79),
('iv68_2_4',465,'Elettrodomestici',39,4,79),
('iv68_2_5',544,'Elettrodomestici',39,5,79),
('iv68_2_6',623,'Elettrodomestici',39,6,79),
('iv68_2_7',702,'Elettrodomestici',39,7,79),
('iv69_0_1',158,'Elettrodomestici',29,1,59),
('iv69_0_2',217,'Elettrodomestici',29,2,59),
('iv69_0_3',276,'Elettrodomestici',29,3,59),
('iv69_0_4',335,'Elettrodomestici',29,4,59),
('iv69_0_5',394,'Elettrodomestici',29,5,59),
('iv69_0_6',453,'Elettrodomestici',29,6,59),
('iv69_0_7',512,'Elettrodomestici',29,7,59),
('iv69_1_0',119,'Elettrodomestici',35,0,69),
('iv69_1_1',188,'Elettrodomestici',35,1,69),
('iv69_1_2',257,'Elettrodomestici',35,2,69),
('iv69_1_3',326,'Elettrodomestici',35,3,69),
('iv69_1_4',395,'Elettrodomestici',35,4,69),
('iv69_1_5',464,'Elettrodomestici',35,5,69),
('iv69_1_6',533,'Elettrodomestici',35,6,69),
('iv69_1_7',602,'Elettrodomestici',35,7,69),
('iv69_2_0',149,'Elettrodomestici',39,0,79),
('iv69_2_1',228,'Elettrodomestici',39,1,79),
('iv69_2_2',307,'Elettrodomestici',39,2,79),
('iv69_2_3',386,'Elettrodomestici',39,3,79),
('iv69_2_4',465,'Elettrodomestici',39,4,79),
('iv69_2_5',544,'Elettrodomestici',39,5,79),
('iv69_2_6',623,'Elettrodomestici',39,6,79),
('iv69_2_7',702,'Elettrodomestici',39,7,79),
('iv88_0_1',158,'Pittore',29,1,59),
('iv88_0_2',217,'Pittore',29,2,59),
('iv88_0_3',276,'Pittore',29,3,59),
('iv88_0_4',335,'Pittore',29,4,59),
('iv88_0_5',394,'Pittore',29,5,59),
('iv88_0_6',453,'Pittore',29,6,59),
('iv88_0_7',512,'Pittore',29,7,59),
('iv88_1_0',119,'Pittore',35,0,69),
('iv88_1_1',188,'Pittore',35,1,69),
('iv88_1_2',257,'Pittore',35,2,69),
('iv88_1_3',326,'Pittore',35,3,69),
('iv88_1_4',395,'Pittore',35,4,69),
('iv88_1_5',464,'Pittore',35,5,69),
('iv88_1_6',533,'Pittore',35,6,69),
('iv88_1_7',602,'Pittore',35,7,69),
('iv88_2_0',149,'Pittore',39,0,79),
('iv88_2_1',228,'Pittore',39,1,79),
('iv88_2_2',307,'Pittore',39,2,79),
('iv88_2_3',386,'Pittore',39,3,79),
('iv88_2_4',465,'Pittore',39,4,79),
('iv88_2_5',544,'Pittore',39,5,79),
('iv88_2_6',623,'Pittore',39,6,79),
('iv88_2_7',702,'Pittore',39,7,79),
('iu0_0_1',158,'',29,1,59),
('iu0_0_2',217,'',29,2,59),
('iu0_0_3',276,'',29,3,59),
('iu0_0_4',335,'',29,4,59),
('iu0_0_5',394,'',29,5,59),
('iu0_0_6',453,'',29,6,59),
('iu0_0_7',512,'',29,7,59),
('iu1_1_1',188,'',35,1,69),
('iu1_1_2',257,'',35,2,69),
('iu1_1_3',326,'',35,3,69),
('iu1_1_4',395,'',35,4,69),
('iu1_1_5',464,'',35,5,69),
('iu1_1_6',533,'',35,6,69),
('iu1_1_7',602,'',35,7,69),
('iu2_2_1',228,'',39,1,79),
('iu2_2_2',307,'',39,2,79),
('iu2_2_3',386,'',39,3,79),
('iu2_2_4',465,'',39,4,79),
('iu2_2_5',544,'',39,5,79),
('iu2_2_6',623,'',39,6,79),
('iu2_2_7',702,'',39,7,79);
CREATE OR REPLACE FUNCTION public.create_second_home_request(p_category text, p_description text, p_municipality text, p_postal_code text, p_urgent boolean, p_presence text, p_available_on date, p_available_from time without time zone, p_available_to time without time zone, p_holder text, p_deadline date, p_photos boolean, p_property_address text, p_contact_name text, p_contact_phone text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  actor uuid := auth.uid();
  rid uuid;
  local_now timestamp := statement_timestamp() at time zone 'Europe/Rome';
  listing text := concat_ws(' ',p_municipality,p_description);
begin
  if actor is null then raise insufficient_privilege; end if;
  if p_category is null or p_category not in
      ('Elettricista','Idraulico','Fabbro','Falegname','Cartongessista','Giardiniere','Edilizia','Pittore','Elettrodomestici','Climatizzazione','Pulizie')
    or coalesce(length(btrim(p_description)),0) not between 1 and 3000
    or coalesce(length(btrim(p_municipality)),0) not between 1 and 100
    or (p_postal_code is not null and p_postal_code !~ '^[0-9]{5}$') then
    raise exception 'Verifica categoria, descrizione, Comune e CAP.';
  end if;
  if listing ~* '(@|https?:|www[.]|([0-9][[:space:]()+./-]*){7,}|\m(via|piazza|viale|vicolo|largo|contrada|corso|piazzale)[[:space:]]+[^[:space:]]+|\m(pin|codice|cassettina|keybox|password)\M)'
    or (length(btrim(p_property_address)) >= 4 and strpos(lower(listing),lower(btrim(p_property_address))) > 0)
    or (p_contact_name is not null and length(btrim(p_contact_name)) >= 3
        and strpos(lower(listing),lower(btrim(p_contact_name))) > 0) then
    raise exception 'Rimuovi dati di accesso, indirizzi e recapiti dai campi visibili.';
  end if;
  if concat_ws(' ',p_property_address,p_contact_name) ~* '\m(pin|codice|password|keybox|cassettina)\M' then
    raise exception 'Rimuovi le istruzioni per le chiavi e i codici di accesso.';
  end if;
  if p_available_on < local_now::date or p_deadline < local_now::date
    or (p_available_on = local_now::date and p_available_to <= local_now::time)
    or not isfinite(p_available_on) or not isfinite(p_deadline) then
    raise exception 'Scegli una disponibilità e una scadenza valide.';
  end if;
  if (p_holder = 'none' and (p_contact_name is not null or p_contact_phone is not null))
    or (p_holder <> 'none' and (p_contact_name is null or p_contact_phone is null)) then
    raise exception 'Verifica i dati del referente.';
  end if;

  insert into public.job_requests(client_id,category,description,municipality,postal_code,urgent)
    values (actor,p_category,btrim(p_description),btrim(p_municipality),p_postal_code,p_urgent)
    returning id into rid;
  insert into faberio_access.second_homes
    (request_id,presence,available_on,available_from,available_to,holder,deadline,photos)
    values (rid,p_presence,p_available_on,p_available_from,p_available_to,p_holder,p_deadline,p_photos);
  insert into faberio_access.entry_contacts(request_id,property_address,contact_name,contact_phone)
    values (rid,btrim(p_property_address),btrim(p_contact_name),btrim(p_contact_phone));
  return rid;
end $function$
;
CREATE OR REPLACE FUNCTION faberio_access.tag_job()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if tg_op='UPDATE' then
 if new.service_code is distinct from old.service_code then raise exception 'Servizio non modificabile';end if;
 else
 new.service_code:=nullif(current_setting('faberio.service',true),'');
 if new.service_code is not null and not exists(select from faberio_access.service_prices where code=new.service_code and code ~ '^[imh][uv]' and (trade='' or trade=new.category)) then raise exception 'Servizio non valido';end if;
 end if;
 return new;
end $function$
;
CREATE OR REPLACE FUNCTION faberio_access.service_price_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare price numeric; rate integer;
begin
 if tg_op='UPDATE' and new.request_id is distinct from old.request_id then raise exception 'Richiesta non modificabile';end if;
 select case when p.formula>20 then p.total-p.formula-p.extra*round(p.hourly*0.03/1.03,2) else round(p.total/1.03,2) end,p.formula into price,rate from public.job_requests r join faberio_access.service_prices p on r.service_code=p.code where r.id=new.request_id;
 if found and (new.amount is null or new.amount<price or (rate<>12 and new.amount<>price)) then raise exception 'Importo diverso dal catalogo';end if;
 return new;
end $function$
;

alter table public.payments add column formula integer not null default 12, add column extra_hours integer not null default 0, add column hourly numeric not null default 0;
alter table public.payments drop constraint faberio_split_v1, add constraint faberio_split_v2 check (service_amount is null or (
 pro_fee is not null and pro_fee_vat is not null and amount_pro=service_amount-pro_fee-pro_fee_vat and total_amount=service_amount+platform_fee and (
 (formula in (12,20) and platform_fee_rate=0.03 and pro_fee=round(service_amount*formula/100,2) and pro_fee_vat=round(pro_fee*0.22,2) and platform_fee=round(service_amount*0.03,2))
 or (formula in (29,35,39) and platform_fee_rate=0 and extra_hours between 0 and 7 and
 hourly=case formula when 29 then 59 when 35 then 69 else 79 end and
 total_amount=case formula when 29 then 99 when 35 then 119 else 149 end+extra_hours*hourly and
 platform_fee=formula+extra_hours*round(hourly*0.03/1.03,2) and
 pro_fee=extra_hours*round(round(hourly/1.03,2)*0.20,2) and
 pro_fee_vat=extra_hours*round(round(round(hourly/1.03,2)*0.20,2)*0.22,2)))));
CREATE OR REPLACE FUNCTION public.prepare_payment(p_offer_id uuid)
 RETURNS TABLE(payment_id uuid, amount_pro numeric, platform_fee numeric, total_amount numeric, currency text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_offer public.offers%rowtype; v_request public.job_requests%rowtype; v_pro public.pro_profiles%rowtype;
declare v_fee numeric(12,2); v_pro_fee numeric(12,2); v_vat numeric(12,2); v_payment uuid; rate integer; n integer; h numeric;
begin
  if auth.uid() is null then raise exception 'authentication required'; end if;
  select * into v_offer from public.offers where id=p_offer_id and status='pending';
  if not found or v_offer.amount is null or v_offer.amount<=0 then raise exception 'offerta non disponibile'; end if;
  select * into v_request from public.job_requests where id=v_offer.request_id and client_id=auth.uid() and status in ('open','offers_received');
  if not found then raise exception 'request not available'; end if;
  select pp.* into v_pro from public.pro_profiles pp join public.profiles p on p.id=pp.user_id
  where pp.user_id=v_offer.pro_id and p.pro_status='approved' and pp.stripe_account_id is not null
    and pp.stripe_charges_enabled and pp.stripe_payouts_enabled;
  if not found then raise exception 'pagamenti del professionista non ancora attivi'; end if;

  select p.formula,p.extra,p.hourly into rate,n,h from faberio_access.service_prices p where p.code=v_request.service_code;
  if not found then rate:=12;n:=0;h:=0;end if;
  if rate>20 then
    v_fee:=rate+n*round(h*0.03/1.03,2);
    v_pro_fee:=n*round(round(h/1.03,2)*0.20,2);
    v_vat:=n*round(round(round(h/1.03,2)*0.20,2)*0.22,2);
  else
    v_fee:=round(v_offer.amount*0.03,2);
    v_pro_fee:=round(v_offer.amount*rate/100,2);
    v_vat:=round(v_pro_fee*0.22,2);
  end if;
  insert into public.payments(request_id,offer_id,client_id,pro_id,amount_pro,platform_fee,total_amount,service_amount,pro_fee,pro_fee_vat,platform_fee_rate,formula,extra_hours,hourly)
  values(v_offer.request_id,v_offer.id,auth.uid(),v_offer.pro_id,v_offer.amount-v_pro_fee-v_vat,v_fee,v_offer.amount+v_fee,v_offer.amount,v_pro_fee,v_vat,case when rate>20 then 0 else 0.03 end,rate,n,h)
  on conflict(offer_id) do update set updated_at=now()
  returning id into v_payment;
  return query select p.id,p.amount_pro,p.platform_fee,p.total_amount,p.currency from public.payments p where p.id=v_payment;
end $function$
;
notify pgrst,'reload schema';
