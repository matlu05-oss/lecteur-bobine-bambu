// Lecteur de bobine Bambu Lab — devlabo
// Pose une bobine Bambu Lab sur le socle : la puce est lue, déchiffrée, et ses infos
// (type, couleur, poids, identifiant de bobine) s'affichent sur le port série.
// C'est la base « lire la puce » : à toi de brancher la suite (Wi-Fi, serveur, écran...).
//
// Matériel : ESP32-C3 SuperMini + module PN532 V3 (en mode SPI) + LED WS2812 (facultative).
// Câblage SPI :  SCK=4  MISO=5  MOSI=6  SS=7  VCC=3V3  GND=GND
//   Sur le PN532 V3, mettre les 2 interrupteurs sur SPI : inter 1 = 0, inter 2 = 1
//   (débrancher/rebrancher le module après avoir changé les interrupteurs).
// LED : WS2812 sur la broche 10 (bleu = prêt, jaune = lecture, vert = puce lue, rouge = souci).
//
// Déchiffrement des puces Bambu : clés = HKDF-SHA256(UID, sel Bambu, "RFID-A\0"),
// d'après le travail de Bambu-Research-Group/RFID-Tag-Guide (merci à eux).
//
// Licence : MIT (voir LICENSE). https://github.com/<ton-compte>/lecteur-bobine-bambu

#include <Adafruit_PN532.h>
#include "mbedtls/md.h"

#define LED_RVB       10        // LED WS2812 (mettre -1 si tu n'en as pas)
#define VEILLE_APRES  120000UL  // au bout de 2 min sans bobine : antenne coupée, LED éteinte

Adafruit_PN532 nfc(4, 5, 6, 7); // SCK, MISO, MOSI, SS

// Sel public de Bambu Lab (pas un secret : il est le même pour toutes les puces).
static const uint8_t SEL[16] = {0x9a,0x75,0x9c,0xf2,0xc4,0xf7,0xca,0xff,
                                0x22,0x2c,0xb9,0x76,0x9b,0x41,0xbc,0x96};

// HMAC-SHA256 écrit à la main : le cœur mbedtls des ESP32 récents n'expose plus mbedtls_md_hmac.
void hmac(const uint8_t *cle, size_t nc, const uint8_t *msg, size_t nm, uint8_t *out) {
  const mbedtls_md_info_t *sha = mbedtls_md_info_from_type(MBEDTLS_MD_SHA256);
  uint8_t t[128], h[32];
  memset(t, 0x36, 64); for (size_t i = 0; i < nc; i++) t[i] ^= cle[i];
  memcpy(t + 64, msg, nm); mbedtls_md(sha, t, 64 + nm, h);
  memset(t, 0x5c, 64); for (size_t i = 0; i < nc; i++) t[i] ^= cle[i];
  memcpy(t + 64, h, 32); mbedtls_md(sha, t, 96, out);
}

// Dérive les clés des 3 premiers secteurs (HKDF-SHA256) à partir de l'UID de la puce.
void calculerCles(const uint8_t *uid, uint8_t n, uint8_t cles[96]) {
  uint8_t prk[32], t[32], m[40]; size_t lt = 0;
  hmac(SEL, 16, uid, n, prk);
  for (uint8_t i = 1; i <= 3; i++) {
    memcpy(m, t, lt); memcpy(m + lt, "RFID-A\0", 7); m[lt + 7] = i;
    hmac(prk, 32, m, lt + 8, t); memcpy(cles + 32 * (i - 1), t, 32); lt = 32;
  }
}

String hexa(const uint8_t *b, int n) {
  String s; char c[3]; for (int i = 0; i < n; i++) { sprintf(c, "%02X", b[i]); s += c; } return s;
}
String texte(const uint8_t *b, int n) {
  String s; for (int i = 0; i < n && b[i]; i++) if (b[i] >= 32 && b[i] < 127) s += (char)b[i];
  s.trim(); return s;
}

void led(uint8_t r, uint8_t v, uint8_t b) {
#if LED_RVB >= 0
  rgbLedWrite(LED_RVB, r, v, b);
#endif
}

