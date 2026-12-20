# ABU LENTERA — Reruntuhan Tudor (Godot 4.7)

Fan game non-komersial Lord of the Mysteries. ARPG isometrik: pathway **Red Priest** di
Reruntuhan Tudor. Sequence 9 **Hunter** (senapan, Hunter Trap, Hunter Senses — tanpa api) →
Sequence 8 **Provoker** (Provoke) → Sequence 7 **Pyromaniac** (Fire Raven + Fire Wall baru
terbuka; **api hanya Seq.7**, terkunci keras di Seq.9/8).

Port mekanik web v5 (`../abu-lentera/`, tidak diubah) ke Godot 4.7.2.

**Main di browser: https://gareui.github.io/abu-lentera-godot/**
(GitHub Pages dari `docs/`; web v5 lama tetap di repo `gareui/abu-lentera`.)
Riset: `~/memory/topics/abu-lentera-research.md` (PoE/Diablo + LOTM).

## Main
- **Landscape wajib** (portrait = layar PUTAR HP, game pause).
- **Analog kiri floating**, magnitude = kecepatan (dorong pelan = mengendap pelan).
  Sentuh lantai tidak menggerakkan karakter.
- **Tombol kanan** berikon seragam: ◎ TEMBAK (**tahan** untuk tembak terus, auto-aim
  musuh terdekat yang terlihat/LOS), ✕ Trap, ◉ Senses, ! Provoke (Seq.8),
  ▲ Api (Seq.7), ♥ Flask. ❚❚ pause (lanjut / ulang run / pulang), Tas + Seq kanan atas.
- PC: WASD/panah, tahan Space/J tembak, 1–4 skill, R flask, E interaksi, I tas,
  C karakter, Esc/P pause. Drop terambil otomatis saat diinjak.

## Isi (siklus 3 final)
- **AI**: musuh hanya aggro bila melihat (LOS) / sangat dekat / terprovoke; tanpa LOS
  mereka mengikuti flow-field BFS mengelilingi dinding, dengan separation anti-menumpuk.
  Cultist hanya menembak bila ada LOS. Musuh di balik dinding tidak terlihat (fog),
  kecuali Hunter Senses aktif.
- **Hunter Senses berguna**: 6 dtk — musuh + loot langka terlihat menembus dinding
  (garis jejak + titik merah/kuning di minimap), wilayah minimap terungkap lebih luas,
  auto-aim lebih jauh, +crit.
- **Minimap fog-of-war**: hanya tile yang sudah dijelajahi; boss/keluar muncul setelah
  wilayahnya terungkap.
- **Madness nyata**: turun pelan di dungeon; ≥50% bisikan + vignette ungu berdenyut,
  ≥70% phantom halusinasi, ≥85% menyakiti. Pulih cepat di perkemahan/penenang.
  Digestion ("cerna") tampil ringkas: bar amber tipis + % di tepi bawah.
- **Flask charge** maks 3 (●●○ di tombol): +1 dari elite kill / tiap 6 kill / boss di
  50% HP; penuh di perkemahan. Bukan potion bertumpuk.
- **Loot**: beam cahaya + suara prosedural per rarity (rare/unique/support), titik
  minimap. Tap item di Tas → banding per stat **▲ hijau / ▼ merah** vs terpasang,
  tombol **PAKAI / LEBUR** (+Abu). Mata uang tunggal **Abu**.
- **Crafting Abu 2 tombol** di detail item: Tempa Ulang 1 affix (Abu 30),
  Naikkan Rarity (Abu 60). Sealed Artifact (unique) berharga madness saat dipakai.
- **Elite 1 affix = 1 perilaku terbaca** (ikon + nama di kepala): Cepat, Berduri
  (damage balik jarak dekat), Membara (mortar telegraph), Perisai (kubah anti-senapan
  dari luar — masuk atau pakai trap), Pemanggil (+2 prajurit), Meledak (ledakan
  telegraph setelah mati).
- **Boss Roh Ksatria Tudor** 3 fase + **stagger bar**: Provoke (+38) dan trap meledak
  (+42) mengisinya; penuh → berlutut 3 dtk, damage masuk +50%. Pause → Ulang run
  me-reset dungeon + boss.
- **Build-lite**: 1 slot **support** untuk TEMBAK (Berantai/Cepat/Tajam, drop elite,
  pasang dari Tas) + **keystone-lite** gaya Hunter di panel Seq (Pemburu Dekat vs
  Jebakan Sabar). Tanpa passive tree.
- **Kedalaman I–III + Segel (mapping-lite)**: di gerbang timur pilih Kedalaman,
  lalu **1 dari 2 Segel** — ▲ **Segel Api** (cultist banyak, drop support ↑) vs
  ⬡ **Segel Besi** (prajurit/penjaga tebal, Abu ↑) — baru MASUK. Kedalaman II
  terbuka setelah boss I tumbang; **III hanya Pyromaniac Seq.7** (api membuka
  konten) atau boss II tumbang. Lebih dalam = musuh lebih banyak/tebal, loot
  tier ›/››/››› lebih kuat, elite lebih banyak, **elite 2 affix di III**, boss
  950→1311→1672 HP + pola tambahan (summon 3 di II, telegraph rangkap tiga
  fase 3 di III). Palet lantai berubah per Kedalaman (biru-abu → ungu → merah gelap).
  Boss tahan api 30% sampai stagger pertama pecah — pakai trap/provoke dulu.
