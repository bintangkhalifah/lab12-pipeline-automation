# Lab 12: Otomatisasi Data Pipeline

Nama: Bintang Khalifa Hadianto  
NIM: 24/534951/TK/59312

Di Practice 10, semua proses ada dalam satu script Python: membaca CSV, membersihkan data dengan pandas, membuat star schema di DuckDB, mengecek kualitas data, lalu mencetak laporan. Script itu bisa jalan, tapi harus dijalankan manual. Kalau ada error, kita juga harus membaca seluruh script untuk mencari sumbernya.

Di lab ini pipeline yang sama dibuat ulang memakai tools yang umum dipakai di industri.

| Pekerjaan | Practice 10 | Lab 12 | Tool |
|---|---|---|---|
| Extract dan Load | `pd.read_csv` dan `con.register` | `scripts/extract_load.py` ke tabel `raw.*` | Python, DuckDB |
| Membersihkan data | `strip`, `title`, `to_numeric`, `drop_duplicates` | `dbt/models/staging/stg_*.sql` | dbt |
| Membuat star schema | SQL di dalam `con.execute(...)` | `dim_*.sql` dan `fact_sales.sql` di `dbt/models/marts` | dbt |
| Cek kualitas data | dictionary `qc = {...}` | test `unique`, `not_null`, `relationships` di `schema.yml` | dbt test |
| Menjalankan pipeline | manual lewat `python etl.py` | terjadwal tiap hari, ada retry dan log | Airflow |
| Environment | tergantung laptop masing-masing | dev container yang sama untuk semua | Docker, Codespaces |

## Alur pipeline

```
 data/raw/*.csv
      │  1. check_source_files   (task Airflow)
      │  2. extract_load         (Python ke DuckDB raw.*)
      ▼
 warehouse/retail.duckdb
   raw.*  ── 3. dbt run ──►  staging.* (view)  ──►  dw.* (star schema dan mart)
      │  4. dbt test             (cek kualitas data)
      │  5. report               (revenue bulanan di log)
      ▼
 Airflow UI: jadwal, status, log, retry
```

## A. Menyiapkan environment (10 menit)

### Opsi 1: GitHub Codespaces (disarankan)

1. Login ke GitHub dengan akun pribadi. Mahasiswa bisa verifikasi di <https://education.github.com> untuk dapat 180 core-hours gratis per bulan.
2. Di repository sumber, klik **Use this template**, lalu **Create a new repository** di akun sendiri.
3. Di repository baru, klik **Code**, buka tab **Codespaces**, lalu **Create codespace on main**.
4. Tunggu sampai muncul `Setup complete`. Pertama kali biasanya 3 sampai 5 menit.
5. Buka terminal baru lewat tombol `+`, lalu jalankan `make help`.

### Opsi 2: laptop sendiri

Install Docker Desktop dan VS Code dengan extension Dev Containers. Buka folder project, lalu pilih **Reopen in Container**. Langkah selanjutnya sama. Opsi ini butuh RAM sekitar 8 GB.

> Kalau sudah selesai, hentikan codespace lewat menu Codespaces, pilih **Stop Current Codespace**. Codespace yang masih menyala tetap memakai jam gratis.

## B. Menjalankan pipeline secara manual (20 menit)

Sebelum diotomatisasi, coba dulu tiap langkahnya satu per satu.

```bash
make el          # Extract dan Load: CSV ke raw.customers, raw.products, raw.sales
make tables      # lihat isi warehouse
make transform   # dbt run: raw ke staging ke dw
make tables      # cek lagi, staging.* dan dw.* sudah muncul
make test        # dbt test: cek kualitas data
```

Pertanyaan:

1. Buka `dbt/models/staging/stg_sales.sql`. Baris SQL mana yang fungsinya sama dengan kode pandas di Practice 10 (`to_datetime`, `fillna(0)`, `drop_duplicates`, dan quantity negatif)?
2. `raw.sales` punya 244 baris, tapi `dw.fact_sales` hanya 241. Ke mana 3 baris sisanya? Buktikan dengan `make sql`, contohnya `make sql Q="SELECT count(*) FROM staging.stg_sales"`.
3. Ada 1 warning di hasil `make test`. Test mana itu, dan kenapa hanya warning, bukan error? Lihat `dbt/models/staging/schema.yml`.
4. `dbt/models/marts/fact_sales.sql` tidak menyebut tabel mana yang harus dibuat duluan. Bagaimana dbt tahu `stg_sales` harus ada sebelum `fact_sales`?

