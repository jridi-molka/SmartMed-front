# B1 · Notifications Web

1. Vérifier avec le membre A quel projet Firebase utiliser. Dans la console,
   ouvrir les paramètres du projet et sélectionner ou enregistrer une application Web.
2. Copier uniquement les valeurs publiques apiKey, appId, projectId,
   messagingSenderId dans web/firebase-config.js. Dans Cloud Messaging,
   récupérer la clé publique Web Push (VAPID) du même projet pour vapidKey.
   Ne jamais copier de JSON de compte de service dans le frontend.
3. Depuis frontend, lancer `flutter pub get`, puis
   `flutter run -d chrome --web-port 53923`. Utiliser localhost ou HTTPS.
   Vérifier que le navigateur autorise les notifications et que le fichier
   /firebase-messaging-sw.js est servi à la racine.
4. Activer aussi le serveur selon backend/FIREBASE.md. Connecter un patient,
   accepter les notifications, vérifier POST /devices (201). Dans un autre
   profil de navigateur, appeler ce patient depuis la file du médecin.
   Vérifier le badge et la SnackBar au premier plan, puis le message système
   en arrière-plan sur un autre événement. À la déconnexion, vérifier
   DELETE /devices/{token} (204) avant la fermeture de session.
5. Refaire le test avec permission refusée. Le badge se rafraîchit toutes
   les 30 secondes. Pour tester hors ligne, lancer `flutter test test/providers`.

Un profil de navigateur peut partager le même appareil FCM entre ses onglets.
Le dernier compte qui enregistre le jeton en devient destinataire. Utiliser des
profils distincts pour simuler deux appareils. La session de l’application reste
indépendante du jeton FCM. Le service worker utilise le SDK JS de firebase_core_web.
La configuration native Android et iOS reste séparée et nécessite le projet
natif configuré et --dart-define=ENABLE_FIREBASE=true.
