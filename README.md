<p align="center">
  <img src="images/devlabo.svg" alt="devlabo" height="60">
</p>

<h1 align="center">Lecteur de bobine Bambu Lab</h1>

<p align="center">
  Pose une bobine Bambu Lab sur le socle, sa puce est lue et déchiffrée en direct.<br>
  <em>ESP32-C3 + PN532 — un projet <a href="https://devlabo.fr">devlabo</a>.</em>
</p>

<p align="center">
  <img src="socle/apercu.png" alt="Le socle imprimé en 3D" width="520">
</p>

<p align="center">
  <strong>Fichiers à imprimer avec les profils Bambu Studio : <a href="https://makerworld.com/models/3776629-bambu-lab-spool-reader-nfc-stand-devlabo">le modèle sur MakerWorld</a></strong>
</p>

---

## Ce que ça fait

Les bobines Bambu Lab ont une petite puce NFC qui contient le type de filament, sa couleur,
son poids et un identifiant de bobine. Ce projet lit cette puce avec un petit montage à poser
sur l'établi : tu déposes la bobine sur le socle imprimé en 3D, et les infos s'affichent.

Dans cette version, les infos sortent sur le **port série** de la carte. C'est la **base** :
à partir de là, tu peux brancher ce que tu veux (un écran, du Wi-Fi, ton logiciel de stock…).