- **Death penalty ringan**: tumbang → layar TUMBANG, **−10% Abu yang dibawa**,
  bangun di perkemahan; **Simpanan (12 slot) + cerna aman**. Tanpa XP loss.
- **Pacing digestion (acting method)**: cerna dari XP kecil + acting sesuai nama
  Sequence (Senses mengamati, trap kena, Provoke kena, elite/boss tumbang,
  Characteristic +18%). ~1 run penuh Kedalaman I ≈ cerna Seq.9 penuh (Lv3 →
  Provoker); run kedua Seq.8 ≈ Seq.7 di tengah-akhir run → Kedalaman III terbuka.
- Perkemahan pemburu (pulih + Simpanan 12), penjual bahan (stok 3 berputar tiap
  run, tier ikut Kedalaman terpilih), apoteker (flask/penenang),
  gerbang timur MASUK → dungeon 8 ruang prosedural → boss → KELUAR.
  Bahan potion Hunter (madness ↓). Cerna penuh + level cukup (Lv3/Lv6) → naik
  Sequence. Level up pilih 1 dari 3.
  Save otomatis `user://abu-lentera-save.json` (keystone/support/Kedalaman/
  Segel/boss tumbang/kematian).
- **Audio SFX prosedural ringan**: 15 suara ter-cache (tembak/hit/crit/sakit/
  trap/provoke/api Seq.7/senses/flask/UI/gerbang/tumbang/level/stagger/boss),
  nada + noise 22 kHz tanpa file audio; loot beam tetap berbunyi per rarity.
- **Visual prosedural**: dinding prisma iso Tudor (atap + 2 muka, emblem besi hitam),
  palet perkemahan hangat vs reruntuhan dingin biru-abu, depth-sort iso penuh
  (dinding/decor/loot/entitas), siluet per peran — Hunter topi+senapan recoil+lentera
  berayun, penjaga perisai besar, prajurit helm runcing+tombak, cultist hood+tongkat,
  monster bungkuk bercakar, boss zirah+plume+pedang. Tanpa emoji di dunia.
  Suara prosedural (tembak/kena/loot/flask/trap/bisikan), tanpa file audio.

## Struktur
- `project.godot`, `scenes/main.tscn` (scene tipis; dunia dibangun prosedural)
- `scripts/main.gd` — dunia isometrik, combat, AI, panel, suara, autotest/screenshot
- `scripts/player_state.gd` — Sequence/digestion/madness/spirituality, gating skill
- `scripts/loot.gd` — rarity/affix/socket/crafting/support · `scripts/dungeon_gen.gd` —
  perkemahan+dungeon+LOS+flow-field BFS
- `scripts/enemy.gd` — musuh/elite/boss · `scripts/hud.gd` + `minimap.gd` — UI diet teks
- `scripts/save_game.gd` · `test/test_logic.gd`

## Verifikasi (20 Des 2026 siklus 3, Godot 4.7.2 headless)
```bash
G=~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64
$G --headless --path . -s test/test_logic.gd     # TEST PASS (kanon Seq, loot, BFS 20/20, LOS, flow, crafting, affix, support, Kedalaman/Segel/tier)
$G --headless --path . -- --autotest             # AUTOTEST PASS 43 cek (scene asli + playthrough camp→I/Besi→boss→KELUAR→II/Api,
#   death -10% Abu/simpanan aman, pacing cerna, Seq.7 membuka III, elite 2 affix)
$G --headless --path . --export-release "Web"    # juga "Windows Desktop", "Linux"
./build/linux/AbuLentera.x86_64 --headless -- --autotest   # binary export PASS
```
Screenshot QC: `build/screenshot-camp.png`, `screenshot-dungeon.png`,
`screenshot-boss.png` (III Segel Api, Seq.7), `screenshot-inventory.png` (Xvfb 1280×720).

## Build hasil export
- `build/web/index.html` (+ .wasm/.pck) — sajikan via HTTP server, bukan file://
- `build/windows/AbuLentera.exe` (pck tertanam)
- `build/linux/AbuLentera.x86_64`
- Android: template tersedia di VM, tapi preset belum dibuat (butuh keystore/SDK config).

## Batas jujur
- Visual prosedural bentuk dasar yang diperkaya (bukan sprite art); suara nada
  prosedural sederhana, belum ada musik.
- Belum di-playtest di HP fisik — rasa analog/tombol/hold-fire perlu verdict Klein.
  Web export belum dibuka di browser sungguhan (file + binary Linux terverifikasi jalan).
- Keystone/support sengaja lite (1 slot, 2 gaya). Kedalaman/Segel adalah
  mapping-lite satu reruntuhan (bukan Atlas); belum ada musik, hanya SFX.
- Unity tidak dibuat: Editor/Hub/dotnet/mono tidak ada di VM; Klein memutuskan
  "Godot aja klo unity gabisa".
