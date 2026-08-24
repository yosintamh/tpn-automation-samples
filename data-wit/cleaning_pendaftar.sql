--Membuat tabel untuk data kotor
CREATE TABLE witgen8_raw (
nama_lengkap text,
nomor_whatsapp text,
alamat_email text,
jenis_kelamin text,
usia text,
informasi_disabilitas text,
asal_instansi text,
jenjang_yang_diampu text,
asal_provinsi text,
asal_daerah text
);

--Cek hasil tabel
SELECT * FROM "WITGen8".witgen8_raw;
SELECT * FROM "WITGen8".witgen8_clean;

-- Bikin tabel baru clean
CREATE TABLE witgen8_clean AS
SELECT * FROM witgen8_raw;

-- Menghapus  tanda kutip
BEGIN;
UPDATE "WITGen8".witgen8_clean
SET 
    asal_instansi = REPLACE(asal_instansi, '"', ''),
    jenjang_yang_diampu = REPLACE(jenjang_yang_diampu, '"', ''),
    asal_daerah = REPLACE(asal_daerah, '"', '');
COMMIT;

--Menghitung baris
SELECT COUNT(1) FROM witgen8_raw;
SELECT COUNT(DISTINCT(alamat_email)) FROM witgen8_raw;
SELECT COUNT(1) FROM witgen8_clean;
SELECT COUNT(DISTINCT(alamat_email)) FROM witgen8_clean;

-- Hapus baris kosong
BEGIN;
DELETE FROM "WITGen8".witgen8_clean
WHERE (alamat_email IS NULL OR alamat_email = ' ')
AND (nomor_whatsapp IS NULL OR nomor_whatsapp = ' ');
COMMIT;

--Initial cleaning
BEGIN;
UPDATE "WITGen8".witgen8_clean
 SET
    nama_lengkap = INITCAP(TRIM(nama_lengkap)),
	nomor_whatsapp = TRIM(nomor_whatsapp),
	alamat_email = LOWER(TRIM(alamat_email));
COMMIT;

--Cek jumlah email yang double
SELECT 
    alamat_email AS email_duplikat,
    COUNT(*) AS jumlah_kemunculan
FROM "WITGen8".witgen8_clean
WHERE alamat_email IS NOT NULL 
  AND alamat_email != ''
GROUP BY alamat_email
HAVING COUNT(*) > 1
ORDER BY jumlah_kemunculan DESC;

--Cek bentuk data dgn email double
SELECT nama_lengkap, alamat_email, nomor_whatsapp
FROM (
    SELECT *,
           COUNT(*) OVER(PARTITION BY alamat_email) AS jumlah_kemunculan
    FROM "WITGen8".witgen8_clean
    WHERE alamat_email IS NOT NULL 
      AND alamat_email != ''
) subquery
WHERE jumlah_kemunculan > 1
ORDER BY alamat_email, nama_lengkap;


--Cek jumlah no whatssapp double
SELECT 
    nomor_whatsapp AS no_duplikat,
    COUNT(*) AS jumlah_kemunculan
FROM "WITGen8".witgen8_clean
WHERE nomor_whatsapp IS NOT NULL 
  AND nomor_whatsapp != ''
GROUP BY nomor_whatsapp
HAVING COUNT(*) > 1
ORDER BY jumlah_kemunculan DESC;

--Cek bentuk data dgn no WA double
SELECT nama_lengkap, nomor_whatsapp, alamat_email
FROM (
    SELECT *,
           COUNT(*) OVER(PARTITION BY nomor_whatsapp) AS jumlah_kemunculan
    FROM "WITGen8".witgen8_clean
    WHERE nomor_whatsapp IS NOT NULL 
      AND nomor_whatsapp != ''
) subquery
WHERE jumlah_kemunculan > 1
ORDER BY nomor_whatsapp, nama_lengkap;

