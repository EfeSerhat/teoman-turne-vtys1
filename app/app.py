"""
Teoman Konser Turnesi Yönetim Sistemi - Web Arayüzü
Flask + PyMySQL. Veriye erişimin tamamı ham SQL sorguları, view ve
stored procedure çağrılarıyla yapılır (ORM kullanılmaz).

Çalıştırma:
    pip install -r requirements.txt
    python app.py          ->  http://127.0.0.1:5000
Bağlantı ayarları ortam değişkenleriyle değiştirilebilir:
    DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME
"""
import os
import re
from pathlib import Path

import pymysql
from flask import Flask, flash, redirect, render_template, request, url_for

app = Flask(__name__)
app.secret_key = "vtys-teoman-turne"

DB_AYAR = dict(
    host=os.getenv("DB_HOST", "localhost"),
    port=int(os.getenv("DB_PORT", "3306")),
    user=os.getenv("DB_USER", "teoman"),
    password=os.getenv("DB_PASSWORD", "teoman123"),
    database=os.getenv("DB_NAME", "teoman_turne"),
    charset="utf8mb4",
    cursorclass=pymysql.cursors.DictCursor,
    autocommit=True,
)


def baglan():
    return pymysql.connect(**DB_AYAR)


def sorgu(sql, params=None):
    """SELECT çalıştırır, satırları (dict listesi) döndürür."""
    with baglan() as con, con.cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchall()


def calistir(sql, params=None):
    """INSERT/UPDATE/DELETE çalıştırır, etkilenen satır sayısını döndürür."""
    with baglan() as con, con.cursor() as cur:
        return cur.execute(sql, params)


# --- Rapor sorguları sql/04_sorgular.sql dosyasından okunur -----------------
def raporlari_yukle():
    yol = Path(__file__).resolve().parent.parent / "sql" / "04_sorgular.sql"
    metin = yol.read_text(encoding="utf-8")
    raporlar = []
    for blok in re.split(r"\n(?=-- -+\n-- Sorgu \d+:)", metin)[1:]:
        baslik = re.search(r"-- Sorgu (\d+): (.+)", blok)
        aciklama = " ".join(
            l[3:].strip() for l in blok.splitlines()[2:]
            if l.startswith("-- ") and not l.startswith("-- ---"))
        sql = "\n".join(l for l in blok.splitlines() if not l.startswith("--")).strip().rstrip(";")
        raporlar.append(dict(no=int(baslik.group(1)), baslik=baslik.group(2).strip(),
                             aciklama=aciklama, sql=sql))
    return raporlar


RAPORLAR = raporlari_yukle()


# --- Sayfalar ------------------------------------------------------------------
@app.route("/")
def ana_sayfa():
    konserler = sorgu("SELECT * FROM vw_KonserOzet ORDER BY KonserTarihi")
    ozet = sorgu("""
        SELECT (SELECT COUNT(*) FROM Konser)                          AS KonserSayisi,
               (SELECT COUNT(*) FROM Dinleyici)                       AS DinleyiciSayisi,
               (SELECT COUNT(*) FROM Bilet WHERE Durum = 'Aktif')     AS AktifBilet,
               (SELECT COALESCE(SUM(OdenenTutar), 0) FROM Bilet WHERE Durum = 'Aktif') AS ToplamHasilat
    """)[0]
    return render_template("index.html", konserler=konserler, ozet=ozet)


@app.route("/konser/<int:konser_id>")
def konser_detay(konser_id):
    konser = sorgu("SELECT * FROM vw_KonserOzet WHERE KonserID = %s", (konser_id,))
    if not konser:
        flash("Konser bulunamadı.", "hata")
        return redirect(url_for("ana_sayfa"))
    kategoriler = sorgu("""
        SELECT bk.KategoriID, bk.KategoriAdi, bk.Fiyat, bk.Kontenjan,
               COUNT(b.BiletID) AS Satilan,
               bk.Kontenjan - COUNT(b.BiletID) AS Kalan
        FROM BiletKategori bk
        LEFT JOIN Bilet b ON b.KategoriID = bk.KategoriID AND b.Durum = 'Aktif'
        WHERE bk.KonserID = %s
        GROUP BY bk.KategoriID, bk.KategoriAdi, bk.Fiyat, bk.Kontenjan
        ORDER BY bk.Fiyat DESC""", (konser_id,))
    setlist = sorgu("CALL sp_KonserSetList(%s)", (konser_id,))
    son_biletler = sorgu("""
        SELECT b.BiletID, CONCAT(d.Ad, ' ', d.Soyad) AS Dinleyici, bk.KategoriAdi,
               b.OdenenTutar, b.SatisTarihi, b.Durum
        FROM Bilet b
        JOIN Dinleyici d      ON d.DinleyiciID = b.DinleyiciID
        JOIN BiletKategori bk ON bk.KategoriID = b.KategoriID
        WHERE bk.KonserID = %s
        ORDER BY b.SatisTarihi DESC LIMIT 8""", (konser_id,))
    dinleyiciler = sorgu("SELECT DinleyiciID, Ad, Soyad FROM Dinleyici ORDER BY Ad, Soyad")
    return render_template("konser.html", k=konser[0], kategoriler=kategoriler, setlist=setlist,
                           son_biletler=son_biletler, dinleyiciler=dinleyiciler)


