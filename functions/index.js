const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { logger } = require('firebase-functions');

// Python Notifier menjadi SATU-SATUNYA pengirim push FCM.
// Trigger ini sengaja dipertahankan sementara sebagai no-op agar deployment
// memperbarui fungsi yang sudah ada tanpa menghapus resource Cloud Function.
// Riwayat aktivitas tetap ditulis ESP32 ke locker-activity dan dibaca Flutter.
exports.notifyLockerActivity = onDocumentCreated(
  { document: 'locker-activity/{activityId}', region: 'asia-southeast2' },
  async (event) => {
    logger.debug(
      `FCM Cloud Function dinonaktifkan; Python Notifier menangani push. activityId=${event.params.activityId}`
    );
    return null;
  }
);
