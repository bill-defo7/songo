import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:songo/songo.dart';

/// Construit une position : cases SUD 1..7 puis NORD 1..7.
Songo pos(List<int> sudCases, List<int> nordCases, {int joueur = sud}) =>
    Songo.position([...sudCases, ...nordCases], joueur: joueur);

void main() {
  test('départ : 5 graines par case', () {
    final j = Songo();
    expect(j.cases, List.filled(14, 5));
  });

  test('semis simple', () {
    final j = Songo()..jouer(0);
    expect(j.cases.sublist(0, 7), [0, 6, 6, 6, 6, 6, 5]);
    expect(j.joueur, nord);
  });

  test('plus de 13 graines : le surplus va chez l\'adversaire', () {
    final j = pos([15, 0, 0, 0, 0, 0, 0], [5, 5, 5, 5, 5, 5, 5]);
    final t = j.trajet(0);
    expect(t.length, 15);
    expect(t.contains(0), isFalse);
    expect(t.sublist(13), [7, 8]);
  });

  test('prise à la chaîne, case 1 comprise', () {
    final j = pos([0, 0, 0, 0, 0, 0, 3], [1, 2, 1, 12, 0, 0, 0]);
    final coup = j.jouer(6);
    expect(coup.graines, 7); // cases 3, 2, 1 : 2 + 3 + 2
    expect(j.cases.sublist(7, 11), [0, 0, 0, 12]);
  });

  test('pas de prise si le coup finit dans la case 1 adverse', () {
    final j = pos([5, 0, 0, 0, 0, 1, 0], [9, 9, 9, 9, 9, 9, 9]);
    final k = pos([0, 0, 0, 0, 0, 2, 0], [1, 9, 9, 9, 9, 9, 9]);
    expect(j.jouer(0).graines, 0);
    expect(k.jouer(5).graines, 0);
  });

  test('14 graines finissant en case 1 : une seule graine', () {
    final j = pos([14, 0, 0, 0, 0, 0, 0], [3, 5, 5, 5, 5, 5, 5]);
    final coup = j.jouer(0);
    expect(coup.graines, 1);
    expect(j.cases[7], 4);
  });

  test('interdit de vider le camp adverse', () {
    final j = pos([9, 0, 0, 0, 0, 0, 2], [1, 0, 0, 0, 0, 0, 0]);
    final k = pos([9, 0, 0, 0, 0, 0, 3], [1, 1, 1, 0, 0, 0, 0]);
    expect(j.coupsPermis(), [0]); // la case 7 à 2 graines est interdite
    expect(k.jouer(6).graines, 0);
    expect(k.grainesDuCamp(nord), 6);
  });

  test('solidarité : il faut donner 7 graines si possible', () {
    final j = pos([13, 1, 0, 0, 0, 0, 1], [0, 0, 0, 0, 0, 0, 0]);
    expect(j.coupsPermis(), [0]);
  });

  test('solidarité : sinon le maximum', () {
    final j = pos([9, 0, 0, 0, 3, 4, 0], [0, 0, 0, 0, 0, 0, 0]);
    expect(j.coupsPermis(), [0, 5]); // chacune livre 3 graines
  });

  test('case 7 forcée : la graine va à l\'adversaire', () {
    final j = pos([0, 0, 0, 0, 0, 0, 1], [5, 5, 5, 5, 5, 5, 5]);
    final coup = j.jouer(6);
    expect(coup.donnees, 1);
    expect(j.scores, [0, 1]);
  });

  test('solidarité impossible : la partie s\'arrête', () {
    final j = pos([5, 4, 3, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 1], joueur: nord);
    j.jouer(13); // NORD se vide, SUD ne peut pas l'atteindre
    expect(j.terminee, isTrue);
    expect(j.scores, [13, 0]);
  });

  test('moins de 10 graines : chacun ramasse son camp', () {
    final j = pos([1, 0, 0, 0, 0, 0, 0], [4, 0, 0, 0, 0, 0, 0]);
    j.jouer(0);
    expect(j.terminee, isTrue);
    expect(j.scores, [1, 4]);
  });

  test('40 graines : victoire', () {
    final j = Songo.position(
        [0, 0, 0, 0, 0, 0, 3, 1, 2, 1, 9, 9, 5, 0],
        points: [38, 0]);
    j.jouer(6);
    expect(j.terminee, isTrue);
    expect(j.vainqueur, sud);
  });

  test('5000 parties au hasard : 70 graines toujours conservées', () {
    final hasard = Random(1);
    var finies = 0;
    for (var p = 0; p < 5000; p++) {
      final j = Songo(premier: p % 2);
      for (var t = 0; t < 1000 && !j.terminee; t++) {
        final coups = j.coupsPermis();
        expect(coups.isNotEmpty, isTrue);
        j.jouer(coups[hasard.nextInt(coups.length)]);
        final total = [...j.cases, ...j.scores].fold(0, (a, b) => a + b);
        expect(total, 70);
        expect(j.cases.every((c) => c >= 0), isTrue);
      }
      if (j.terminee) finies++;
    }
    expect(finies, 5000);
  });
}
