/// Guardian IA — moteur d'analyse locale de SafeLink.
///
/// Composant indépendant du client Matrix : il reçoit du texte déjà déchiffré
/// sur l'appareil et renvoie un verdict. Il n'a aucune dépendance au SDK
/// Matrix, ne stocke rien et n'émet aucune requête réseau hors de l'appareil.
library;

export 'src/default_rules.dart';
export 'src/engine.dart';
export 'src/llm.dart';
export 'src/models.dart';
export 'src/normalizer.dart';
export 'src/policy.dart';
export 'src/rules.dart';
