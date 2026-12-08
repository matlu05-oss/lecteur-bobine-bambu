// Socle NFC pour bobines Bambu Lab : la bobine se pose à plat, l'épaulement central entre dans son trou,
// on la fait tourner doucement jusqu'à ce que la puce (à 5,5 cm du centre) passe au-dessus du PN532.
// Électronique : ESP32-C3 SuperMini + module PN532 V3 (mode SPI) + LED WS2812, alimentation USB-C.
// devlabo, 01/12/2026. Cotes de la bobine À VÉRIFIER (trou central mesuré = trou_bobine).

/* [Bobine] */
trou_bobine   = 54;    // diamètre du trou central de la bobine (mesuré sur la bobine : 54 mm)
jeu           = 0.8;   // jeu pour que la bobine tourne librement
haut_epaule   = 14;    // hauteur de l'épaulement qui entre dans la bobine
r_puce        = 55;    // distance centre -> puce (5,5 cm du centre)

/* [Socle] */
d_socle  = 172;
h_socle  = 17;         // hauteur sous la plaque (place pour les modules et les fils)
paroi    = 2.4;
plafond  = 1.2;        // épaisseur au-dessus du lecteur : fine pour la portée NFC
couv_ep  = 2;          // épaisseur du couvercle du dessous

/* [Électronique] */
pn_l = 42.7; pn_w = 40.4; pn_prof = 5;      // PN532 V3 + marge pour les composants
esp_l = 22.5; esp_w = 18.2; esp_h = 5;      // ESP32-C3 SuperMini
led_d = 10;                                  // LED WS2812 sur petite carte ronde

// LED : dans la tranche du socle, du côté du lecteur (angle 0 = lecteur)
led_angle = 0;

/* [Réglages fins] */
r_nerv_int  = (trou_bobine - jeu) / 2 + 2;  // bord intérieur des nervures : dégagé du tube pour que l'épaulement passe
canal_cable = 6;                            // hauteur du passage des câbles sous les nervures, le long du fond
jeu_couv    = 0;                             // jeu de la lèvre du couvercle (était 0,3 = trop lâche) : 0 = à forcer, tient ; -0.1 = encore plus dur ; 0.1/0.2 si trop serré

$fn = 120;
e = 0.01;

module socle() {
    difference() {
        union() {
            // coque : disque plein puis évidé par le dessous
            difference() {
                cylinder(d = d_socle, h = h_socle);
                translate([0, 0, -e]) cylinder(d = d_socle - 2 * paroi, h = h_socle - plafond + e);
            }
            // nervures (rigidité du plafond sous le poids de la bobine), loin du lecteur et de l'ESP32.
            // Reculées du tube central (r_nerv_int) pour laisser passer l'épaulement,
            // et surélevées (canal_cable) pour laisser un passage de câbles le long du fond.
            for (a = [60, 120, 240, 300]) rotate(a)
                translate([r_nerv_int, -1, canal_cable]) cube([d_socle / 2 - r_nerv_int - paroi, 2, h_socle - canal_cable - e]);
            // tube central sous l'épaulement
            difference() {
                cylinder(d = trou_bobine - jeu, h = h_socle);
                translate([0, 0, -e]) cylinder(d = trou_bobine - jeu - 2 * paroi, h = h_socle + 2 * e);
            }
            // cadre de maintien du PN532, plaqué contre le plafond
            translate([r_puce, 0, h_socle - plafond - pn_prof]) difference() {
                translate([-pn_l / 2 - 2, -pn_w / 2 - 2, 0]) cube([pn_l + 4, pn_w + 4, pn_prof]);
                translate([-pn_l / 2 - 0.3, -pn_w / 2 - 0.3, -e]) cube([pn_l + 0.6, pn_w + 0.6, pn_prof + 2 * e]);
                // passage des fils côté centre
                translate([-pn_l / 2 - 3, -9, -e]) cube([4, 18, pn_prof + 2 * e]);
            }
            // berceau de l'ESP32-C3, prise USB-C vers le bord (à 180°)
            translate([-(d_socle / 2 - paroi - esp_l / 2 - 1), 0, h_socle - plafond - esp_h]) difference() {
                translate([-esp_l / 2 - 1.6, -esp_w / 2 - 1.6, 0]) cube([esp_l + 3.2, esp_w + 3.2, esp_h]);
                translate([-esp_l / 2 - 0.2, -esp_w / 2 - 0.2, -e]) cube([esp_l + 0.4, esp_w + 0.4, esp_h + 2 * e]);
            }
        }
        // trou central qui reçoit l'épaulement (pièce à part, pour imprimer le socle à l'envers sans supports)
        translate([0, 0, -e]) cylinder(d = trou_bobine - jeu - 2 * paroi, h = h_socle + 2 * e);
        // sortie du câble USB-C dans la paroi
        translate([-d_socle / 2 - 1, -6, h_socle - plafond - esp_h - 3.5]) cube([paroi + 6, 12, 7.5]);
        // fenêtre de la LED : plafond aminci à 0,6 mm (la lumière traverse le PLA blanc)
        // LED dans la TRANCHE, face au lecteur : la bobine (20 cm) couvre tout le dessus du socle (17 cm),
        // donc elle se voit sur le côté. Paroi amincie à 0,6 mm : elle éclaire à travers le PLA.
        rotate(led_angle) translate([d_socle / 2 - paroi - e, 0, h_socle / 2 - 1]) rotate([0, 90, 0]) cylinder(d = led_d, h = paroi - 0.6 + e);
        // petit trait gravé au-dessus pour la repérer éteinte
        rotate(led_angle) translate([d_socle / 2 - 0.4, -6, h_socle / 2 + led_d / 2 + 1.5]) cube([0.4 + e, 12, 0.8]);
        // repère gravé : triangle qui montre où poser la puce
        translate([r_puce, 0, h_socle - 0.6]) linear_extrude(0.6 + e)
            for (p = [[-pn_l / 2 + 4, 0]]) translate(p) polygon([[0, 0], [-5, 4], [-5, -4]]);
        translate([r_puce, 0, h_socle - 0.6]) linear_extrude(0.6 + e) difference() { circle(d = 30); circle(d = 28.4); }
        // logo devlabo gravé, côté opposé (hexagone + >_)
        translate([-r_puce - 6, 0, h_socle - 0.6]) linear_extrude(0.6 + e) rotate(90) logo(22);
    }
}