--Pembetulan no WA, semua depannya 62
BEGIN;
UPDATE "WITGen8".witgen8_clean
SET nomor_whatsapp = CASE 
    -- 1. Jika diawali 0, buang angka 0 di depan lalu tambah 62
    WHEN nomor_whatsapp LIKE '0%' THEN '62' || SUBSTRING(nomor_whatsapp FROM 2)
    -- 2. Jika diawali 8, langsung tambahkan 62 di depannya
    WHEN nomor_whatsapp LIKE '8%' THEN '62' || nomor_whatsapp
    -- 3. Jika sudah 62 atau format lain, biarkan tetap sama
    ELSE nomor_whatsapp 
END
WHERE nomor_whatsapp IS NOT NULL 
  AND nomor_whatsapp != '';
COMMIT;

--Hapus baris yang no WA dan alamat emailnya sama
BEGIN;
WITH tabel_sementara AS (
 SELECT ctid,
  ROW_NUMBER() OVER(
    PARTITION BY alamat_email, nomor_whatsapp
	ORDER BY ctid)
	AS urutan
 FROM "WITGen8".witgen8_clean
 WHERE alamat_email IS NOT NULL AND alamat_email != ''
  AND nomor_whatsapp IS NOT NULL AND nomor_whatsapp != ''
  )
DELETE FROM "WITGen8".witgen8_clean
WHERE ctid IN (
SELECT ctid
FROM tabel_sementara
WHERE urutan > 1
);
COMMIT;

--Hapus yang nama, email, no WA sama
BEGIN;
WITH tabel_duplikat_total AS (
 SELECT ctid,
  ROW_NUMBER() OVER(
  PARTITION BY 
   nama_lengkap, 
   nomor_whatsapp, 
   alamat_email
  ORDER BY ctid)
  AS urutan
FROM "WITGen8".witgen8_clean
WHERE nama_lengkap IS NOT NULL AND nama_lengkap != ''
    AND nomor_whatsapp IS NOT NULL AND nomor_whatsapp != ''
    AND alamat_email IS NOT NULL AND alamat_email != ''
)
DELETE FROM "WITGen8".witgen8_clean
WHERE ctid IN (
  SELECT ctid
  FROM tabel_duplikat_total
  WHERE urutan > 1
);
COMMIT;

--Buat kolom baru untuk no WA dan email cadangan
ALTER TABLE "WITGen8".witgen8_clean
ADD COLUMN IF NOT EXISTS email_cadangan text,
ADD COLUMN IF NOT EXISTS nomor_whatsapp_cadangan text;

--Input email dan no WA cadangan
BEGIN;
WITH data_tergabung AS (
    SELECT 
        nama_lengkap,
        STRING_AGG(CASE WHEN urutan_email > 1 THEN alamat_email END, ', ') AS email_cad,
        STRING_AGG(CASE WHEN urutan_wa > 1 THEN nomor_whatsapp END, ', ') AS wa_cad
    FROM (
        SELECT 
            nama_lengkap, 
            alamat_email, 
            nomor_whatsapp,
            DENSE_RANK() OVER(PARTITION BY nama_lengkap ORDER BY alamat_email) AS urutan_email,
            DENSE_RANK() OVER(PARTITION BY nama_lengkap ORDER BY nomor_whatsapp) AS urutan_wa
        FROM "WITGen8".witgen8_clean
        WHERE nama_lengkap IS NOT NULL AND nama_lengkap != ''
    ) sub
    GROUP BY nama_lengkap
)
UPDATE "WITGen8".witgen8_clean t
SET email_cadangan = d.email_cad,
    nomor_whatsapp_cadangan = d.wa_cad
FROM data_tergabung d
WHERE t.nama_lengkap = d.nama_lengkap;

-- 3. Hapus baris duplikat (menyisakan tepat 1 baris per nama_lengkap)
WITH baris_duplikat AS (
    SELECT ctid,
           ROW_NUMBER() OVER(PARTITION BY nama_lengkap ORDER BY ctid) AS urutan
    FROM "WITGen8".witgen8_clean
    WHERE nama_lengkap IS NOT NULL AND nama_lengkap != ''
)
DELETE FROM "WITGen8".witgen8_clean
WHERE ctid IN (
    SELECT ctid FROM baris_duplikat WHERE urutan > 1
);
COMMIT;

--Cek kolom cadangan yang ada isinya
SELECT * FROM "WITGen8".witgen8_clean 
WHERE email_cadangan IS NOT NULL OR nomor_whatsapp_cadangan IS NOT NULL;


