<div align="center">

# SWZ Printer

**Printer pour DarkRP : 4 paliers, écran 3D interactif, 100 % configurable.**

[![TÉLÉCHARGER L'ADDON](https://img.shields.io/badge/-T%C3%89L%C3%89CHARGER%20L'ADDON-7c3aed?style=for-the-badge&logo=github&logoColor=white)](https://github.com/Sweezyskz/swz-printer/releases/latest)
[![CONTENU WORKSHOP](https://img.shields.io/badge/-CONTENU%20WORKSHOP-3b82f6?style=for-the-badge&logo=steam&logoColor=white)](https://steamcommunity.com/sharedfiles/filedetails/?id=3829228668)
![VERSION](https://img.shields.io/badge/VERSION-1.3-7c3aed?style=for-the-badge&labelColor=555555)
![LICENCE](https://img.shields.io/badge/LICENCE-TOUS%20DROITS%20R%C3%89SERV%C3%89S-111111?style=for-the-badge&labelColor=555555)
![DARKRP](https://img.shields.io/badge/PR%C3%89REQUIS-DARKRP-0ea5e9?style=for-the-badge&labelColor=555555)

</div>

> [!WARNING]
> En téléchargeant, installant ou utilisant cet addon, vous reconnaissez avoir lu et accepté l'intégralité de la [licence](LICENSE).

![Écran du SWZ Printer Diamond](images/1_presentation.png)

## Présentation

Quatre printer (**Bronze**, **Silver**, **Gold**, **Diamond**) avec un vrai modèle 3D et un **écran interactif posé sur le boîtier**. Le joueur regarde l'écran, appuie sur `E` et gère son printer : batterie, argent produit, température et santé s'affichent en direct, avec des jauges animées.

### Fonctionnalités

- Retrait de l'argent et recharge de la batterie directement sur l'écran
- Interrupteur ON/OFF et 3 modes (ECO, NORMAL, TURBO) qui changent production, consommation et chaleur
- Statistiques : total imprimé, gain par heure, temps avant stock plein ou batterie vide
- Ventilateur qui tourne, voyants lumineux, bruit de fonctionnement
- Écran lisible de près, version simplifiée de loin
- **Code PIN** : printer verrouillé par un cadenas sur l'écran, verrouillage automatique
- **Piratage** : mini-jeu de mémoire pour voler l'argent, plus dur sur les gros paliers
- **Copropriétaires** avec partage de l'argent
- **Améliorations** à acheter sur l'écran : vitesse, stock, batterie, blindage, refroidisseur, alarme, module à distance
- **Surchauffe** en mode TURBO (panne ou incendie) et réparation
- **Tablette** `!printers` : surveiller et recharger à distance les printers équipés du module
- Apparences, historique, graphique des gains et écran de veille
- Français et anglais
- Achat au F4 (DarkRP) et dans le menu Q, avec une icône par palier
- Printer destructible, avec sac d'argent au sol
- Chargeur dans la console au démarrage (état du chargement)

### Aperçu

![Les quatre paliers : Bronze, Silver, Gold et Diamond](images/2_paliers.png)
![Écran verrouillé, piratage et alarme](images/3_securite.png)
![Améliorations, graphique des gains et journal](images/4_gestion.png)
![Apparences Néon, Rétro et Or](images/5_apparences.png)
![Tablette !printers](images/6_tablette.png)

*Images créées à partir des écrans de l'addon, avec des valeurs d'exemple.*

### 100 % configurable

Tous les réglages sont dans **un seul fichier**, sans toucher au code : prix, production, stock, batterie, température, limites par joueur, droits, distances, sons et couleurs de l'écran.
**Ajouter une imprimante = ajouter une ligne** dans la liste des paliers : l'entité, la fiche F4 et l'entrée du menu Q sont créées toutes seules. Un tutoriel est écrit en commentaire dans le fichier.

📁 **Fichier de configuration :** [`swz_printer/lua/swz_printer/sh_config.lua`](swz_printer/lua/swz_printer/sh_config.lua)

🌍 **Langue :** `Language = "fr"` ou `"en"` dans la config. Les textes sont dans [`swz_printer/lua/swz_printer/languages/`](swz_printer/lua/swz_printer/languages), un fichier par langue.

## Installation

1. Télécharge l'addon : bouton **Télécharger l'addon** ci-dessus (onglet *Releases*), ou **Code → Download ZIP**.
2. Copie le dossier `swz_printer` dans `garrysmod/addons/`.
3. Installe le **contenu Workshop** (voir ci-dessous).
4. Redémarre le serveur. La console affiche l'état du chargement.

### Contenu à installer (obligatoire)

Le modèle 3D et ses textures sont dans un item Workshop séparé :
**https://steamcommunity.com/sharedfiles/filedetails/?id=3829228668**

L'addon le fait télécharger aux joueurs tout seul. Ajoute aussi cet item à la **collection Workshop de ton serveur** (celle de `+host_workshop_collection`) pour que le serveur ait le modèle 3D.

Sans ce contenu, les printers s'affichent avec un boîtier de remplacement, sans ventilateur ni écran calé.

**Prérequis :** DarkRP.

## Mise à jour

1. Note tes réglages, puis supprime l'ancien dossier `swz_printer` et mets le nouveau.
2. Remets tes réglages dans `sh_config.lua` et redémarre le serveur.

**Pour ne plus perdre tes réglages :** crée `lua/swz_printer_custom.lua` dans un **autre** addon et mets-y seulement ce que tu changes :
```lua
SWZPrinter.Config.Language = "fr"
SWZPrinter.Config.Health = 200
```

---

## English

**SWZ Printer** — money printers for DarkRP. Four tiers (Bronze, Silver, Gold, Diamond), a custom 3D model and a **live interactive screen on top of the case** (battery, money, temperature, health, ON/OFF switch, ECO/NORMAL/TURBO modes). Also: PIN lock, hacking mini-game, co-owners, upgrades, overheating, repair, alarm, skins, log, earnings graph and a `!printers` remote tablet.

- **Configuration:** one file, `swz_printer/lua/swz_printer/sh_config.lua` (prices, output, permissions, colors...). Adding a printer means adding one line; a guide is in the file's comments. Set `Language` to `"fr"` or `"en"`; texts are in `swz_printer/lua/swz_printer/languages/`.
- **Required content:** the model and textures are in the Workshop item above. Players download it automatically; also add it to your server's Workshop collection so the server has the model.
- **Install:** copy the `swz_printer` folder into `garrysmod/addons/`, install the Workshop content, restart the server.
- **Update:** replace the `swz_printer` folder. To keep your settings, put only what you change in `lua/swz_printer_custom.lua` inside **another** addon, e.g. `SWZPrinter.Config.Language = "en"`.
- **Requires:** DarkRP.

## Crédits

Créé par **undefined.boy** — [GitHub](https://github.com/Sweezyskz) · [Portfolio](https://sweezy.asoso485576.workers.dev/)
