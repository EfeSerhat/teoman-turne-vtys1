# Teoman Konser Turnesi Yönetim Veritabanı

BLM3001 Veritabanı Yönetim Sistemleri (2026–2027 Güz) dönem projesi — Grup 18 (Batuhan Çıtak, Efe Serhat Erek).

Depo: https://github.com/EfeSerhat/teoman-turne-vtys1

Teoman'ın konser turnelerini yönetmek için hazırlanmış ilişkisel bir veritabanı ve bu veritabanını kullanan bir web arayüzü. Veritabanında turneler, konserler, mekanlar ve kapasiteleri, bilet kategorileri ve satışlar, albüm/şarkı kataloğu, konser setlistleri ve dinleyicilerin şarkılara verdiği puanlar tutulur.

## Klasör yapısı

```
sql/
  01_ddl.sql                  CREATE / ALTER: 11 tablo, PK-FK-CHECK-UNIQUE kısıtları
  02_seed.sql                 Örnek (temsili) veriler
  03_dml.sql                  INSERT / UPDATE / DELETE örnekleri
  04_sorgular.sql             5 ileri seviye sorgu (JOIN + aggregate + GROUP BY + HAVING)
  05_view_sp_transaction.sql  vw_KonserOzet, sp_BiletSat, sp_KonserSetList, transaction örneği
app/
  app.py                      Flask uygulaması (yalnızca ham SQL / view / CALL, ORM yok)
  templates/                  HTML şablonları
  requirements.txt
docs/
  ER_Diyagrami.png            ER diyagramı (Graphviz kaynağı: ER_Diyagrami.dot)
  ekran_goruntuleri/          Sorgu çıktıları ve arayüz ekran görüntüleri
  171423010_BatuhanCitak_VTYS_ProjeFinalRaporu_18.pdf
```

## Kurulum

Gerekenler: MySQL 8.x (veya MariaDB 10.6+) ve Python 3.10+.

1. Veritabanını oluşturun (sıra önemlidir):

   ```bash
   mysql -u root -p --default-character-set=utf8mb4 < sql/01_ddl.sql
   mysql -u root -p --default-character-set=utf8mb4 < sql/02_seed.sql
   mysql -u root -p --default-character-set=utf8mb4 < sql/03_dml.sql
   mysql -u root -p --default-character-set=utf8mb4 < sql/05_view_sp_transaction.sql
   ```

   MySQL Workbench kullanıyorsanız dosyaları aynı sırayla açıp çalıştırmanız yeterli.

2. Uygulama için bir kullanıcı oluşturun (veya kendi kullanıcınızı ortam değişkenleriyle verin):

   ```sql
   CREATE USER 'teoman'@'localhost' IDENTIFIED BY 'teoman123';
   GRANT ALL PRIVILEGES ON teoman_turne.* TO 'teoman'@'localhost';
   ```

3. Arayüzü çalıştırın:

   ```bash
   cd app
   pip install -r requirements.txt
   python app.py
   ```

   Tarayıcıda http://127.0.0.1:5000 adresini açın.

   Bağlantı ayarları ortam değişkenleriyle değiştirilebilir: `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`.

## Arayüz ekranları

- **Konserler:** özet kartları ve `vw_KonserOzet` view'inden konser takvimi
- **Konser detayı:** bilet kategorileri, `sp_BiletSat` ile bilet satışı (transaction), iade, `sp_KonserSetList` ile setlist ve puanlar
- **Dinleyiciler:** ekleme (INSERT), arama, silme (DELETE)
- **SQL Raporları:** `04_sorgular.sql` içindeki 5 sorgunun kodu ve sonucu

Not: Veritabanındaki kayıtlar sistemi test etmek için hazırlanmış temsili verilerdir.
