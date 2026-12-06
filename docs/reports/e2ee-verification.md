# Vérification E2EE — 2026-12-06T23:33Z
Commande : FLUTTER=~/dev/flutter-3.47.9/bin/flutter tools/e2ee/run_e2ee_check.sh
Synapse v1.166.0 éphémère, comptes fictifs alice/bob/carol, SDK matrix 16.0.4, vodozemac 0.9.1

Serveur prêt, comptes fictifs créés. Marqueur : SAFELINK-CLEAR-903d922ca2aa
  connexion : OK (3 comptes fictifs)
  dm : OK (chiffré, déchiffré par le destinataire)
  groupe : OK (3 membres, échanges dans les deux sens)
  notifications : OK (compteur serveur 1 -> 2 ; affichage système non testé)
  guardian : OK (verdict confirmOrHide sur message déchiffré)
  sessions : OK (3 appareils listés)
  verification : OK (émojis identiques, appareil vérifié)
  blocage : OK (messages de l'utilisateur ignoré non reçus)
  deconnexion : OK (appareil supprimé côté serveur)
00:14 +9: All tests passed!
Événements m.room.encrypted : 7
Événements m.room.message (en clair) : 0
Occurrences du marqueur en clair dans la base : 0
API de fédération : HTTP 404
OK : chiffrement vérifié côté serveur
