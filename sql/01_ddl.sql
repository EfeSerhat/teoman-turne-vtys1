-- =====================================================================
--  Teoman Konser Turnesi Yönetim Veritabanı
--  01 - DDL (tablo, kısıt ve indeks tanımları)
--  Hedef VTYS: MySQL 8.x / MariaDB 10.6+  (InnoDB, utf8mb4)
-- =====================================================================

SET NAMES utf8mb4;
DROP DATABASE IF EXISTS teoman_turne;
CREATE DATABASE teoman_turne
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_turkish_ci;
USE teoman_turne;

-- ---------------------------------------------------------------------
-- Şehir
-- ---------------------------------------------------------------------
CREATE TABLE Sehir (
    SehirID     INT          NOT NULL AUTO_INCREMENT,
    SehirAdi    VARCHAR(50)  NOT NULL,
    Bolge       VARCHAR(30)  NOT NULL,
    CONSTRAINT PK_Sehir PRIMARY KEY (SehirID),
    CONSTRAINT UQ_Sehir_Adi UNIQUE (SehirAdi)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Mekan (konser alanı) - her mekan bir şehirde bulunur
-- ---------------------------------------------------------------------
CREATE TABLE Mekan (
    MekanID     INT          NOT NULL AUTO_INCREMENT,
    MekanAdi    VARCHAR(100) NOT NULL,
    SehirID     INT          NOT NULL,
    Kapasite    INT          NOT NULL,
    MekanTuru   VARCHAR(30)  NOT NULL DEFAULT 'Açıkhava',
    Adres       VARCHAR(200) NULL,
    CONSTRAINT PK_Mekan PRIMARY KEY (MekanID),
    CONSTRAINT FK_Mekan_Sehir FOREIGN KEY (SehirID) REFERENCES Sehir (SehirID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT CK_Mekan_Kapasite CHECK (Kapasite > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Turne
-- ---------------------------------------------------------------------
CREATE TABLE Turne (
    TurneID         INT          NOT NULL AUTO_INCREMENT,
    TurneAdi        VARCHAR(100) NOT NULL,
    BaslangicTarihi DATE         NOT NULL,
    BitisTarihi     DATE         NOT NULL,
    CONSTRAINT PK_Turne PRIMARY KEY (TurneID),
    CONSTRAINT CK_Turne_Tarih CHECK (BitisTarihi >= BaslangicTarihi)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Konser - bir turneye ve bir mekana bağlıdır
-- ---------------------------------------------------------------------
CREATE TABLE Konser (
    KonserID       INT         NOT NULL AUTO_INCREMENT,
    TurneID        INT         NOT NULL,
    MekanID        INT         NOT NULL,
    KonserTarihi   DATE        NOT NULL,
    BaslangicSaati TIME        NOT NULL DEFAULT '21:00:00',
    Durum          VARCHAR(15) NOT NULL DEFAULT 'Planlandı',
    CONSTRAINT PK_Konser PRIMARY KEY (KonserID),
    CONSTRAINT FK_Konser_Turne FOREIGN KEY (TurneID) REFERENCES Turne (TurneID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_Konser_Mekan FOREIGN KEY (MekanID) REFERENCES Mekan (MekanID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT UQ_Konser_MekanTarih UNIQUE (MekanID, KonserTarihi),
    CONSTRAINT CK_Konser_Durum CHECK (Durum IN ('Planlandı', 'Satışta', 'Tamamlandı', 'İptal'))
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- BiletKategori - bir konserin fiyat/kontenjan kademeleri
-- ---------------------------------------------------------------------
CREATE TABLE BiletKategori (
    KategoriID  INT           NOT NULL AUTO_INCREMENT,
    KonserID    INT           NOT NULL,
    KategoriAdi VARCHAR(30)   NOT NULL,
    Fiyat       DECIMAL(10,2) NOT NULL,
    Kontenjan   INT           NOT NULL,
    CONSTRAINT PK_BiletKategori PRIMARY KEY (KategoriID),
    CONSTRAINT FK_Kategori_Konser FOREIGN KEY (KonserID) REFERENCES Konser (KonserID)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT UQ_Kategori_KonserAd UNIQUE (KonserID, KategoriAdi),
    CONSTRAINT CK_Kategori_Fiyat CHECK (Fiyat >= 0),
    CONSTRAINT CK_Kategori_Kontenjan CHECK (Kontenjan > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Dinleyici (bilet alan kişi)
-- ---------------------------------------------------------------------
CREATE TABLE Dinleyici (
    DinleyiciID INT          NOT NULL AUTO_INCREMENT,
    Ad          VARCHAR(50)  NOT NULL,
    Soyad       VARCHAR(50)  NOT NULL,
    Eposta      VARCHAR(100) NOT NULL,
    Telefon     VARCHAR(15)  NULL,
    DogumYili   SMALLINT     NULL,
    SehirID     INT          NULL,
    KayitTarihi DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Dinleyici PRIMARY KEY (DinleyiciID),
    CONSTRAINT UQ_Dinleyici_Eposta UNIQUE (Eposta),
    CONSTRAINT FK_Dinleyici_Sehir FOREIGN KEY (SehirID) REFERENCES Sehir (SehirID)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT CK_Dinleyici_DogumYili CHECK (DogumYili IS NULL OR DogumYili BETWEEN 1920 AND 2015)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Bilet - bir dinleyicinin bir kategoriden aldığı bilet
-- ---------------------------------------------------------------------
CREATE TABLE Bilet (
    BiletID     INT           NOT NULL AUTO_INCREMENT,
    KategoriID  INT           NOT NULL,
    DinleyiciID INT           NOT NULL,
    SatisTarihi DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    OdenenTutar DECIMAL(10,2) NOT NULL,
    Durum       VARCHAR(10)   NOT NULL DEFAULT 'Aktif',
    CONSTRAINT PK_Bilet PRIMARY KEY (BiletID),
    CONSTRAINT FK_Bilet_Kategori FOREIGN KEY (KategoriID) REFERENCES BiletKategori (KategoriID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_Bilet_Dinleyici FOREIGN KEY (DinleyiciID) REFERENCES Dinleyici (DinleyiciID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT CK_Bilet_Tutar CHECK (OdenenTutar >= 0),
    CONSTRAINT CK_Bilet_Durum CHECK (Durum IN ('Aktif', 'İade'))
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Album
-- ---------------------------------------------------------------------
CREATE TABLE Album (
    AlbumID   INT          NOT NULL AUTO_INCREMENT,
    AlbumAdi  VARCHAR(100) NOT NULL,
    CikisYili SMALLINT     NOT NULL,
    CONSTRAINT PK_Album PRIMARY KEY (AlbumID),
    CONSTRAINT UQ_Album_Adi UNIQUE (AlbumAdi)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Sarki - her şarkı bir albüme aittir
-- ---------------------------------------------------------------------
CREATE TABLE Sarki (
    SarkiID    INT          NOT NULL AUTO_INCREMENT,
    AlbumID    INT          NOT NULL,
    SarkiAdi   VARCHAR(100) NOT NULL,
    SureSaniye SMALLINT     NOT NULL,
    CONSTRAINT PK_Sarki PRIMARY KEY (SarkiID),
    CONSTRAINT FK_Sarki_Album FOREIGN KEY (AlbumID) REFERENCES Album (AlbumID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT CK_Sarki_Sure CHECK (SureSaniye > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- SetList - Konser ile Sarki arasındaki çoka-çok (M:N) ilişki
-- ---------------------------------------------------------------------
CREATE TABLE SetList (
    KonserID INT     NOT NULL,
    SarkiID  INT     NOT NULL,
    SiraNo   TINYINT NOT NULL,
    Bis      BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT PK_SetList PRIMARY KEY (KonserID, SarkiID),
    CONSTRAINT UQ_SetList_Sira UNIQUE (KonserID, SiraNo),
    CONSTRAINT FK_SetList_Konser FOREIGN KEY (KonserID) REFERENCES Konser (KonserID)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT FK_SetList_Sarki FOREIGN KEY (SarkiID) REFERENCES Sarki (SarkiID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT CK_SetList_Sira CHECK (SiraNo > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- SarkiEtkilesim - dinleyicinin konserde çalınan şarkıya verdiği puan
-- (konser + şarkı çifti SetList'te bulunmak zorunda: bileşik FK)
-- ---------------------------------------------------------------------
CREATE TABLE SarkiEtkilesim (
    EtkilesimID INT          NOT NULL AUTO_INCREMENT,
    DinleyiciID INT          NOT NULL,
    KonserID    INT          NOT NULL,
    SarkiID     INT          NOT NULL,
    Puan        TINYINT      NOT NULL,
    Yorum       VARCHAR(255) NULL,
    Tarih       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_SarkiEtkilesim PRIMARY KEY (EtkilesimID),
    CONSTRAINT UQ_Etkilesim UNIQUE (DinleyiciID, KonserID, SarkiID),
    CONSTRAINT FK_Etkilesim_Dinleyici FOREIGN KEY (DinleyiciID) REFERENCES Dinleyici (DinleyiciID)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT FK_Etkilesim_SetList FOREIGN KEY (KonserID, SarkiID) REFERENCES SetList (KonserID, SarkiID)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT CK_Etkilesim_Puan CHECK (Puan BETWEEN 1 AND 5)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- ALTER örnekleri: sorgu performansı için ek indeksler
-- ---------------------------------------------------------------------
ALTER TABLE Konser ADD INDEX IX_Konser_Tarih (KonserTarihi);
ALTER TABLE Bilet  ADD INDEX IX_Bilet_Durum (Durum);
ALTER TABLE Dinleyici ADD COLUMN Cinsiyet CHAR(1) NULL AFTER Soyad;
ALTER TABLE Dinleyici ADD CONSTRAINT CK_Dinleyici_Cinsiyet CHECK (Cinsiyet IN ('E', 'K'));
