# Statystyki klas i typy pancerza

## Zasada projektowa

Każda statystyka działa na każdą postać. Profil klasy nie włącza ani nie wyłącza efektu statystyki — określa jedynie, jak mocno Strength, Agility i Intellect zwiększają główną moc klasy.

Przykład: mag z Agility nadal porusza się szybciej i częściej unika ataków. Agility ma jednak niską wagę w profilu maga, więc słabiej zwiększa jego główną moc niż Intellect.

## Statystyki podstawowe

| Statystyka | Efekt uniwersalny |
|---|---|
| Strength | +0,20 udźwigu za punkt oraz wkład do mocy klasy |
| Agility | +0,02% prędkości ruchu i +0,01% uniku za punkt |
| Intellect | +2 maksymalnej many za punkt oraz wkład do mocy klasy |
| Stamina | +5 zdrowia za punkt |
| Spirit | +0,05 HP/s i +0,08 zasobu/s za punkt |

Bonus ruchu z Agility ma miękki limit +10%, aby wyposażenie nie rozbijało animacji, sterowania i projektowania świata.

## Moc klasy

```text
class_power =
  Strength  × strength_weight +
  Agility   × agility_weight +
  Intellect × intellect_weight
```

Przykładowe profile:

| Klasa | Główna | STR | AGI | INT |
|---|---:|---:|---:|---:|
| Shaman | Intellect | 0,20 | 0,25 | 0,80 |
| Priest | Intellect | 0,10 | 0,15 | 1,00 |
| Mage | Intellect | 0,05 | 0,15 | 1,05 |
| Warrior | Strength | 1,00 | 0,35 | 0,05 |
| Berserker | Strength | 1,10 | 0,25 | 0,05 |
| Ninja | Agility | 0,25 | 1,05 | 0,15 |
| Hunter | Agility | 0,20 | 1,00 | 0,20 |

Wagi są danymi projektowymi i powinny być balansowane w trackerze, a nie rozrzucane po skryptach walki.

## Statystyki dodatkowe

- Critical Strike — szansa na efekt krytyczny;
- Haste — szybkość ataków, czarów i części cooldownów;
- Mastery — charakterystyczna mechanika klasy lub specjalizacji;
- Versatility — obrażenia i leczenie oraz połowa tej wartości jako redukcja obrażeń.

Rating jest przeliczany zależnie od poziomu postaci. Dzięki temu ta sama liczba punktów nie pozostaje równie silna przez całą grę.

## Pancerze

Typy pancerza: `cloth`, `leather`, `mail`, `plate`.

Klasa ma:

- `preferred_armor` — typ najczęściej projektowany dla klasy;
- `allowed_armor` — lista typów, które może założyć.

Jeżeli klasa może założyć przedmiot, wszystkie jego statystyki działają. Nie ma ukrytego zerowania „niepasującej” statystyki. Przedmiot z Agility na magu nadal zwiększa ruch i unik, ale zwykle będzie mniej efektywny ofensywnie od przedmiotu z Intellect.

## Kolejność obliczeń

1. Bazowe wartości rasy i poziomu.
2. Podstawowe statystyki postaci.
3. Statystyki z dozwolonego wyposażenia.
4. Uniwersalne efekty Strength, Agility, Intellect, Stamina i Spirit.
5. Profil wag klasy i `class_power`.
6. Ratingi dodatkowe zależne od poziomu.
7. Traity, pasywki, buffy i efekty czasowe.

Ta kolejność powinna być wspólna dla interfejsu, walki i zapisu postaci.

## Porównanie w ekranie wyposażenia

Ekran 0.22 pokazuje dwa świadomie rozdzielone poziomy informacji:

- porównanie kandydata — bezpośrednia różnica pól przedmiotu względem przedmiotu w aktywnym slocie, z kolorem dodatnim, ujemnym lub neutralnym;
- statystyki aktywne — aktualny snapshot runtime po uwzględnieniu rasy, klasy, poziomu i całego założonego zestawu.

Porównanie nie symuluje pełnych wartości po założeniu kandydata. Na przykład +1 Agility jest pokazane wprost, podczas gdy wynikająca z niego zmiana ruchu i `class_power` pojawi się w panelu runtime dopiero po założeniu. Ta granica zapobiega prezentowaniu przybliżenia jako dokładnego wyniku.

Equip i unequip nie mogą przeliczać liczb w UI własnym wzorem. Po zmianie `GameState` emituje sygnał, Player ponownie używa `KostkaDB.calculate_class_stats()`, a menu odczytuje świeży snapshot.

## Biegłość broni 0.23

Biegłość jest osobnym mnożnikiem nakładanym na końcowe bazowe obrażenia broni przed mnożnikiem zdolności:

```text
mastery_damage_multiplier = 1 + points × damage_per_point / 100
```

Miecze używają 0,05% za punkt, a kostury 0,04%. Przy limicie 300 oznacza to odpowiednio +15% i +12%. Ten sam mnożnik jest stosowany do ataku podstawowego i damage przekazanego do kontrolera zdolności. `effective_damage` w snapshotcie oraz HUD-zie uwzględnia biegłość; surowe `damage` pozostaje wynikiem rasy, klasy i wyposażenia.

`allowed_classes` jest sprawdzane przed statystykami i `allowed_armor`. Nieprawidłowa broń nie może wpłynąć na postać nawet wtedy, gdy pojawi się w uszkodzonym zapisie.

## Biegłość Defense

`Defense` jest wspólną biegłością 1–300, a nie zamiennikiem statystyki Armor. Rośnie po niezerowym trafieniu albo poprawnym bloku od zielonego lub silniejszego przeciwnika. Nie rozwijają jej obrażenia środowiskowe, samookaleczenie, sojusznik ani wielokrotne ticki tego samego efektu.

Defense daje mały, limitowany wkład do redukcji fizycznej, bloku i odporności na stagger. Dokładne współczynniki pozostają do testu; biegłość nie może wyzerować obrażeń ani pozwalać trenować bezczynnie na trywialnym stworzeniu.

## Docelowe sloty

Warstwa noszona używa `head`, `back`, `neck`, `chest`, `waist`, `legs`, `hands`, `feet`, `ring_1`, `ring_2` i `trinket_1`. Broń pozostaje w `weapon` i `off_hand`. Obecny save v6 ma dziesięć slotów; rozszerzenie wymaga nowej wersji zapisu, migracji `amulet → neck`, zachowania przedmiotów w inventory i testu ekranu wyposażenia.

Sockety oraz gemy są etapem po stabilizacji generatora afiksów. Przedmiot będzie mógł mieć 0–2 sockety, ale brak gema nie może unieważniać podstawowego działania przedmiotu.
