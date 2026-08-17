# Milestone 16 — gameplay, optimizare și Lost Signal

## Optimizare și setări

- Scoreboard-ul TAB folosește 24 de rânduri create o singură dată și actualizate la 4 Hz. Deschiderea lui nu mai face `add_child`, `remove_child` sau `queue_free` în bucla de refresh.
- F2 include volume persistente 0–125% pentru Master, Music, Effects, Engine și Voice. Valorile implicite sunt mai puternice decât în Milestone 15.

## Combat și respawn

- Moartea aplică impuls și cuplu în funcție de impactul armei, păstrează epava fizică, apoi pornește fade-ul.
- Camera interpolează 1,35 s între locul morții și noul spawn.
- Fantoma de spawn durează 3 s, are 50% opacitate, nu poate trage sau primi damage și nu blochează alte tancuri ori proiectile.
- Reculul Smoky/Railgun folosește brațul fizic al țevii; stabilizarea nu mai îndreaptă hull-ul instantaneu.

## Arme și balans

- Diferența M0→M1 este mai mare decât M1→M2 pentru statisticile principale.
- Mammoth este mult mai lent; Wasp și Viking sunt puțin mai lente.
- Firebird își reîncarcă magazia mai greu.
- Smoky M2 folosește toate cele 25 de cadre ale atlasului și efecte mai mari/agresive.
- Twins M2 are corecție la stânga. Proiectilele au nucleu opac și secvențe de culoare distincte pentru fiecare modificare.
- Railgun are culori M0/M1/M2 distincte, rază mai mare și încărcare vizibilă în interiorul țevii.

## AI și misiuni

- Boții folosesc și M2, anticipează obstacolele cu trei feelere și opresc focul fără o țintă vie.
- Convoy pornește cu patru atacatori, adaugă valuri M0–M2, poziții laterale și voice-over între aliați.
- Green Sector este o misiune offline completă: explorare, trei collectibles, cinci patrule și extracție condiționată la releu.

## Verificare

Testul dedicat este `tests/milestone16_test.gd`. El verifică 25 de contracte de gameplay și regresie, inclusiv shaderul opac al tancului live.