// épaulement : s'enfonce dans le tube central du socle (5 mm), dépasse de haut_epaule
module epaulement() {
    di = trou_bobine - jeu - 2 * paroi;
    difference() {
        union() {
            cylinder(d = trou_bobine - jeu, h = haut_epaule - 3);
            translate([0, 0, haut_epaule - 3]) cylinder(d1 = trou_bobine - jeu, d2 = trou_bobine - jeu - 6, h = 3);
            translate([0, 0, -5]) cylinder(d = di - 0.3, h = 5 + e);   // tenon
        }
        translate([0, 0, -5 - e]) cylinder(d = di - 0.3 - 2 * 2, h = haut_epaule + 5 + 2 * e);
    }
}

module logo(t) {
    difference() { circle(d = t, $fn = 6); circle(d = t - 3, $fn = 6); }
    // >_
    translate([-t * 0.18, t * 0.02]) polygon([[0, t * 0.12], [t * 0.16, 0], [0, -t * 0.12], [0, -t * 0.07], [t * 0.09, 0], [0, t * 0.07]]);
    translate([t * 0.04, -t * 0.16]) square([t * 0.2, t * 0.06]);
}

// couvercle du dessous : s'emboîte à force (lèvre), 4 logements de patins
module couvercle() {
    di = d_socle - 2 * paroi;
    lip = di - jeu_couv;                      // diamètre extérieur de la lèvre (jeu réglable pour que ça tienne à force)
    difference() {
        union() {
            cylinder(d = d_socle, h = couv_ep);
            translate([0, 0, couv_ep - e]) difference() {
                cylinder(d = lip, h = 3);
                translate([0, 0, -e]) cylinder(d = lip - 3.2, h = 3 + 2 * e);
            }
        }
        for (a = [45, 135, 225, 315]) rotate(a) translate([d_socle / 2 - 16, 0, -e]) cylinder(d = 10.5, h = 1 + e);
        // passage du câble USB-C
        translate([-d_socle / 2 - 1, -6, -e]) cube([paroi + 8, 12, couv_ep + 4]);
    }
}

piece = "les_deux";   // "socle", "les_deux", "impression_socle", "impression_epaulement", "impression_couvercle", "eclate"
if (piece == "socle") socle();
if (piece == "epaulement") epaulement();
if (piece == "couvercle") couvercle();
if (piece == "les_deux") { socle(); translate([0, 0, h_socle]) epaulement(); }
if (piece == "eclate") { socle(); translate([0, 0, h_socle + 25]) epaulement(); translate([0, 0, -35]) couvercle(); }
// à plat pour l'impression, sans supports : le socle se retourne (le dessus sur le plateau)
if (piece == "impression_socle") translate([0, 0, h_socle]) rotate([180, 0, 0]) socle();
if (piece == "impression_epaulement") translate([0, 0, 5]) epaulement();
if (piece == "impression_couvercle") couvercle();
