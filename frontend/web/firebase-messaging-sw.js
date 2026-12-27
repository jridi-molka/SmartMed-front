importScripts('firebase-config.js');
if (self.smartMedFirebase.projectId) {
  importScripts('https://www.gstatic.com/firebasejs/13.4.0/firebase-app-compat.js');
  importScripts('https://www.gstatic.com/firebasejs/13.4.0/firebase-messaging-compat.js');
  firebase.initializeApp(self.smartMedFirebase);
  // FCM affiche automatiquement la notification reçue en arrière-plan.
  firebase.messaging();
}