--Mengubah nama daerah dengan tepat
BEGIN;
UPDATE "WITGen8".witgen8_clean AS datautama
SET asal_daerah = referensi.daerah_clean
FROM "WITGen8".referensi_daerah AS referensi
WHERE datautama.asal_daerah = referensi.daerah_raw;
COMMIT;

--Mengecek bentuk penulisan asal instansi
SELECT 
    SPLIT_PART(TRIM(asal_instansi), ' ', 1) AS kata_pertama,
    COUNT(*) AS jumlah
FROM "WITGen8".witgen8_clean
WHERE asal_instansi IS NOT NULL 
  AND TRIM(asal_instansi) != ''
GROUP BY SPLIT_PART(TRIM(asal_instansi), ' ', 1)
ORDER BY jumlah DESC;

--Mengecek penulisan jenjang yang lebih dari satu
SELECT
asal_instansi,
jenjang_yang_diampu
FROM "WITGen8".witgen8_clean
WHERE jenjang_yang_diampu LIKE '%;%'
AND asal_instansi !~*'^(PAUD|SD|MI|MIS|MIN|SDN|MTS|SMP|MA|MAN|SMA|SMA|SLB|MAK|SMK|SMKS|TK|RA|SMPIT|SLBN|SDIT|SMPIT|SIT|UPT)\M';

--Mengganti jenjang apabila bimbel dan lainnya
BEGIN;
UPDATE "WITGen8".witgen8_clean AS datautama
SET jenjang_yang_diampu = referensi2.jenjang_instansi
FROM "WITGen8".perbaikan_jenjang AS referensi2
WHERE datautama.asal_instansi = referensi2.asal_instansi;
COMMIT;

--Handle outlier
--1. Nomor HP lebih dari 14 digit
SELECT
 nama_lengkap,
 nomor_whatsapp,
 LENGTH(nomor_whatsapp) AS jumlah_digit
FROM "WITGen8".witgen8_clean
WHERE nomor_whatsapp IS NOT NULL
 AND nomor_whatsapp != ''
 AND LENGTH(nomor_whatsapp) > 14
ORDER BY jumlah_digit DESC;

--2. Mengubah data nomor yang tidak valid
BEGIN;
UPDATE "WITGen8".witgen8_clean
SET nomor_whatsapp = 'Tidak Valid'
 WHERE nomor_whatsapp IS NOT NULL
 AND nomor_Whatsapp!= ''
 AND LENGTH(nomor_whatsapp) >14;
COMMIT;

--3. Alamat email tanpa tanda @
SELECT * FROM "WITGen8".witgen8_clean
WHERE alamat_email NOT LIKE '%@%'
 OR alamat_email IS NULL;

--4. Mengubah alamat email yang tidak valid
BEGIN;
UPDATE "WITGen8".witgen8_clean
SET alamat_email = 'Tidak Valid'
 WHERE alamat_email IS NOT NULL
 AND alamat_email!= ''
 AND alamat_email NOT LIKE '%@%';
COMMIT;

--5. Cek nama yang nggak pakai text
SELECT
 nama_lengkap, alamat_email, nomor_whatsapp
FROM "WITGen8".witgen8_clean
WHERE nama_lengkap !~* '[a-z]';

--6. Instal ekstensi unaccent untuk membaca huruf nonlatin
CREATE EXTENSION IF NOT EXISTS unaccent;

--7. Mengubah huruf nonlatin jadi latin
BEGIN;
UPDATE "WITGen8".witgen8_clean
SET nama_lengkap = unaccent(nama_lengkap);
COMMIT;

--8. Hapus baris yang namanya tidak valid
--dan sudah ada data lainnya yang sama
BEGIN;
DELETE FROM "WITGen8".witgen8_clean
WHERE nama_lengkap = '082371555569';
COMMIT;

--9. Ubah nama yang bentuknya angka
--dan tidak ada data serupa lainnya
UPDATE "WITGen8".witgen8_clean
SET nama_lengkap = 'Tidak Valid'
WHERE nama_lengkap !~* '[a-z]';
