# Space Combat

Game tembak-menembak luar angkasa bergaya arcade pixel, vertikal, untuk Android (portrait).
Kapal naik terus melewati 8 peta, menghabisi gelombang musuh, lalu bertarung dengan bos di
akhir tiap level. Tidak ada akhir: level terus naik, bos makin besar, skor makin tinggi.

Dibuat dengan **Godot 4.8** (GL Compatibility), seluruh tampilan memakai aset pixel dari
beberapa pack (lihat bagian Aset).

---

## Cara main

| Aksi | Kontrol |
|---|---|
| Gerak kapal | `WASD` / tombol panah, atau sentuh lalu geser di layar |
| Menembak | otomatis (kapal menembak sendiri saat ada musuh hidup) |
| Pause | tombol di kanan atas |

Menu pause berisi **RESUME** (lanjut) dan **MENU** (kembali ke menu utama).
Saat game over muncul **RETRY** dan **MENU**.

---

## Sistem game

### Nyawa, HP, shield

- Nyawa maksimal **3** (`Game.MAX_LIVES`). Nyawa 0 = game over.
- HP maksimal **3**. HP habis = kehilangan 1 nyawa, lalu respawn di bawah tengah setelah 1 detik
  dengan kebal 2 detik.
- Shield maksimal **2**. Satu poin shield menyerap satu serangan; HP baru berkurang setelah shield habis.
- Tabrakan dengan musuh, peluru musuh, atau asteroid = 1 damage.

### Tier kapal

Level menentukan tampilan kapal (`min(level - 1, 3)`): lambung, efek mesin, model senjata, dan
bentuk shield ikut naik tiap level sampai level 4. Proyektil yang keluar juga mengikuti tier.

### Musuh dan gelombang

Satu level terdiri dari beberapa wave, lalu bos.

- Jumlah wave per level = `3 + level`.
- Jumlah musuh wave ke-`w` = `4 + level + w`, muncul berurutan dengan jeda acak 0.3–0.6 detik.
- Wave berikutnya mulai **begitu tidak ada musuh yang tersisa** di layar.
- Stat musuh naik tiap level: HP × `1 + (level-1) × 0.20`, kecepatan × `1 + (level-1) × 0.05`.

| Musuh | Tampilan | HP | Skor | Pola gerak |
|---|---|---|---|---|
| `scout` | Nairan Scout | 1 | 100 | lurus ke bawah |
| `raider` | Nairan Fighter | 2 | 200 | zig-zag |
| `wasp` | Nairan Fighter | 1 | 150 | menukik ke posisi pemain |
| `bomber` | Nairan Bomber | 5 | 400 | lurus + menembak tiap 2.2 dtk |
| `carrier` | Nairan Frigate | 8 | 600 | lurus + menembak tiap 2.6 dtk |
| `drone` | kit `scout_drone` | 1 | 90 | lurus |
| `ram` | kit `ram` | 3 | 200 | menukik |
| `shuriken` | kit `shuriken` | 1 | 120 | zig-zag |
| `watcher` | kit `watcher` | 2 | 160 | zig-zag |
| `gunner` | kit `gun_pod` | 4 | 300 | lurus + menembak tiap 2.0 dtk |
| `corvette` | kit `corvette` | 6 | 500 | lurus + menembak tiap 2.4 dtk |

Musuh yang lolos ke bawah layar akan hilang sendiri (tidak memblokir wave berikutnya).

Selain musuh, asteroid jatuh tiap 3.5 detik. Asteroid bisa ditembak hancur dan melukai pemain
kalau tertabrak.

### Bos dan naik level

Bos muncul setelah wave terakhir. Selama bos hidup, wave berhenti.

| Level | Bos | HP dasar |
|---|---|---|
| 1 | Nairan Fighter | 45 |
| 2 | Nairan Bomber | 75 |
| 3 | Nairan Frigate | 120 |
| 4 | Nairan Battlecruiser | 170 |
| 5+ | Nairan Dreadnought | 220 |

HP bos = HP dasar + `(level - 1) × 60`.

Serangan bos punya 3 fase yang aktif berdasarkan sisa HP (2/3 dan 1/3):

1. 3 peluru menyebar ke arah pemain.
2. 5 peluru menyebar + tembakan samping berkala.
3. 7 peluru menyebar dengan sudut bergeser bergantian.

Pola waktunya: diam 1 detik, tanda peringatan 0.6 detik, lalu menembak.

Saat bos mati:

1. Kapal otomatis pindah ke tengah atas dan layar menggelap.
2. Muncul tulisan **LEVEL N**.
3. Peta berganti, level naik, permainan lanjut tanpa henti.

### Power-up

Musuh yang mati punya peluang menjatuhkan item:

| Item | Efek |
|---|---|
| `health` | +1 HP; kalau HP penuh, berubah jadi +1 nyawa |
| `shield` | +1 shield |
| `extra_life` | +1 nyawa (maksimal 3) |
| `rapid_fire` | tembak cepat selama 6 detik |
| `power_up` | dijatuhkan khusus oleh musuh penembak (30%) |

Peluang drop musuh biasa: `health` 8%, `shield` 7%, `extra_life` 4%, `rapid_fire` 7%.

### Peta

