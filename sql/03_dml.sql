-- =====================================================================
--  03 - DML örnekleri (INSERT, UPDATE, DELETE)
--  02_seed.sql yüklendikten sonra çalıştırılır.
-- =====================================================================
SET NAMES utf8mb4;
USE teoman_turne;

-- DML 1 (INSERT): Yeni bir dinleyici kaydı
INSERT INTO Dinleyici (Ad, Soyad, Cinsiyet, Eposta, Telefon, DogumYili, SehirID)
VALUES ('Zehra', 'Karaca', 'K', 'zehra.karaca@mail.com', '05321234567', 2001,
        (SELECT SehirID FROM Sehir WHERE SehirAdi = 'Ankara'));

-- DML 2 (INSERT): 2027 Bahar Turnesi Ankara konseri için bilet kategorileri
INSERT INTO BiletKategori (KonserID, KategoriAdi, Fiyat, Kontenjan)
VALUES (13, 'Ön Saha',     2000.00,  450),
       (13, 'Tribün',      1400.00,  750),
       (13, 'Genel Giriş', 1000.00, 1800);

-- DML 3 (UPDATE): Planlanan konseri satışa aç
UPDATE Konser
   SET Durum = 'Satışta'
 WHERE KonserID = 13 AND Durum = 'Planlandı';

-- DML 4 (UPDATE): Satıştaki konserlerin "Ön Saha" biletlerine %10 zam
UPDATE BiletKategori bk
  JOIN Konser k ON k.KonserID = bk.KonserID
   SET bk.Fiyat = ROUND(bk.Fiyat * 1.10, 2)
 WHERE k.Durum = 'Satışta'
   AND bk.KategoriAdi = 'Ön Saha';

-- DML 5 (UPDATE): Bir biletin iade edilmesi
UPDATE Bilet
   SET Durum = 'İade'
 WHERE BiletID = 5 AND Durum = 'Aktif';

-- DML 6 (DELETE): Yorum alanı boş olan 1 puanlık etkileşimlerin temizlenmesi
DELETE FROM SarkiEtkilesim
 WHERE Puan = 1 AND Yorum IS NULL;

-- DML 7 (DELETE): Hiç bilet almamış olan test dinleyicisinin silinmesi
DELETE FROM Dinleyici
 WHERE Eposta = 'zehra.karaca@mail.com'
   AND DinleyiciID NOT IN (SELECT DinleyiciID FROM Bilet);
