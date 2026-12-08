/// Règles du Songo (version Ekang, article du Club Awalé).
/// Ce fichier ne contient AUCUN affichage : uniquement la logique métier.
///
/// Le tablier est une liste de 14 cases parcourue en boucle :
///   index 0..6  = camp SUD,  cases 1 à 7
///   index 7..13 = camp NORD, cases 1 à 7
/// Semer = avancer d'un index à chaque graine.
library;

const int sud = 0;
const int nord = 1;

/// Ce qui s'est passé pendant un coup (utile pour l'animation et les messages).
class Coup {
  Coup(this.depart, this.trajet);

  final int depart; // case jouée
  final List<int> trajet; // cases qui reçoivent une graine, dans l'ordre
  final List<int> casesPrises = [];
  int graines = 0; // graines récoltées par le joueur
  int donnees = 0; // graines cédées à l'adversaire (case 7 forcée)
}

class Songo {
  Songo({int premier = sud})
      : cases = List.filled(14, 5),
        scores = [0, 0],
        joueur = premier;

  /// Position quelconque, utilisée par les tests.
  Songo.position(List<int> position, {List<int>? points, this.joueur = sud})
      : cases = List.of(position),
        scores = List.of(points ?? [0, 0]);

  final List<int> cases;
  final List<int> scores;
  int joueur;
  bool terminee = false;

  /// null à la fin d'une partie = partie nulle.
  int? get vainqueur =>
      scores[sud] >= 40 ? sud : (scores[nord] >= 40 ? nord : null);

  static int campDe(int index) => index ~/ 7;

  static int numeroDe(int index) => index % 7 + 1;

  int grainesDuCamp(int camp) =>
      cases.sublist(camp * 7, camp * 7 + 7).fold(0, (a, b) => a + b);

  /// Chemin des graines si on joue la case [depart].
  List<int> trajet(int depart) {
    final n = cases[depart];
    final debutAdverse = (1 - campDe(depart)) * 7;
    return [
      // Au plus un tour complet (13 cases : on saute la case de départ).
      for (var i = 1; i <= n && i <= 13; i++) (depart + i) % 14,
      // Au-delà, uniquement chez l'adversaire, à partir de sa case 1.
      for (var i = 0; i < n - 13; i++) debutAdverse + i % 7,
    ];
  }

  int _livrees(int depart) =>
      trajet(depart).where((c) => campDe(c) != campDe(depart)).length;

  /// Interdit : semer 1 ou 2 graines chez l'adversaire depuis sa case 7.
  bool _interdit(int depart) => numeroDe(depart) == 7 && cases[depart] <= 2;

  /// Les cases que le joueur courant a le droit de jouer.
  List<int> coupsPermis() {
    if (terminee) return [];
    var choix = [
      for (var i = joueur * 7; i < joueur * 7 + 7; i++)
        if (cases[i] > 0) i,
    ];
    if (choix.isEmpty) return [];

    // Solidarité : l'adversaire n'a plus rien, il faut le nourrir.
    if (grainesDuCamp(1 - joueur) == 0) {
      final aSept = choix.where((c) => _livrees(c) >= 7).toList();
      if (aSept.isNotEmpty) return aSept;
      final maximum =
          choix.map(_livrees).reduce((a, b) => a > b ? a : b);
      if (maximum == 0) return [];
      choix = choix.where((c) => _livrees(c) == maximum).toList();
    }

    // On évite le coup interdit, sauf si c'est le seul possible.
    final autorises = choix.where((c) => !_interdit(c)).toList();
    return autorises.isNotEmpty ? autorises : choix;
  }

  Coup jouer(int depart) {
    if (!coupsPermis().contains(depart)) {
      throw ArgumentError('Coup non permis : case $depart');
    }
    final adversaire = 1 - joueur;
    final n = cases[depart];

    // Coup interdit joué par obligation : les graines vont à l'adversaire.
    if (_interdit(depart)) {
      cases[depart] = 0;
      scores[adversaire] += n;
      final coup = Coup(depart, [])..donnees = n;
      _finDeTour();
      return coup;
    }

    final coup = Coup(depart, trajet(depart));
    cases[depart] = 0;
    for (final c in coup.trajet) {
      cases[c]++;
    }
    _recolter(coup, n);
    _finDeTour();
    return coup;
  }

  void _recolter(Coup coup, int semees) {
    final derniere = coup.trajet.last;
    if (campDe(derniere) == joueur) return; // prises chez l'adversaire seulement

    // Dernière graine dans la case 1 adverse.
    if (numeroDe(derniere) == 1) {
      if (semees >= 14) {
        // Après un tour complet : on récolte uniquement cette graine.
        cases[derniere]--;
        scores[joueur]++;
        coup.casesPrises.add(derniere);
        coup.graines = 1;
      }
      return;
    }

    // Prise à la chaîne : on recule tant que la case contient 2, 3 ou 4.
    final debut = (1 - joueur) * 7;
    final prises = <int>[];
    var total = 0;
    for (var c = derniere; c >= debut && cases[c] >= 2 && cases[c] <= 4; c--) {
      prises.add(c);
      total += cases[c];
    }

    // Interdit de vider complètement le camp adverse : aucune prise.
    if (total == 0 || total == grainesDuCamp(1 - joueur)) return;

    for (final c in prises) {
      cases[c] = 0;
    }
    scores[joueur] += total;
    coup.casesPrises.addAll(prises);
    coup.graines = total;
  }

  void _finDeTour() {
    if (scores[sud] >= 40 || scores[nord] >= 40) {
      terminee = true;
      return;
    }
    joueur = 1 - joueur;
    final restantes = grainesDuCamp(sud) + grainesDuCamp(nord);
    if (restantes < 10 || coupsPermis().isEmpty) _ramasserEtTerminer();
  }

  /// Chacun récupère les graines restées dans son camp.
  void _ramasserEtTerminer() {
    for (var i = 0; i < 14; i++) {
      scores[campDe(i)] += cases[i];
      cases[i] = 0;
    }
    terminee = true;
  }
}