bool veille = false;
void couperAntenne() { uint8_t c[3] = {0x32, 0x01, 0x00}; nfc.sendCommandCheckAck(c, 3); } // se rallume à la lecture suivante
void mettreVeille(bool v) {
  if (v == veille) return;
  veille = v; setCpuFrequencyMhz(v ? 80 : 160);
  Serial.println(v ? "-- veille --" : "-- reveil --");
  led(0, 0, veille ? 0 : 12);
}

bool pret = false;
bool demarrerLecteur() {
  nfc.begin();
  if (!nfc.getFirmwareVersion()) return false;
  nfc.SAMConfig();
  nfc.setPassiveActivationRetries(0x10);
  return true;
}

// Lit et déchiffre les 3 premiers secteurs (tout ce qui sert tient dedans).
bool dechiffrer(uint8_t *uid, uint8_t n, uint8_t bl[12][16]) {
  uint8_t cles[96]; calculerCles(uid, n, cles);
  for (int s = 0; s < 3; s++) {
    if (!nfc.mifareclassic_AuthenticateBlock(uid, n, s * 4, 0, cles + 6 * s)) return false;
    for (int b = 0; b < 3; b++) if (!nfc.mifareclassic_ReadDataBlock(s * 4 + b, bl[s * 4 + b])) return false;
  }
  return true;
}

void afficher(const String &uid, uint8_t bl[12][16]) {
  Serial.println();
  Serial.println("=== Bobine Bambu Lab ===");
  Serial.println("UID          : " + uid);
  Serial.println("Materiau     : " + texte(bl[1] + 8, 8));
  Serial.println("Type         : " + texte(bl[2], 16));
  Serial.println("Detail       : " + texte(bl[4], 16));
  Serial.println("Couleur      : #" + hexa(bl[5], 3));
  Serial.println("Poids (g)    : " + String(bl[5][4] | (bl[5][5] << 8)));
  Serial.println("ID de bobine : " + hexa(bl[9], 16)); // commun aux 2 puces d'une même bobine
  Serial.println("========================");
}

void setup() {
  Serial.begin(115200);
  Serial.setTxTimeoutMs(0);     // ne jamais attendre un PC absent
  delay(300);
  Serial.println("Lecteur de bobine Bambu Lab (devlabo) — pose une bobine.");
  led(25, 12, 0);               // orange au démarrage
}

String posee;                    // puce déjà lue, posée en ce moment
uint32_t activite = 0, vue = 0, controle = 0, ledFin = 0;
int rates = 0;

void loop() {
  uint32_t t = millis();

  // PN532 absent ou planté : on le (re)démarre.
  if (!pret || (posee == "" && t - controle > 30000)) {
    controle = t; pret = demarrerLecteur();
    if (!pret) { Serial.println("PN532 absent — verifie le cablage et les interrupteurs SPI (1=0, 2=1)."); led(25, 0, 0); delay(1000); return; }
    led(0, 0, 12);              // bleu = prêt
  }
  if (ledFin && t > ledFin) { ledFin = 0; led(0, 0, veille ? 0 : 12); }

  uint8_t uid[10], n = 0, bl[12][16];
  if (!nfc.readPassiveTargetID(PN532_MIFARE_ISO14443A, uid, &n, 300)) {
    if (posee != "" && millis() - vue > (veille ? 3500 : 1500)) { posee = ""; Serial.println("(bobine retiree)"); }
    if (millis() - vue > 1500) rates = 0;
    if (millis() - activite > VEILLE_APRES) mettreVeille(true);
    if (veille) { couperAntenne(); delay(850); } else delay(60);
    return;
  }
  vue = millis(); controle = vue;
  String id = hexa(uid, n);
  if (id == posee) {             // bobine oubliée sur le socle : on dort quand même
    if (millis() - activite > VEILLE_APRES) { mettreVeille(true); couperAntenne(); delay(850); } else delay(200);
    return;
  }
  mettreVeille(false); activite = millis();
  led(25, 18, 0);                // jaune = lecture

  bool lu = (n == 4) && dechiffrer(uid, n, bl);
  if (!lu && n == 4 && ++rates < 10) { delay(80); return; }  // la bobine bouge : on retente
  rates = 0;

  if (lu) { afficher(id, bl); led(0, 45, 0); }               // vert = lu
  else    { Serial.println("Puce " + id + " : lecture impossible (pas une puce Bambu ?)."); led(40, 0, 0); } // rouge

  posee = id; vue = millis();
  ledFin = millis() + 4000;
}