@app.route("/bilet/sat", methods=["POST"])
def bilet_sat():
    konser_id = int(request.form["konser_id"])
    try:
        with baglan() as con, con.cursor() as cur:
            cur.execute("CALL sp_BiletSat(%s, %s, @yeni)",
                        (int(request.form["kategori_id"]), int(request.form["dinleyici_id"])))
            cur.execute("SELECT @yeni AS BiletID")
            yeni = cur.fetchone()["BiletID"]
        flash(f"Bilet satıldı. Bilet No: {yeni}", "ok")
    except pymysql.MySQLError as e:
        flash(f"Satış yapılamadı: {e.args[1] if len(e.args) > 1 else e}", "hata")
    return redirect(url_for("konser_detay", konser_id=konser_id))


@app.route("/bilet/<int:bilet_id>/iade", methods=["POST"])
def bilet_iade(bilet_id):
    n = calistir("UPDATE Bilet SET Durum = 'İade' WHERE BiletID = %s AND Durum = 'Aktif'", (bilet_id,))
    flash("Bilet iade edildi." if n else "Bilet zaten iade edilmiş.", "ok" if n else "hata")
    return redirect(request.referrer or url_for("ana_sayfa"))


@app.route("/dinleyiciler", methods=["GET", "POST"])
def dinleyiciler():
    if request.method == "POST":
        f = request.form
        try:
            calistir("""INSERT INTO Dinleyici (Ad, Soyad, Cinsiyet, Eposta, Telefon, DogumYili, SehirID)
                        VALUES (%s, %s, %s, %s, %s, %s, %s)""",
                     (f["ad"].strip(), f["soyad"].strip(), f.get("cinsiyet") or None, f["eposta"].strip(),
                      f.get("telefon") or None, f.get("dogum") or None, f.get("sehir") or None))
            flash("Dinleyici eklendi.", "ok")
        except pymysql.MySQLError as e:
            flash(f"Kayıt eklenemedi: {e.args[1] if len(e.args) > 1 else e}", "hata")
        return redirect(url_for("dinleyiciler"))
    ara = request.args.get("ara", "").strip()
    liste = sorgu("""
        SELECT d.DinleyiciID, d.Ad, d.Soyad, d.Eposta, s.SehirAdi,
               COUNT(b.BiletID) AS BiletSayisi,
               COALESCE(SUM(b.OdenenTutar), 0) AS Harcama
        FROM Dinleyici d
        LEFT JOIN Sehir s ON s.SehirID = d.SehirID
        LEFT JOIN Bilet b ON b.DinleyiciID = d.DinleyiciID AND b.Durum = 'Aktif'
        WHERE CONCAT(d.Ad, ' ', d.Soyad, ' ', d.Eposta) LIKE %s
        GROUP BY d.DinleyiciID, d.Ad, d.Soyad, d.Eposta, s.SehirAdi
        ORDER BY Harcama DESC""", (f"%{ara}%",))
    sehirler = sorgu("SELECT SehirID, SehirAdi FROM Sehir ORDER BY SehirAdi")
    return render_template("dinleyiciler.html", liste=liste, sehirler=sehirler, ara=ara)


@app.route("/dinleyici/<int:din_id>/sil", methods=["POST"])
def dinleyici_sil(din_id):
    try:
        calistir("DELETE FROM Dinleyici WHERE DinleyiciID = %s", (din_id,))
        flash("Dinleyici silindi.", "ok")
    except pymysql.MySQLError:
        flash("Bileti olan dinleyici silinemez (yabancı anahtar kısıtı).", "hata")
    return redirect(url_for("dinleyiciler"))


@app.route("/raporlar")
@app.route("/raporlar/<int:no>")
def raporlar(no=1):
    rapor = next((r for r in RAPORLAR if r["no"] == no), RAPORLAR[0])
    satirlar = sorgu(rapor["sql"])
    return render_template("raporlar.html", raporlar=RAPORLAR, rapor=rapor, satirlar=satirlar)


if __name__ == "__main__":
    app.run(debug=True)
