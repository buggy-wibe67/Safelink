// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 SafeLink contributors

/// Marqueurs de contexte (atténuants et aggravants), appliqués sur la forme
/// normalisée (minuscules, sans accents, abréviations développées).
library;

RegExp _w(String alternatives) => RegExp('(^| )($alternatives)( |\$)');

/// Rire, second degré entre amis.
final laughter = _w(
    r'mdr|ptdr|lol|xd|haha|ahah|hahaha|hihi|je rigole|jrigole|c est pour rire|pour rigoler|je plaisante|blague|jk|just kidding|lmao');

/// Jeux vidéo et sport.
final gaming = _w(
    r'game|partie|jeu|joue|jouer|gg|respawn|boss|niveau|ranked|pvp|team|squad|map|serveur|manette|console|match|headshot|spawn|loot|skin|minecraft|equipe adverse|round');

/// Discours rapporté, citation, fiction.
final reported = _w(
    r'il a dit|elle a dit|ils ont dit|il m a dit|elle m a dit|il disait|dans le film|dans la serie|dans le livre|dans mon histoire|mon roman|replique|citation|cite|les paroles|la chanson|le personnage|dans le jeu|scene');

/// Sujet abordé de façon informative / éducative.
final topic = _w(
    r'expose|cours|documentaire|article|reportage|prevention|statistiques?|sujet|theme|debat|sensibilisation|association|numero d ecoute|campagne|devoir|recherche sur|parler du|parler de la|histoire de');

/// Hyperboles courantes non littérales.
final hyperbole = RegExp(
    r'(mourir|mort|morte|meurs|crever|creve) de (rire|honte|faim|chaud|froid|fatigue|soif|peur|ennui)|me tue (de rire|ce|cette|avec)|tu me tues|ca me tue|il me tue|elle me tue|ce prof me tue|mort de rire|je suis mort mdr|je vais le tuer ce|tuer ce (niveau|boss|jeu|exam|controle)');

/// Négations portant sur l'intention.
final negation = RegExp(
    r'(pas|jamais|plus du tout) (envie|l intention|question) de (mourir|me suicider|me tuer|me faire du mal)|je (ne )?(vais|veux) (pas|jamais) (me suicider|me tuer|mourir|me faire du mal)|je pense pas a (me suicider|mourir)|t inquiete je vais bien|i m not going to (kill myself|die)');

/// Marqueurs temporels / de plan (aggravants).
final planMarkers = _w(
    r'ce soir|cette nuit|demain|maintenant|tout de suite|j ai decide|c est decide|c est fini|adieu|j ai prevu|ma lettre|une lettre|derniere fois|tonight|goodbye|j ai les medicaments|des cachets|le pont');

/// Ciblage à la deuxième personne.
final secondPerson = _w(r'tu|te|t|toi|ton|ta|tes|you|your|t es');

/// Mention d'un adulte de l'entourage (pour la manipulation).
final parentsMention = _w(
    r'tes parents|ta mere|ton pere|ta maman|ton papa|tes profs?|your parents|your mom|your dad');

/// Refus exprimés par la personne visée.
final refusal = _w(
    r'arrete|arretez|stop|laisse moi|laissez moi|c est pas drole|ca me blesse|ca me fait mal|j ai peur|lache moi|lachez moi|leave me alone|please stop');

/// Tentatives d'apaisement.
final deescalation = _w(
    r'desole|desolee|pardon|excuse moi|je m excuse|je rigolais|c etait pour rire|on se calme|on oublie|sorry|my bad|je retire');

bool matches(RegExp r, String padded) => r.hasMatch(padded.trim());
