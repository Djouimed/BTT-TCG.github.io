-- BTT TCG · collections multiples (à exécuter UNE fois dans Supabase > SQL Editor)
-- Corrige aussi un défaut de tirage : la rareté est désormais tirée avant le choix de la carte.

-- 1. cartes de League Of Doggos (ids 1001 à 1151)
alter table cards add column if not exists set_id text not null default 'origins';
insert into cards(id,rarity,set_id) values (1001,'C','lod'),(1002,'C','lod'),(1003,'C','lod'),(1004,'C','lod'),(1005,'C','lod'),(1006,'C','lod'),(1007,'C','lod'),(1008,'C','lod'),(1009,'C','lod'),(1010,'C','lod'),(1011,'C','lod'),(1012,'C','lod'),(1013,'C','lod'),(1014,'C','lod'),(1015,'C','lod'),(1016,'C','lod'),(1017,'C','lod'),(1018,'C','lod'),(1019,'C','lod'),(1020,'C','lod'),(1021,'C','lod'),(1022,'C','lod'),(1023,'C','lod'),(1024,'C','lod'),(1025,'C','lod'),(1026,'C','lod'),(1027,'C','lod'),(1028,'C','lod'),(1029,'C','lod'),(1030,'C','lod'),(1031,'C','lod'),(1032,'C','lod'),(1033,'C','lod'),(1034,'C','lod'),(1035,'C','lod'),(1036,'C','lod'),(1037,'C','lod'),(1038,'C','lod'),(1039,'C','lod'),(1040,'C','lod'),(1041,'C','lod'),(1042,'C','lod'),(1043,'C','lod'),(1044,'R','lod'),(1045,'C','lod'),(1046,'C','lod'),(1047,'C','lod'),(1048,'C','lod'),(1049,'C','lod'),(1050,'C','lod'),(1051,'C','lod'),(1052,'C','lod'),(1053,'C','lod'),(1054,'C','lod'),(1055,'C','lod'),(1056,'C','lod'),(1057,'C','lod'),(1058,'C','lod'),(1059,'C','lod'),(1060,'C','lod'),(1061,'C','lod'),(1062,'C','lod'),(1063,'R','lod'),(1064,'R','lod'),(1065,'R','lod'),(1066,'R','lod'),(1067,'R','lod'),(1068,'R','lod'),(1069,'R','lod'),(1070,'R','lod'),(1071,'R','lod'),(1072,'R','lod'),(1073,'R','lod'),(1074,'R','lod'),(1075,'R','lod'),(1076,'R','lod'),(1077,'R','lod'),(1078,'R','lod'),(1079,'R','lod'),(1080,'R','lod'),(1081,'R','lod'),(1082,'R','lod'),(1083,'R','lod'),(1084,'R','lod'),(1085,'R','lod'),(1086,'R','lod'),(1087,'R','lod'),(1088,'R','lod'),(1089,'R','lod'),(1090,'R','lod'),(1091,'R','lod'),(1092,'R','lod'),(1093,'E','lod'),(1094,'E','lod'),(1095,'E','lod'),(1096,'E','lod'),(1097,'E','lod'),(1098,'E','lod'),(1099,'E','lod'),(1100,'E','lod'),(1101,'E','lod'),(1102,'E','lod'),(1103,'E','lod'),(1104,'E','lod'),(1105,'E','lod'),(1106,'E','lod'),(1107,'E','lod'),(1108,'E','lod'),(1109,'E','lod'),(1110,'E','lod'),(1111,'E','lod'),(1112,'E','lod'),(1113,'E','lod'),(1114,'E','lod'),(1115,'E','lod'),(1116,'E','lod'),(1117,'E','lod'),(1118,'E','lod'),(1119,'M','lod'),(1120,'M','lod'),(1121,'M','lod'),(1122,'M','lod'),(1123,'M','lod'),(1124,'M','lod'),(1125,'M','lod'),(1126,'M','lod'),(1127,'M','lod'),(1128,'M','lod'),(1129,'M','lod'),(1130,'M','lod'),(1131,'M','lod'),(1132,'M','lod'),(1133,'M','lod'),(1134,'S','lod'),(1135,'S','lod'),(1136,'S','lod'),(1137,'S','lod'),(1138,'S','lod'),(1139,'S','lod'),(1140,'S','lod'),(1141,'S','lod'),(1142,'S','lod'),(1143,'S','lod'),(1144,'S','lod'),(1145,'S','lod'),(1146,'S','lod'),(1147,'G','lod'),(1148,'G','lod'),(1149,'G','lod'),(1150,'G','lod'),(1151,'G','lod') on conflict do nothing;

