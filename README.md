# piano-roblox

Source + auto-deploy untuk map Roblox **ANOMALY RUSH**
(universe 9526313082, place 106831911604720).

## Cara kerja

- Proyek Rojo: `default.project.json` + `src/` (Luau) + `assets/`.
  World (terrain, pohon, struktur) di-generate server-side oleh
  `src/server/` saat server mulai.
- Setiap push ke `main` yang menyentuh `src/`, `assets/`, atau
  `default.project.json` memicu GitHub Actions (`.github/workflows/deploy.yml`):
  build pakai Rojo 7.5.1, lalu publish ke Roblox via Open Cloud.
- Bisa juga dijalankan manual: tab **Actions → Deploy to Roblox → Run workflow**.

## Syarat

Repo secret **ROBLOX_API_KEY** harus terisi (Settings → Secrets and
variables → Actions) dengan Open Cloud API key yang punya scope
`universe-places:write` untuk universe 9526313082.
Tanpa secret ini, langkah publish di Actions akan gagal.
