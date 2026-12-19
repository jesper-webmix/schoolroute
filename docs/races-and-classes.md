# Races en classes

Races geven een passieve bonus, een zwakte en een thuisregio. Classes geven startskills en een perk-boom. Beide **sturen**, ze **beperken niet**: elke speler kan elke skill trainen.

## Races
| Race | Idee | Bonus | Zwakte |
|---|---|---|---|
| **Marchers** (mensen) | Aanpassers van de grens | +10% skill-XP | geen specialisme |
| **Veldren** | Uitstervend bosvolk, bewaarders van het Laatste Woud | Boogschieten, nachtzicht, natuurmagie | Fragiel, zwak tegen ijzer |
| **Kharn** | Bergvolk met ondergrondse stadstaten, meesterlijke smeden | Smeden, +draagcapaciteit, schadeweerstand | Traag, slecht in stealth |
| **Mirrin** | Klein rivier-handelsvolk, zwervers | Betere drops, stealth, +prijs bij handel | Weinig levenspunten |
| **Gruun** | Grote gehoornde clans met een eerecode, beestbinders | Melee, extra levenspunten, bind sterkere beesten | Zwak in magie |
| **Ashborn** | Mensen aangeraakt door de Hollow, bleek en gevreesd | Schaduw- en vuurmagie, weerstand tegen Hollow-effecten | Gewantrouwd, hogere prijzen in Zonnekroon-steden |

## Classes
| Class | Stijl |
|---|---|
| **Vanguard** | Zwaar pantser, zwaard of hamer, schild, tank |
| **Ranger** | Boog en kruisboog, vallen, schiet van afstand |
| **Arcanist** | Vuur, ijs, bliksem, bezweringen met mana |
| **Alchemist** | Gooit potions en bommen, brouwt eigen drankjes, gif |
| **Beastcaller** | Bindt en traint beesten die voor je vechten |
| **Shadeblade** | Daggers, stealth, gif, sluipaanvallen |

## Gevecht (balans tussen WoW en Skyrim)
Skyrim-voelen: je mikt en slaat zelf, met stamina, blokken en ontwijken in real-time. WoW-structuur: abilities met cooldowns en kosten op een hotbar, die vrijkomen door skill-niveau en trainers. Wanderfell heeft al 19 abilities met cooldowns, kosten en effecten (`data/skills.json`) die als basis dienen.

Het doel is niet dat je een rotatie klikt, maar dat een goed getimede ability het gevecht beinvloedt. Elke class heeft een eigen speelstijl, maar je kunt stijlen combineren via skills. Companions (pakezel, huurlingen, beesten) vechten mee.

## Skills (use-based, RuneScape-stijl)
Overgenomen uit Wanderfell en aangevuld: 36 skills in vijf families (verzamelen, ambacht, rustig, avontuur, magie). Zie `data/skills.json`. Hoger niveau geeft toegang tot betere recepten, items en perks.
