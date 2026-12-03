// NXForge: included by present_filters.inc (it shares nvn_mtl.m's statics). See UPSTREAM.md, Thin fork.
// HDR highlights (front.h mtl_present_edr_on; the Mac sidebar's Graphics section, or DM_PRESENT_EDR=on|off with DM_PRESENT_EDR_STRENGTH=0 to 100, 50 by default): the sidebar's switch
// for upstream's HDR output (nvn_mtl.m, HDR output). On, it asks for DM_HDR=1, BT.2446's inverse tone map of the game's SDR picture into the extended linear layer, on a screen with
// extended dynamic range (a MacBook Pro's Liquid Retina XDR, a Pro Display XDR, an HDR monitor); off, DM_HDR=0. A DM_HDR of 2 (Game's HDR) set by the launch environment stays.
// Strength sets how much of the screen's headroom white may take: the tone map's peak is 1 + (headroom - 1) x strength times SDR white (hdr_itm_lhdr). It is an estimate from the
// finished SDR picture, not the game's own light, so white HUD text brightens too. Pixel art keeps the SDR layer (hdr_layer_want).
// Until 0.65 this was NXForge's own curve (a knee at linear 0.6 up to the headroom, capped at 4x)
static _Atomic int g_edr = -1, g_edr_k = -1;   // -1: not read yet
static float hdr_pot_now(void);   // nvn_mtl.m, HDR output: the screen's potential EDR headroom the front end pushed (1 = SDR)
static void edr_env(void) {
    if (g_edr >= 0) return;
    const char *e = getenv("DM_PRESENT_EDR"), *k = getenv("DM_PRESENT_EDR_STRENGTH"); int want = 0;
    if (e && *e) { if (!strcasecmp(e, "on") || !strcmp(e, "1")) want = 1; else if (strcasecmp(e, "off") && strcmp(e, "0")) MLOG("[RED] DM_PRESENT_EDR=%s: on or off; keeping off", e); }
    // a percentage (50), or a fraction with a point (0.50: the settings window's slider, settings.tsv range 0:1)
    int kk = 50;
    if (k && *k) { char *end; double v = strtod(k, &end); if (end != k && !*end && v >= 0 && (strchr(k, '.') ? v <= 1 : v <= 100)) kk = (int)lround(strchr(k, '.') ? v * 100 : v);
                   else MLOG("[RED] DM_PRESENT_EDR_STRENGTH=%s: 0 to 100, or 0.0 to 1.0; keeping 50", k); }
    int none = -1; atomic_compare_exchange_strong(&g_edr_k, &none, kk);
    none = -1;
    if (atomic_compare_exchange_strong(&g_edr, &none, want) && want) {
        const char *h = getenv("DM_HDR");
        if (!(h && *h)) mtl_hdr_set_requested(1);   // an explicit DM_HDR wins
        MLOG("present: HDR highlights on, strength %d (DM_PRESENT_EDR): DM_HDR=%d", (int)g_edr_k, mtl_hdr_requested());
    }
}
int mtl_present_edr_on(void) { edr_env(); return g_edr; }
void mtl_present_edr_set(int on) {
    edr_env(); on = !!on;
    if (atomic_exchange(&g_edr, on) != on) MLOG("present: HDR highlights %s", on ? "on" : "off");
    int r = mtl_hdr_requested();
    if (on && !r) mtl_hdr_set_requested(1);
    else if (!on && r) mtl_hdr_set_requested(0);
}
int mtl_present_edr_strength(void) { edr_env(); return g_edr_k; }
void mtl_present_edr_strength_set(int k) { edr_env(); k = k < 0 ? 0 : k > 100 ? 100 : k; atomic_store(&g_edr_k, k); }
float mtl_present_edr_headroom(void) { float h = hdr_pot_now(); return h < 1 ? 1 : h; }
// hdr_itm_lhdr: the headroom the inverse tone map takes, scaled by strength while the switch is on (with DM_HDR set directly, all of it, as upstream)
static double nxf_edr_headroom(double h) {
    if (mtl_present_edr_on() != 1) return h;
    return 1.0 + (h - 1.0) * (g_edr_k < 0 ? 50 : g_edr_k) / 100.0;
}