-- 2. un portefeuille (pièces, paquets, délais) par collection
alter table wallets add column if not exists set_id text not null default 'origins';
alter table wallets drop constraint if exists wallets_pkey;
alter table wallets add primary key(user_id,set_id);

-- 3. historique par collection
alter table pack_history add column if not exists set_id text not null default 'origins';

-- 4. fonctions
drop function if exists open_pack(text); drop function if exists claim(text); drop function if exists sell_all();

create function open_pack(p_pack text,p_set text default 'origins') returns jsonb language plpgsql security definer set search_path=public as $$
declare uid uuid:=auth.uid(); c jsonb:=('{"bi":{"cd":12,"s":[3]},"we":{"cd":168,"s":[7,3]},"sdf":{"price":225,"s":[2]},"iron":{"price":300,"s":[3]},"mid":{"price":700,"s":[6,1]},"mac":{"price":1250,"s":[10,3]},"dog":{"price":2500,"s":[15,6,2]},"papa":{"price":5000,"s":[25,7,6,2]}}'::jsonb)->p_pack;
 w wallets; ids int[]:='{}'; tier int:=0; cnt int; k int; cid int; r text;
begin
 if uid is null then raise exception 'Connexion requise'; end if;
 if c is null then raise exception 'Booster inconnu'; end if;
 if p_set not in('origins','lod') then raise exception 'Collection inconnue'; end if;
 insert into wallets(user_id,set_id) values(uid,p_set) on conflict do nothing;
 select * into w from wallets where user_id=uid and set_id=p_set for update;
 if (c->>'cd') is not null then
  if now() < to_timestamp(coalesce((w.t->>p_pack)::float8,0)) + (c->>'cd')::int*interval '1 hour' then raise exception 'Booster pas encore disponible'; end if;
  update wallets set t=jsonb_set(t,array[p_pack],to_jsonb(extract(epoch from now()))) where user_id=uid and set_id=p_set;
 else
  if w.coins<(c->>'price')::int then raise exception 'Pas assez de pièces'; end if;
  update wallets set coins=coins-(c->>'price')::int where user_id=uid and set_id=p_set;
 end if;
 for cnt in select (jsonb_array_elements_text(c->'s'))::int loop
  for k in 1..cnt loop r:=_pick(tier); select id into cid from cards where rarity=r and set_id=p_set order by random() limit 1; ids:=ids||cid; end loop;
  tier:=tier+1;
 end loop;
 insert into collection(user_id,card,n) select uid,x,count(*) from unnest(ids) x group by x on conflict(user_id,card) do update set n=collection.n+excluded.n;
 update wallets set packs=packs+1 where user_id=uid and set_id=p_set;
 insert into pack_history(user_id,pack,cards,set_id) values(uid,p_pack,ids,p_set);
 return jsonb_build_object('cards',to_jsonb(ids),'coins',(select coins from wallets where user_id=uid and set_id=p_set));
end$$;

create function claim(p_key text,p_set text default 'origins') returns jsonb language plpgsql security definer set search_path=public as $$
declare uid uuid:=auth.uid(); c jsonb:=('{"h":[50,1],"d":[250,24],"w":[1000,168]}'::jsonb)->p_key; w wallets;
begin
 if uid is null then raise exception 'Connexion requise'; end if;
 if c is null then raise exception 'Inconnu'; end if;
 if p_set not in('origins','lod') then raise exception 'Collection inconnue'; end if;
 insert into wallets(user_id,set_id) values(uid,p_set) on conflict do nothing;
 select * into w from wallets where user_id=uid and set_id=p_set for update;
 if now() < to_timestamp(coalesce((w.t->>p_key)::float8,0)) + (c->>1)::int*interval '1 hour' then raise exception 'Pas encore disponible'; end if;
 update wallets set coins=coins+(c->>0)::int, t=jsonb_set(t,array[p_key],to_jsonb(extract(epoch from now()))) where user_id=uid and set_id=p_set;
 return jsonb_build_object('coins',(select coins from wallets where user_id=uid and set_id=p_set));
