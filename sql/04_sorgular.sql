-- =====================================================================
--  04 - İleri seviye SELECT sorguları (JOIN + Aggregate + GROUP BY + HAVING)
-- =====================================================================
SET NAMES utf8mb4;
USE teoman_turne;

-- ---------------------------------------------------------------------
-- Sorgu 1: Konser bazında doluluk oranı ve hasılat
-- (Konser, Mekan, Sehir, BiletKategori, Bilet - 5 tablo)
-- Hasılatı 15.000 TL ve üzeri olan konserler, doluluk oranıyla birlikte
-- ---------------------------------------------------------------------
SELECT  k.KonserID,
        k.KonserTarihi,
        m.MekanAdi,
        s.SehirAdi,
        m.Kapasite,
        COUNT(b.BiletID)                                   AS SatilanBilet,
        SUM(b.OdenenTutar)                                 AS Hasilat,
        ROUND(100.0 * COUNT(b.BiletID) / m.Kapasite, 2)    AS DolulukYuzde
FROM Konser k
JOIN Mekan m          ON m.MekanID    = k.MekanID
JOIN Sehir s          ON s.SehirID    = m.SehirID
JOIN BiletKategori bk ON bk.KonserID  = k.KonserID
JOIN Bilet b          ON b.KategoriID = bk.KategoriID AND b.Durum = 'Aktif'
GROUP BY k.KonserID, k.KonserTarihi, m.MekanAdi, s.SehirAdi, m.Kapasite
HAVING SUM(b.OdenenTutar) >= 15000
ORDER BY DolulukYuzde DESC;

-- ---------------------------------------------------------------------
-- Sorgu 2: Şehir bazında toplam gelir, ortalama bilet fiyatı,
-- en ucuz / en pahalı satış (toplam geliri 20.000 TL üzeri şehirler)
-- (Sehir, Mekan, Konser, BiletKategori, Bilet - 5 tablo)
-- ---------------------------------------------------------------------
SELECT  s.SehirAdi,
        COUNT(DISTINCT k.KonserID)       AS KonserSayisi,
        COUNT(b.BiletID)                 AS SatilanBilet,
        SUM(b.OdenenTutar)               AS ToplamGelir,
        ROUND(AVG(b.OdenenTutar), 2)     AS OrtalamaFiyat,
        MIN(b.OdenenTutar)               AS EnDusukFiyat,
        MAX(b.OdenenTutar)               AS EnYuksekFiyat
FROM Sehir s
JOIN Mekan m          ON m.SehirID    = s.SehirID
JOIN Konser k         ON k.MekanID    = m.MekanID
JOIN BiletKategori bk ON bk.KonserID  = k.KonserID
JOIN Bilet b          ON b.KategoriID = bk.KategoriID
WHERE b.Durum = 'Aktif'
GROUP BY s.SehirAdi
HAVING SUM(b.OdenenTutar) > 20000
ORDER BY ToplamGelir DESC;

-- ---------------------------------------------------------------------
-- Sorgu 3: Dinleyicilerin en beğendiği şarkılar
-- En az 20 oy almış şarkılar, ortalama puana göre
-- (Sarki, Album, SetList, SarkiEtkilesim - 4 tablo)
-- ---------------------------------------------------------------------
SELECT  sa.SarkiAdi,
        a.AlbumAdi,
        a.CikisYili,
        COUNT(DISTINCT sl.KonserID)  AS CalindigiKonser,
        COUNT(e.EtkilesimID)         AS OySayisi,
        ROUND(AVG(e.Puan), 2)        AS OrtalamaPuan,
        SUM(e.Puan = 5)              AS BesYildizSayisi
FROM Sarki sa
JOIN Album a           ON a.AlbumID   = sa.AlbumID
JOIN SetList sl        ON sl.SarkiID  = sa.SarkiID
JOIN SarkiEtkilesim e  ON e.KonserID  = sl.KonserID AND e.SarkiID = sl.SarkiID
GROUP BY sa.SarkiID, sa.SarkiAdi, a.AlbumAdi, a.CikisYili
HAVING COUNT(e.EtkilesimID) >= 20
ORDER BY OrtalamaPuan DESC, OySayisi DESC;

-- ---------------------------------------------------------------------
-- Sorgu 4: Sadık dinleyiciler - en az 4 farklı konsere bilet alanlar
-- (Dinleyici, Sehir, Bilet, BiletKategori, Konser - 5 tablo)
-- ---------------------------------------------------------------------
SELECT  d.DinleyiciID,
        CONCAT(d.Ad, ' ', d.Soyad)        AS Dinleyici,
        sh.SehirAdi                       AS YasadigiSehir,
        COUNT(DISTINCT k.KonserID)        AS GittigiKonser,
        SUM(b.OdenenTutar)                AS ToplamHarcama,
        MIN(k.KonserTarihi)               AS IlkKonser,
        MAX(k.KonserTarihi)               AS SonKonser
FROM Dinleyici d
JOIN Sehir sh         ON sh.SehirID    = d.SehirID
JOIN Bilet b          ON b.DinleyiciID = d.DinleyiciID AND b.Durum = 'Aktif'
JOIN BiletKategori bk ON bk.KategoriID = b.KategoriID
JOIN Konser k         ON k.KonserID    = bk.KonserID
GROUP BY d.DinleyiciID, d.Ad, d.Soyad, sh.SehirAdi
HAVING COUNT(DISTINCT k.KonserID) >= 4
ORDER BY GittigiKonser DESC, ToplamHarcama DESC;

-- ---------------------------------------------------------------------
-- Sorgu 5: Albümlerin sahnedeki ağırlığı - her albümden setlistlerde
-- kaç kez şarkı çalındığı (en az 10 kez çalınan albümler)
-- (Album, Sarki, SetList, Konser, Turne - 5 tablo)
-- ---------------------------------------------------------------------
SELECT  a.AlbumAdi,
        a.CikisYili,
        COUNT(*)                                  AS CalinmaSayisi,
        COUNT(DISTINCT sl.KonserID)               AS KonserSayisi,
        COUNT(DISTINCT t.TurneID)                 AS TurneSayisi,
        ROUND(AVG(sl.SiraNo), 1)                  AS OrtSiraNo,
        SUM(sl.Bis)                               AS BisteCalinma
FROM Album a
JOIN Sarki sa   ON sa.AlbumID  = a.AlbumID
JOIN SetList sl ON sl.SarkiID  = sa.SarkiID
JOIN Konser k   ON k.KonserID  = sl.KonserID
JOIN Turne t    ON t.TurneID   = k.TurneID
GROUP BY a.AlbumID, a.AlbumAdi, a.CikisYili
HAVING COUNT(*) >= 10
ORDER BY CalinmaSayisi DESC;
