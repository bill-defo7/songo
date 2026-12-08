import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'songo.dart';

const bois = Color(0xFF8B5A2B);
const boisFonce = Color(0xFF4E2E14);
const fondCase = Color(0xFF9AA5AD);
const graine = Color(0xFF17171C);
const surbrillance = Color(0xFFFFC93C);
const fondEcran = Color(0xFFEBD9B8);
const noms = ['SUD', 'NORD'];

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const SongoApp());
}

class SongoApp extends StatelessWidget {
  const SongoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Songo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: bois),
      home: const EcranJeu(),
    );
  }
}

class EcranJeu extends StatefulWidget {
  const EcranJeu({super.key});

  @override
  State<EcranJeu> createState() => _EcranJeuState();
}

class _EcranJeuState extends State<EcranJeu> {
  late Songo jeu;
  late List<int> affichage; // graines visibles (diffère pendant l'animation)
  late List<int> points;
  String message = '';
  bool anime = false;
  int? caseActive;
  int partie = 0; // permet d'arrêter l'animation d'une ancienne partie

  @override
  void initState() {
    super.initState();
    _nouvellePartie();
  }

  void _nouvellePartie() {
    partie++;
    jeu = Songo(premier: Random().nextInt(2)); // tirage au sort
    affichage = List.of(jeu.cases);
    points = List.of(jeu.scores);
    anime = false;
    caseActive = null;
    message = 'Tirage au sort : ${noms[jeu.joueur]} commence';
  }

  Future<void> _jouer(int index) async {
    if (anime || !jeu.coupsPermis().contains(index)) return;
    final numeroPartie = partie;
    final auteur = jeu.joueur;
    final coup = jeu.jouer(index);

    setState(() {
      anime = true;
      message = '${noms[auteur]} joue la case ${Songo.numeroDe(index)}';
      affichage[index] = 0;
    });

    // Semis graine par graine.
    for (final c in coup.trajet) {
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted || numeroPartie != partie) return;
      setState(() {
        affichage[c]++;
        caseActive = c;
      });
    }
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted || numeroPartie != partie) return;

    setState(() {
      affichage = List.of(jeu.cases);
      points = List.of(jeu.scores);
      caseActive = null;
      anime = false;
      message = _resume(coup, auteur);
    });
  }

  String _resume(Coup coup, int auteur) {
    if (jeu.terminee) {
      final v = jeu.vainqueur;
      return v == null ? 'Partie nulle' : '${noms[v]} gagne la partie !';
    }
    var texte = 'À ${noms[jeu.joueur]} de jouer';
    if (coup.graines > 0) {
      texte = '${noms[auteur]} récolte ${coup.graines} graine(s). $texte';
    }
    if (coup.donnees > 0) {
      texte = '${coup.donnees} graine(s) cédée(s) à '
          '${noms[1 - auteur]}. $texte';
    }
    if (jeu.grainesDuCamp(1 - jeu.joueur) == 0) {
      texte = '$texte (solidarité : il faut nourrir l\'adversaire)';
    }
    return texte;
  }

  void _montrerRegles() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Règles du Songo'),
        content: const SingleChildScrollView(
          child: Text(
            '• Choisissez une case de votre camp : ses graines sont semées '
            'une à une.\n'
            '• Prise : la dernière graine tombe chez l\'adversaire dans une '
            'case qui contient alors 2, 3 ou 4 graines (pas sa case 1). Les '
            'cases précédentes à 2, 3 ou 4 sont aussi prises.\n'
            '• Solidarité : si l\'adversaire n\'a plus rien, il faut le '
            'nourrir (7 graines, sinon le maximum).\n'
            '• Il est interdit de vider tout le camp adverse.\n'
            '• Fin : un joueur a 40 graines, il reste moins de 10 graines, '
            'ou la solidarité est impossible.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final permis = anime ? <int>[] : jeu.coupsPermis();

    Widget caseDe(int index) => Expanded(
          child: CaseSongo(
            numero: Songo.numeroDe(index),
            graines: affichage[index],
            jouable: permis.contains(index),
            active: caseActive == index,
            onTap: () => _jouer(index),
          ),
        );

    final ecran = SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: boisFonce,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Règles',
                  onPressed: _montrerRegles,
                  icon: const Icon(Icons.help_outline),
                ),
                IconButton(
                  tooltip: 'Nouvelle partie',
                  onPressed: () => setState(_nouvellePartie),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Expanded(
              child: Row(
                children: [
                  Grenier(nom: noms[nord], points: points[nord]),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: bois,
                        border: Border.all(color: boisFonce, width: 4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          // NORD : cases 1 à 7 de gauche à droite.
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [for (var i = 7; i < 14; i++) caseDe(i)],
                            ),
                          ),
                          Container(height: 6, color: boisFonce),
                          // SUD : cases 7 à 1 de gauche à droite.
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [for (var i = 6; i >= 0; i--) caseDe(i)],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Grenier(nom: noms[sud], points: points[sud]),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: fondEcran,
      // Si l'écran reste en portrait (test dans un navigateur), on pivote.
      body: LayoutBuilder(
        builder: (context, taille) => taille.maxHeight > taille.maxWidth
            ? RotatedBox(quarterTurns: 1, child: ecran)
            : ecran,
      ),
    );
  }
}

/// Une case du tablier, avec ses graines dessinées.
class CaseSongo extends StatelessWidget {
  const CaseSongo({
    super.key,
    required this.numero,
    required this.graines,
    required this.jouable,
    required this.active,
    required this.onTap,
  });

  final int numero;
  final int graines;
  final bool jouable;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFD7E0E6) : fondCase,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: jouable ? surbrillance : boisFonce,
            width: jouable ? 4 : 2,
          ),
        ),
        child: Column(
          children: [
            Text('$numero', style: const TextStyle(fontSize: 10)),
            Expanded(
              child: CustomPaint(
                painter: PeintreGraines(graines),
                child: const SizedBox.expand(),
              ),
            ),
            Text(
              '$graines',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class PeintreGraines extends CustomPainter {
  PeintreGraines(this.nombre);

  final int nombre;

  @override
  void paint(Canvas canvas, Size size) {
    if (nombre == 0) return;
    final colonnes = nombre <= 4 ? 2 : (nombre <= 15 ? 3 : 5);
    final lignes = (nombre / colonnes).ceil();
    final largeur = size.width / colonnes;
    final hauteur = size.height / lignes;
    final rayon = min(min(largeur, hauteur) * 0.42, 8.0);
    final encre = Paint()..color = graine;
    final reflet = Paint()..color = Colors.white38;

    for (var i = 0; i < nombre; i++) {
      final centre = Offset(
        largeur * (i % colonnes + 0.5),
        hauteur * (i ~/ colonnes + 0.5),
      );
      canvas.drawCircle(centre, rayon, encre);
      canvas.drawCircle(
        centre - Offset(rayon * 0.3, rayon * 0.3),
        rayon * 0.25,
        reflet,
      );
    }
  }

  @override
  bool shouldRepaint(PeintreGraines ancien) => ancien.nombre != nombre;
}

/// Le compartiment des graines récoltées par un joueur.
class Grenier extends StatelessWidget {
  const Grenier({super.key, required this.nom, required this.points});

  final String nom;
  final int points;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: boisFonce,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(nom, style: const TextStyle(color: Colors.white)),
          Text(
            '$points',
            style: const TextStyle(
              color: surbrillance,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
