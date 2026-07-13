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
