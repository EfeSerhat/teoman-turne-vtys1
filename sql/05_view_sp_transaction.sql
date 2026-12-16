-- =====================================================================
--  05 - View, Stored Procedure ve Transaction
-- =====================================================================
SET NAMES utf8mb4;
USE teoman_turne;

-- ---------------------------------------------------------------------
-- VIEW: Konser özet görünümü (arayüzün ana sayfası bu view'i kullanır)
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS vw_KonserOzet;
CREATE VIEW vw_KonserOzet AS
SELECT  k.KonserID,
        t.TurneAdi,
        k.KonserTarihi,
        k.BaslangicSaati,
        k.Durum,
        m.MekanAdi,
        s.SehirAdi,
        m.Kapasite,
        COALESCE(SUM(b.Durum = 'Aktif'), 0)                                   AS SatilanBilet,
        COALESCE(SUM(CASE WHEN b.Durum = 'Aktif' THEN b.OdenenTutar END), 0)  AS Hasilat,
        m.Kapasite - COALESCE(SUM(b.Durum = 'Aktif'), 0)                      AS KalanKapasite
FROM Konser k
JOIN Turne t               ON t.TurneID    = k.TurneID
JOIN Mekan m               ON m.MekanID    = k.MekanID
JOIN Sehir s               ON s.SehirID    = m.SehirID
LEFT JOIN BiletKategori bk ON bk.KonserID  = k.KonserID
LEFT JOIN Bilet b          ON b.KategoriID = bk.KategoriID
GROUP BY k.KonserID, t.TurneAdi, k.KonserTarihi, k.BaslangicSaati, k.Durum,
         m.MekanAdi, s.SehirAdi, m.Kapasite;

-- ---------------------------------------------------------------------
-- STORED PROCEDURE: Bilet satışı (transaction içinde kontenjan kontrolü)
--   - Kategori satırı FOR UPDATE ile kilitlenir (aynı anda iki satışın
--     son koltuğu birlikte satması engellenir)
--   - Konser satışta değilse veya kontenjan doluysa ROLLBACK + hata
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_BiletSat;
DELIMITER //
CREATE PROCEDURE sp_BiletSat(
    IN  p_KategoriID  INT,
    IN  p_DinleyiciID INT,
    OUT p_BiletID     INT
)
BEGIN
    DECLARE v_Kontenjan INT;
    DECLARE v_Satilan   INT;
    DECLARE v_Fiyat     DECIMAL(10,2);
    DECLARE v_Durum     VARCHAR(15);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT bk.Kontenjan, bk.Fiyat, k.Durum
      INTO v_Kontenjan, v_Fiyat, v_Durum
      FROM BiletKategori bk
      JOIN Konser k ON k.KonserID = bk.KonserID
     WHERE bk.KategoriID = p_KategoriID
       FOR UPDATE;

    IF v_Kontenjan IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bilet kategorisi bulunamadı.';
    END IF;

    IF v_Durum <> 'Satışta' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bu konser için satış açık değil.';
    END IF;

    SELECT COUNT(*) INTO v_Satilan
      FROM Bilet
     WHERE KategoriID = p_KategoriID AND Durum = 'Aktif';

    IF v_Satilan >= v_Kontenjan THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kategori kontenjanı dolu.';
    END IF;

    INSERT INTO Bilet (KategoriID, DinleyiciID, OdenenTutar, Durum)
    VALUES (p_KategoriID, p_DinleyiciID, v_Fiyat, 'Aktif');

    SET p_BiletID = LAST_INSERT_ID();
    COMMIT;
END //
DELIMITER ;

-- ---------------------------------------------------------------------
-- STORED PROCEDURE: Bir konserin setlistini ve şarkı puanlarını getirir
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_KonserSetList;
DELIMITER //
CREATE PROCEDURE sp_KonserSetList(IN p_KonserID INT)
BEGIN
    SELECT  sl.SiraNo,
            sa.SarkiAdi,
            a.AlbumAdi,
            IF(sl.Bis, 'Evet', 'Hayır')   AS Bis,
            COUNT(e.EtkilesimID)          AS OySayisi,
            ROUND(AVG(e.Puan), 2)         AS OrtPuan
    FROM SetList sl
    JOIN Sarki sa ON sa.SarkiID = sl.SarkiID
    JOIN Album a  ON a.AlbumID  = sa.AlbumID
    LEFT JOIN SarkiEtkilesim e ON e.KonserID = sl.KonserID AND e.SarkiID = sl.SarkiID
    WHERE sl.KonserID = p_KonserID
    GROUP BY sl.SiraNo, sa.SarkiAdi, a.AlbumAdi, sl.Bis
    ORDER BY sl.SiraNo;
END //
DELIMITER ;

-- ---------------------------------------------------------------------
-- Kullanım örnekleri
-- ---------------------------------------------------------------------
-- SELECT * FROM vw_KonserOzet WHERE Durum = 'Satışta';
-- CALL sp_BiletSat(31, 12, @yeniBilet);  SELECT @yeniBilet;
-- CALL sp_KonserSetList(1);

-- ---------------------------------------------------------------------
-- TRANSACTION örneği: Bilet değişimi (eski bilet iade + yeni kategoriden
-- yeni bilet). İki işlem birlikte başarılı olmalı ya da hiç olmamalı.
-- ---------------------------------------------------------------------
-- START TRANSACTION;
--   UPDATE Bilet SET Durum = 'İade' WHERE BiletID = 210 AND Durum = 'Aktif';
--   INSERT INTO Bilet (KategoriID, DinleyiciID, OdenenTutar, Durum)
--   SELECT 31, DinleyiciID, (SELECT Fiyat FROM BiletKategori WHERE KategoriID = 31), 'Aktif'
--     FROM Bilet WHERE BiletID = 210;
-- COMMIT;      -- hata olursa: ROLLBACK;