Ada 8 peta di `scripts/maps.gd`, dipakai bergantian sesuai level (`map_at(level)`).
Menu utama menampilkan peta yang sama, berganti tiap 7 detik, jadi peta yang terlihat di menu
pasti muncul di level tertentu.

Tiap peta = zona latar (4 lapis parallax) + dekor planet + jumlah asteroid. Zona yang tersedia:
`nebula_rim`, `gas_giant`, `asteroid_belt`, `dead_station`.

### Skor

Skor bertambah sesuai nilai musuh. Skor tertinggi disimpan di `user://space_combat_hi.txt`
dan ditampilkan di menu (`BEST`) serta HUD (`HI`).

---

## HUD

- Kiri atas: `SCORE`, `HI`, `LIVES`, `LV`.
- Kiri bawah: bar HP (hijau) dan bar shield (biru).
- Atas tengah: bar HP bos (muncul hanya saat bos hidup).
- Kanan atas: tombol pause.
- Tengah: banner `WAVE N`, `LEVEL N`, `PAUSED`, `GAME OVER`.

---

## Struktur project

```
project.godot              konfigurasi Godot (viewport 360x800, portrait)
main.tscn / main.gd        scene game: Base, Background, Hud + wave, bos, transisi level
scenes/menu.tscn/.gd       menu utama
scenes/background.tscn     latar parallax (4 layer + planet + asteroid + awan depan)
scripts/background.gd      pengisi tekstur per peta + tiling sesuai ukuran layar
scenes/player.tscn/.gd     kapal pemain (tier, tembakan, shield, input sentuh)
scenes/enemy.tscn/.gd      musuh (dua varian visual: Nairan dan kit)
scenes/boss.tscn/.gd       bos (roster, fase serangan, flash saat kena)
scenes/bullet, explosion, pickup, asteroid
scenes/hud.tscn/.gd        HUD, dialog pause / game over
scripts/game.gd            autoload: state, skor, nyawa, HP, shield, pickup, spawn
scripts/maps.gd            daftar peta dan lapisan zona
scripts/atlas.gd           pemotong atlas (ui.png, enemies.png, objects.png)
scripts/pixel_text.gd      font bitmap 5x7 jadi node teks
scripts/screen_fit.gd      safe area (notch, gesture bar) dalam satuan game
scripts/sfx.gd             efek suara sintetis (tanpa file audio)
assets/                    semua gambar, atlas, font, dan lisensi
```

Semua node tampilan ada di file `.tscn` supaya bisa dibuka dan dipelajari di editor 2D.
Script hanya mengisi tekstur per peta/level, menghitung ukuran tiling, dan mengatur state.

---

## Menjalankan

1. Buka Godot 4.8 (GL Compatibility).
2. Import folder project ini, lalu tekan **F5**.

Scene utama: `scenes/menu.tscn`.

---

## Export Android

Butuh Android SDK dan JDK. Contoh di Linux:

```bash
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export JAVA_HOME=/usr/lib/jvm/java-25-openjdk-amd64

godot --headless --export-debug "Android" build/space-combat.apk
adb install -r build/space-combat.apk
```

Paket: `com.arief.spacecombat`.

Kalau perubahan `.tscn` tidak muncul di APK, hapus cache konversi scene lalu export ulang:

```bash
rm -rf .godot/exported
```

Penyebabnya: Godot mengubah `.tscn` jadi scene binary saat export, dan **hanya properti yang
`@export` yang ikut disimpan**. Properti script biasa akan hilang di APK.

---

## Catatan teknis

- Resolusi desain **360×800** (9:20). Stretch `canvas_items` + `expand`, jadi layar lain
  (16:9, 20:9, tablet) tetap terisi tanpa celah hitam.
- Latar parallax menutupi seluruh viewport: tiap lapisan memakai `region_rect` setinggi
  layar + satu tinggi tekstur, lalu digeser dan dibungkus per tinggi tekstur.
- HUD memakai kontainer `Safe` yang digeser sesuai safe area (notch atas, gesture bar bawah),
  jadi elemen tidak tertutup potongan layar.
- Grafik memakai atlas yang dipotong saat runtime (`Atlas.strip` / `Atlas.frames`), dan font
  bitmap 5×7 dirender sebagai `TextureRect` per huruf.
- Efek suara dibuat secara sintetis saat startup, tidak ada file audio.
- `.godot/` dan `build/` tidak masuk repo.

---

## Aset

- **Pixel Space Shooter Kit** (`assets/`): sprite, atlas UI, font bitmap, latar. Dibuat
  secara prosedural; lihat `assets/LICENSE.txt` dan `assets/PROVENANCE.md`.
- **Foozle Void** pack: `Foozle_2DS0011_Void_MainShip` (kapal pemain),
  `Foozle_2DS0013_Void_EnemyFleet_2` (musuh dan bos Nairan),
  `Foozle_2DS0015_Void_EnvironmentPack` (planet, asteroid, efek).
  Lisensi mengikuti pack masing-masing.

---

## Catatan / TODO

- Pickup `power_up` sudah ada di tabel drop dan menaikkan `weapon_level`, tetapi tembakan masih
  memakai tier level, jadi efeknya belum terasa.
- Shield penuh saat mengambil item `shield` masih hangus (belum dikonversi ke skor).