> Ce dépôt contient **la lecture de la puce + le socle**. La lecture s'appuie sur le travail de
> [Bambu-Research-Group/RFID-Tag-Guide](https://github.com/Bambu-Research-Group/RFID-Tag-Guide) — merci à eux.

## Matériel

| Pièce | Détail | Exemple (Amazon.fr) |
|---|---|---|
| **ESP32-C3 SuperMini** | la petite carte qui fait tout le travail | [B0HP3QZZBG](https://www.amazon.fr/dp/B0HP3QZZBG) |
| **Module PN532 V3** | le lecteur NFC (à mettre en mode SPI) | [B0CJHVBNMS](https://www.amazon.fr/dp/B0CJHVBNMS) |
| **LED WS2812** *(facultative)* | l'indicateur de couleur (bleu/jaune/vert/rouge) | [B088K8DVMQ](https://www.amazon.fr/dp/B088K8DVMQ) |
| Câble **USB-C** | alimentation + programmation | — |
| Quelques **fils Dupont** femelle-femelle | pour relier les deux cartes | — |
| Une **bobine Bambu Lab** | pour tester | — |

Les liens ci-dessus sont des exemples ; n'importe quel ESP32-C3 SuperMini, PN532 « V3 » (avec
interrupteurs) et LED WS2812 font l'affaire, chez AliExpress, Amazon ou ta boutique habituelle.

## 1. Imprimer le socle

Le plus simple : télécharge le projet prêt à imprimer sur **[MakerWorld](https://makerworld.com/models/3776629-bambu-lab-spool-reader-nfc-stand-devlabo)**
(3 plateaux, réglages déjà faits, s'ouvre directement dans Bambu Studio).

Sinon, dans le dossier [`socle/`](socle/) :

- `socle.stl`, `epaulement.stl`, `couvercle.stl` — les 3 pièces, **déjà orientées, à imprimer telles quelles, sans support** (PLA, 0,2 mm, ça suffit) ;
- `socle-nfc.scad` — la **source paramétrable** (OpenSCAD) si tu veux ajuster quelque chose.

La bobine se pose à plat, l'épaulement central entre dans son trou, tu la fais tourner un peu
jusqu'à ce que la puce passe au-dessus du lecteur.

Réglages utiles en haut du `.scad` : `trou_bobine` (diamètre du trou de **ta** bobine — mesure-le),
`r_puce` (distance centre → puce), `jeu_couv` (serrage du couvercle : `0` = à forcer, `0.1` = plus doux).

## 2. Câbler les deux cartes

<p align="center"><img src="images/cablage.svg" alt="Schéma de câblage" width="640"></p>

| ESP32-C3 | PN532 |
|---|---|
| 3V3 | VCC |
| GND | GND |
| GPIO4 | SCK |
| GPIO5 | MISO |
| GPIO6 | MOSI |
| GPIO7 | SS (SSEL) |

La LED WS2812 : **DIN → GPIO10**, **+ → 3V3**, **− → GND**.

> ⚠️ **Mets le PN532 en mode SPI** avec ses 2 petits interrupteurs : **inter 1 = 0, inter 2 = 1**.
> Débranche puis rebranche le module après avoir changé les interrupteurs, sinon il n'est pas détecté.

## 3. Monter dans le socle

Le socle a des logements prévus (regarde le dessous) :

- le **PN532** se glisse dans le **grand logement** près du bord, plaqué sous le dessus (c'est là que la puce sera lue) ;
- l'**ESP32-C3** va dans le **petit logement**, à l'opposé, la prise **USB-C tournée vers la fente** du bord ;
- la **LED** se loge dans la **paroi du côté** (une petite fenêtre affinée laisse passer la lumière) ;
- les **fils** passent par le **canal au ras du fond**, sous les barres de renfort ;
- le **couvercle** se clipse par en dessous (il force un peu, c'est voulu).

## 4. Programmer la carte

**Avec l'IDE Arduino :**

1. Installe le **cœur ESP32** d'Espressif (version 3.x ou plus) : *Outils → Gestionnaire de cartes → « esp32 »*.
2. Installe la bibliothèque **Adafruit PN532** : *Croquis → Inclure une bibliothèque → Gérer les bibliothèques* (accepte aussi *Adafruit BusIO* qu'il propose).
3. Ouvre `firmware/lecteur-bobine-bambu/lecteur-bobine-bambu.ino`.
4. Carte : **ESP32C3 Dev Module**, option **USB CDC On Boot : Enabled**.
5. Téléverse, puis ouvre le **moniteur série à 115200 bauds**.

**Ou en ligne de commande** avec [arduino-cli](https://arduino.github.io/arduino-cli/) :

```bash
# une seule fois : installer le cœur ESP32 et la bibliothèque
arduino-cli core update-index
arduino-cli core install esp32:esp32
arduino-cli lib install "Adafruit PN532"

# compiler puis envoyer (remplace /dev/ttyACM0 par ton port ; sous Windows c'est COMx)
arduino-cli compile --fqbn esp32:esp32:esp32c3:CDCOnBoot=cdc firmware/lecteur-bobine-bambu
arduino-cli upload  --fqbn esp32:esp32:esp32c3:CDCOnBoot=cdc -p /dev/ttyACM0 firmware/lecteur-bobine-bambu
```

## Ce que tu vois

Pose une bobine, le moniteur série affiche :

```
=== Bobine Bambu Lab ===
UID          : 1A2B3C4D
Materiau     : PLA
Type         : PLA
Detail       : PLA Matte
Couleur      : #F7D959
Poids (g)    : 1000
ID de bobine : 4D1C9A0F00000000...
========================
```

La LED : **bleu** = prêt, **jaune** = lecture, **vert** = puce lue, **rouge** = souci.
Au bout de 2 minutes sans bobine, le lecteur se met en **veille** (LED éteinte, antenne coupée)
et se réveille dès que tu poses une bobine.

> **Le PN532 n'est pas détecté ?** Vérifie les 2 interrupteurs (SPI : 1 = 0, 2 = 1) et rebranche le module.
> **Rien à la pose d'une bobine ?** Rapproche la puce du lecteur : elle est à environ 5,5 cm du centre de la bobine, il faut la faire passer au-dessus du PN532.

## Licence

- **Code** : [MIT](LICENSE) — fais-en ce que tu veux, garde juste la mention.
- **Modèle 3D** (dossier `socle/`) : Creative Commons **CC BY 4.0** — réutilise et modifie,
  en citant devlabo.

<p align="center"><sub>Fait avec soin dans l'atelier <a href="https://devlabo.fr">devlabo</a>, à Briançon.</sub></p>