end$$;

create or replace function sell_one(p_card int) returns jsonb language plpgsql security definer set search_path=public as $$
declare uid uuid:=auth.uid(); n0 int; rr text; ss text;
begin
 if uid is null then raise exception 'Connexion requise'; end if;
 select rarity,set_id into rr,ss from cards where id=p_card;
 if rr is null then raise exception 'Carte inconnue'; end if;
 insert into wallets(user_id,set_id) values(uid,ss) on conflict do nothing;
 perform 1 from wallets where user_id=uid and set_id=ss for update;
 select n into n0 from collection where user_id=uid and card=p_card;
 if coalesce(n0,0)<2 then raise exception 'Pas de doublon'; end if;
 update collection set n=n-1 where user_id=uid and card=p_card;
 update wallets set coins=coins+_val(rr) where user_id=uid and set_id=ss;
 return jsonb_build_object('coins',(select coins from wallets where user_id=uid and set_id=ss));
end$$;

create function sell_all(p_set text default 'origins') returns jsonb language plpgsql security definer set search_path=public as $$
declare uid uuid:=auth.uid(); g int;
begin
 if uid is null then raise exception 'Connexion requise'; end if;
 insert into wallets(user_id,set_id) values(uid,p_set) on conflict do nothing;
 perform 1 from wallets where user_id=uid and set_id=p_set for update;
 select coalesce(sum((c.n-1)*_val(k.rarity)),0) into g from collection c join cards k on k.id=c.card where c.user_id=uid and c.n>1 and k.set_id=p_set;
 update collection set n=1 where user_id=uid and n>1 and card in(select id from cards where set_id=p_set);
 update wallets set coins=coins+g where user_id=uid and set_id=p_set;
 return jsonb_build_object('gain',g,'coins',(select coins from wallets where user_id=uid and set_id=p_set));
end$$;

create or replace function create_trade(p_give int,p_want int) returns bigint language plpgsql security definer set search_path=public as $$
declare uid uuid:=auth.uid(); i bigint;
begin
 if uid is null then raise exception 'Connexion requise'; end if;
 if (select set_id from cards where id=p_give) is distinct from (select set_id from cards where id=p_want) then raise exception 'Échange impossible entre collections'; end if;
 perform 1 from wallets where user_id=uid for update;
 if coalesce((select n from collection where user_id=uid and card=p_give),0)<2 then raise exception 'Il faut un doublon'; end if;
 if (select count(*) from trades where owner=uid and status='open')>=5 then raise exception '5 offres ouvertes maximum'; end if;
 insert into trades(owner,give,want) values(uid,p_give,p_want) returning id into i; return i;
end$$;

revoke all on function open_pack(text,text),claim(text,text),sell_all(text) from public,anon;
grant execute on function open_pack(text,text),claim(text,text),sell_all(text) to authenticated;

-- 5. vues (historique et classement par collection)
create or replace view history as select h.id,h.user_id,p.username,h.pack,h.cards,h.created_at,h.set_id from pack_history h join profiles p on p.id=h.user_id;
drop view if exists leaderboard;
create view leaderboard as select p.username,
 count(distinct c.card)::int uniq,
 (count(distinct c.card) filter(where k.rarity in('S','G')))::int rare,
 (select coalesce(sum(w.packs),0)::int from wallets w where w.user_id=p.id) packs,
 p.id as uid,
 (count(distinct c.card) filter(where k.set_id='origins'))::int u1,
 (count(distinct c.card) filter(where k.set_id='lod'))::int u2
from profiles p left join collection c on c.user_id=p.id left join cards k on k.id=c.card group by p.id,p.username;
grant select on leaderboard to anon,authenticated;
grant select on history to anon,authenticated;
