// TPN committees across 45 regions record which speakers are confirmed to attend
// in their respective regional files. This script consolidates the data into
// a centralized master file for overall monitoring and reporting.

function tarikPembicaraHadir() {

  const FILE_TUJUAN = "SANITIZED_DESTINATION_FILE_ID";

  const FILES = [
    "SANITIZED_SOURCE_FILE_ID_01",
    "SANITIZED_SOURCE_FILE_ID_02",
    "SANITIZED_SOURCE_FILE_ID_03",
    "SANITIZED_SOURCE_FILE_ID_04",
    "SANITIZED_SOURCE_FILE_ID_05",
    "SANITIZED_SOURCE_FILE_ID_06",
    "SANITIZED_SOURCE_FILE_ID_07",
    "SANITIZED_SOURCE_FILE_ID_08",
    "SANITIZED_SOURCE_FILE_ID_09",
    "SANITIZED_SOURCE_FILE_ID_10",
    "SANITIZED_SOURCE_FILE_ID_11",
    "SANITIZED_SOURCE_FILE_ID_12",
    "SANITIZED_SOURCE_FILE_ID_13",
    "SANITIZED_SOURCE_FILE_ID_14",
    "SANITIZED_SOURCE_FILE_ID_15",
    "SANITIZED_SOURCE_FILE_ID_16",
    "SANITIZED_SOURCE_FILE_ID_17",
    "SANITIZED_SOURCE_FILE_ID_18",
    "SANITIZED_SOURCE_FILE_ID_19",
    "SANITIZED_SOURCE_FILE_ID_20",
    "SANITIZED_SOURCE_FILE_ID_21",
    "SANITIZED_SOURCE_FILE_ID_22",
    "SANITIZED_SOURCE_FILE_ID_23",
    "SANITIZED_SOURCE_FILE_ID_24",
    "SANITIZED_SOURCE_FILE_ID_25",
    "SANITIZED_SOURCE_FILE_ID__26",
    "SANITIZED_SOURCE_FILE_ID_27",
    "SANITIZED_SOURCE_FILE_ID_28",
    "SANITIZED_SOURCE_FILE_ID_29",
    "SANITIZED_SOURCE_FILE_ID_30",
    "SANITIZED_SOURCE_FILE_ID_31",
    "SANITIZED_SOURCE_FILE_ID_32",
    "SANITIZED_SOURCE_FILE_ID_33",
    "SANITIZED_SOURCE_FILE_ID_34",
    "SANITIZED_SOURCE_FILE_ID_35",
    "SANITIZED_SOURCE_FILE_ID_36",
    "SANITIZED_SOURCE_FILE_ID_37",
    "SANITIZED_SOURCE_FILE_ID_38",
    "SANITIZED_SOURCE_FILE_ID_39",
    "SANITIZED_SOURCE_FILE_ID_40",
    "SANITIZED_SOURCE_FILE_ID_41",
    "SANITIZED_SOURCE_FILE_ID_42",
    "SANITIZED_SOURCE_FILE_ID_43",
    "SANITIZED_SOURCE_FILE_ID_44",
    "SANITIZED_SOURCE_FILE_ID_45"
  ];

  const tujuan = SpreadsheetApp.openById(FILE_TUJUAN)
    .getSheetByName("Helper_kehadiran");

  if (!tujuan) {
    Logger.log("Sheet tujuan 'Helper_kehadiran' tidak ditemukan!");
    return;
  }

  tujuan.clearContents();

  tujuan.appendRow([
    "Nama",
    "Judul Misi",
    "Jenis Kelas",
    "Konfirmasi Kehadiran",
    "Kehadiran"
  ]);

  let hasil = [];

  FILES.forEach((id, index) => {
    try {
      const ss = SpreadsheetApp.openById(id);
      const sheet = ss.getSheetByName("5. Pembicara Kelas Hadir");

      if (!sheet) {
        Logger.log(`[File ${index + 1}] Sheet '5. Pembicara Kelas Hadir' TIDAK DITEMUKAN di ID: ${id}`);
        return;
      }

      const lastRow = sheet.getLastRow();
      
      // Mencegah error jika baris terisi kurang dari / sama dengan 6
      if (lastRow <= 6) {
        Logger.log(`[File ${index + 1}] Baris terisi kurang dari 7 di ID: ${id}`);
        return;
      }

      const numRows = lastRow - 6;
      const data = sheet.getRange(7, 2, numRows, 10).getValues();

      let ditarikDariFileIni = 0;
      data.forEach(r => {
        // Hanya ambil jika Kolom B (r[0]) tidak kosong/spasi saja
        if (r[0] && r[0].toString().trim() !== "") {
          hasil.push([
            r[0], // B Nama
            r[5], // G Judul Misi
            r[6], // H Jenis Kelas
            r[8], // J Konfirmasi Kehadiran
            r[9]  // K Kehadiran
          ]);
          ditarikDariFileIni++;
        }
      });

      Logger.log(`[File ${index + 1}] Berhasil tarik ${ditarikDariFileIni} baris dari ID: ${id}`);

    } catch (err) {
      Logger.log(`[File ${index + 1}] GAGAL di ID ${id}: ${err.message}`);
    }
  });

  if (hasil.length > 0) {
    tujuan.getRange(2, 1, hasil.length, 5).setValues(hasil);
    Logger.log("SELESAI: Total " + hasil.length + " baris berhasil dimasukkan ke sheet tujuan.");
  } else {
    Logger.log("SELESAI: Tidak ada data yang memenuhi syarat untuk ditarik.");
  }

}
