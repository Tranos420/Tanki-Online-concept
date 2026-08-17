# Milestone 23.2 — listă exactă de schimbări

## Corecțiile 23.2

- M0 este mai lent pentru toate cele trei hull-uri: Viking `10,9 m/s`, Wasp
  `13,2 m/s`, Mammoth `5,45 m/s`; M1 și M2 rămân upgrade-uri ordonate.
- Alertarea AI nu mai înlocuiește automat ținta. Un atacator îndepărtat nu poate
  fura aggro de la adversarul aflat deja la distanță mică; schimbarea se face
  numai dacă atacatorul este sensibil mai apropiat sau ținta veche a dispărut.
- CTF împarte echipa în carrier, maximum două escorte, un singur returner/defender
  și atacatori. Carrierul livrează dacă steagul propriu este la bază; altfel ține
  steagul într-un punct sigur din propria jumătate. Boții returnează steagul
  căzut și vânează carrierul advers fără ca întreaga echipă să renunțe la atac.
- Există cinci painturi configurabile prin resurse `.tres`, selectabile cu `P`.
  Fiecare declară 1–3 protecții de 5–15% împotriva familiilor de turete; reducerea
  este aplicată central în `TankController.apply_damage()` și funcționează pentru
  hit direct, splash și burning.
- Camera este recalibrată după markerul `TurretMount` importat. Viking păstrează
  cadrul vechi, iar Mammoth este centrat pe turela aflată mai sus și mai în spate.
- Reculul fizic global este cu 16% mai vizibil, impactul primit cu 12% mai mare,
  fără schimbarea gravitației. Brațul fizic păstrează diferențele dintre hull-uri.
- Colliderul rigid separat al turelei a fost eliminat, colliderul hull-ului rămâne
  convex și teşit, iar stabilizarea se relaxează la contact tank–tank. Tancurile
  se pot împinge și pot urca fizic peste un alt hull fără un prag invizibil.
- La moarte dispare imediat controlul, nu și viteza. Inerția existentă se păstrează
  parțial, apoi scade progresiv; explozia adaugă lift și cuplu off-centre, iar
  hull-ul se cutremură și se aşază sub gravitația normală a proiectului.
- Auditul de duplicare a găsit două clone reale: raycast-ul AI și sincronizarea
  muzzle-ului. Ambele au fost extrase în helperi comuni; auditul final raportează
  `0` clone peste pragul de 10 linii / 70 tokenuri.
- Builderul PCK regenerează cache-ul `class_name` din sursele curente, astfel un
  EXE refăcut dintr-un export mai vechi nu păstrează metadate GDScript expirate.

## Corecțiile 23.1

- Materialele de zid/concret și metal sunt acum texturile CC0 `Concrete Wall
  007` și `Metal Plate` de la Poly Haven. Materialele, UV repeat și cache-ul sunt
  centralizate în `map_materials.gd`; imaginile mari primesc mipmaps la încărcare.
- Au fost eliminate din hărțile active modelele Tanki `defense_point`, `bridge`,
  `antenna` și `big_rock` care foloseau atlase întinse greșit. Reperele necesare
  sunt procedurale și folosesc coerent materialele noi.
- CTF nu mai are deck, aripi, defense points, rampă sau alt collider în zona
  steagului. Baza este doar un marcaj vizual, standul steagului nu are collision,
  iar cele trei poduri rămân plate. `F` lasă manual steagul pe jos.
- Control Points nu mai folosește modelul/texturile Tanki pentru obiectiv. Fiecare
  punct este un pedestal compact din beton, inel 3D emissive, beacon vertical și
  capac metalic; culorile se actualizează albastru/neutru/roșu fără texture swap.
- Twins M0: alb → albastru deschis în 0,20 s. M1: albastru deschis → mov în
  0,24 s. M2: mov → galben în 0,34 s, după 0,08 s hold. M2 face cross-fade cu
  `smoothstep`; acoperirea combinată rămâne peste 91%, fără tăietură roșie sau
  sferă albă procedurală.
- Testing și Offline recalculează respawn-ul din harta activă la fiecare moarte.
  Schimbarea pistei cu `M` actualizează implicit harta de respawn; toate modurile
  folosesc spawn-uri autorate, verificare de sol/pantă, evitare tancuri și fallback
  numai la alte spawn-uri ale aceleiași hărți.

## Optimizare și mentenanță

- `COURSE_MAP_IDS` este sursa unică pentru map index → map id; resetarea celor
  două tancuri folosește aceleași liste ca respawn-ul, nu încă nouă cazuri hardcode.
- Configurarea loadout-ului/personalității boților este deduplicată în
  `_resolve_bot_spec`, păstrând aceeași selecție de roster și identitățile story.
- Au fost eliminate ramurile Convoy vechi și neapelate (generatoare, alegere de
  rută și final stand), loaderul GLB rămas fără utilizatori, helperul vechi de
  copac și geometria provizorie Ground/Ramp/Barrier ștearsă imediat la pornire.
- Codul runtime GDScript a scăzut de la 10.902 la 10.582 linii, deși include noile
  tranziții/materiale/spawn-uri. `game_mode_manager.gd` are 2.314 linii față de
  2.543, iar scena inițială are 220 față de 345.
- PCK-ul nu mai include modelele/texturile brute de hartă Tanki nefolosite sau
  imaginile CP vechi; păstrează doar sunetele/steagurile necesare și texturile noi.

## Funcționalitatea M23 păstrată

- M0 este mai competitiv, iar diferențele M1/M2 sunt comprimate; Firebird are
  damage redus, Smoky reload mai rapid, Railgun rotație mai lentă, Thunder rotație
  mai rapidă și trage și la close range, iar impulsul fizic al armelor este mărit.
- Repair Kit repară instant 30%, apoi până la full în 7 secunde; damage-ul oprește
  faza graduală.
- Roster de minimum 24 identități fără repetarea lotului precedent; personalități
  și logică separată pentru Firebird/Twins/Thunder/Railgun.
- Deathmatch are 10 tancuri, CTF și Control Points sunt 6v6, iar Green Sector are
  două escorte pe parcurs. Green Sector II și Operation Blackout rămân eliminate.
- Toate hărțile păstrează props destructibile/pushable în zone care nu blochează
  spawn-uri, obiective sau aterizări.

## Verificare și export

- 69 fișiere GDScript validate sintactic; 119 verificări contract M23 trecute;
  199 resurse referențiate și 110 produse importate validate.
- EXE PE x64 cu PCK embedded: 599 entries, fiecare verificat prin MD5; sursele,
  painturile și configurațiile 23.2 au fost confirmate în pachet, iar resursele
  Tanki de hartă eliminate au fost confirmate absente.
- EXE: 130.245.128 bytes; SHA-256
  `96f8e721ca55ba95b098ea9444a0af7ebc7fb4196fe7dc126d67fb5e5fd403b0`.
