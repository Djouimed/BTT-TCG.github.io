-- BTT TCG · nouveaux taux de drop côté serveur (à exécuter UNE fois dans Supabase > SQL Editor)
-- À faire en même temps que la mise en ligne du nouvel index.html, sinon les taux affichés
-- dans le jeu ne correspondront pas aux tirages des joueurs connectés.
--
--   Rareté          avant    après    (poids relatifs, comme dans index.html)
--   Commun          14000    14000
--   Rare             4000     4000
--   Épique           1800     1800
--   Mythique          750      560
--   Secrète           450      315
--   Secrète Gold      100       60
--
-- _pick(t) : t = palier minimum de l'emplacement (0 = tout, 1 = Rare+, 2 = Épique+, 3 = Mythique+).
-- Renvoie la rareté tirée ('C','R','E','M','S','G'). open_pack() l'appelle déjà, rien d'autre à changer.

drop function if exists public._pick(int);

create function public._pick(t int) returns text
language plpgsql volatile as $$
declare
  w int[] := array[14000, 4000, 1800, 560, 315, 60];
  k text[] := array['C', 'R', 'E', 'M', 'S', 'G'];
  lo int := greatest(t, 0) + 1;
  tot int := 0;
  r numeric;
  i int;
begin
  for i in lo .. 6 loop tot := tot + w[i]; end loop;
  r := random() * tot;
  for i in lo .. 6 loop
    r := r - w[i];
    if r <= 0 then return k[i]; end if;
  end loop;
  return k[lo];
end $$;

-- Vérification rapide (facultatif) : doit afficher ~67,5 % C, 19,3 % R, 8,7 % E, 2,7 % M, 1,5 % S, 0,3 % G
-- select r, round(100.0 * count(*) / 100000, 2) as pct from (select public._pick(0) r from generate_series(1, 100000)) x group by r order by r;