Opsional: jalankan `make docs`, lalu buka port 8081 untuk melihat lineage graph.

## C. Menjalankan pipeline dengan Airflow (30 menit)

```bash
make airflow     # jangan tutup terminal ini, hentikan dengan Ctrl+C
```

Buka tab **Ports**, cari port 8080, lalu klik ikon globe. Tidak perlu password.

1. Cari DAG `retail_pipeline`, lalu aktifkan toggle-nya karena masih paused.
2. Klik **Trigger**. Di tampilan **Graph**, perhatikan task berubah hijau satu per satu: `check_source_files`, `extract_load`, `dbt_run`, `dbt_test`, `report`.
3. Klik task `report`, buka **Logs** untuk melihat tabel revenue bulanan.
4. Klik task `extract_load`, buka **XCom** untuk melihat jumlah baris yang dimuat.
5. Baca `dags/retail_pipeline.py`. Cari jadwal, pengaturan retry, dan baris yang mengatur urutan task (`>>`).

Kalau tidak pakai browser, `make run-dag` bisa menjalankan seluruh DAG sekali lewat terminal.

## D. Skenario otomatisasi (20 menit)

### Skenario 1: ada data baru

Jalankan di terminal kedua.

```bash
make new-day     # sales_2024_07.csv masuk ke data/raw/
```

Trigger DAG lagi. Data Juli 2024 akan ikut diproses tanpa perlu mengubah kode.

### Skenario 2: ada data rusak

```bash
make break       # file berisi customer_id 999 yang tidak terdaftar
```

Trigger DAG, lalu cek task mana yang merah dan test apa yang gagal di log-nya. Task mana yang tidak dijalankan, dan kenapa itu justru bagus?

```bash
make fix         # hapus file rusak, lalu trigger lagi sampai semua hijau
```

Bahan diskusi: saat `dbt_test` gagal, apakah baris rusak sudah terlanjur masuk ke `dw.fact_sales`? Bagaimana cara menahannya sebelum masuk warehouse? Petunjuk: pelajari `dbt build`.

## E. Latihan (tugas rumah)

Masukkan query analitik dari Practice 10 ke dalam pipeline.

1. `dbt/models/marts/mart_sales_region_month.sql`: penjualan per region per bulan (join `dim_customer`).
2. `mart_top5_products_per_category.sql`: 5 produk teratas per kategori dengan `ROW_NUMBER()` atau `QUALIFY`.
3. `mart_revenue_growth.sql`: pertumbuhan revenue bulanan dengan `LAG()`.
4. `mart_top_customers.sql`: customer dengan total belanja tertinggi.
5. Tambahkan satu test di `dbt/models/marts/schema.yml`, misalnya `accepted_values` pada `dim_product.category`.
6. Tambahkan satu task di DAG, misalnya setelah `report`, untuk menyimpan `mart_monthly_revenue` ke `data/export/monthly_revenue.csv`.

Jalankan `make transform test`, trigger DAG, lalu kumpulkan link repository.

## Struktur folder

```
.devcontainer/      konfigurasi environment (image, tool, port)
data/raw/           file sumber yang dibaca pipeline
data/incoming/      data baru untuk skenario 1
data/bad/           data rusak untuk skenario 2
scripts/            extract_load.py dan query.py
dbt/                model staging, marts, dan test
dags/               retail_pipeline.py untuk Airflow
warehouse/          retail.duckdb, dibuat saat pipeline dijalankan
```

## Troubleshooting

| Masalah | Solusi |
|---|---|
| `airflow: command not found` | Tunggu setup selesai atau buka terminal baru |
| `Could not set lock on file ... retail.duckdb` | Tutup program lain yang sedang menulis ke database. Untuk sekadar melihat data, pakai `make sql` |
| DAG tidak muncul | Tunggu 10 detik, lalu cek dengan `airflow dags list-import-errors` |
| Port 8080 kosong | Pastikan `make airflow` masih jalan dan cek error di terminalnya |
| Mau mulai dari awal | `make reset` |

Versi: Python 3.12, Apache Airflow 3.4.0, dbt Core 1.12 dengan dbt-duckdb, DuckDB 2.0
