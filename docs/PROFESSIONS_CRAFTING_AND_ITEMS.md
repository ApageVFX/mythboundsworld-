# Profesje, crafting, biegłości broni i losowe przedmioty

## Założenie

System rozdziela cztery rzeczy, które gracz rozwija równolegle:

1. poziom postaci — ogólna siła i dostęp do zawartości;
2. biegłość rodzaju broni — praktyka w posługiwaniu się mieczem, toporem, łukiem lub kosturem;
3. biegłość profesji — górnictwo, wędkarstwo, pierwsza pomoc, alchemia, kowalstwo i inne;
4. wyposażenie — przedmioty bazowe oraz opcjonalne, kontrolowane afiksy.

Te systemy nie powinny zastępować klas i poziomów. Mają nagradzać korzystanie z wybranego stylu oraz tworzyć dodatkową pętlę eksploracji i craftingu.

## Biegłości broni

Każdy rodzaj broni ma osobny rekord `weapon_skills`. Przedmiot typu `weapon` wskazuje odpowiednią biegłość przez `weapon_skill`.

Postęp jest przyznawany tylko za poprawne użycie:

- broń biała — trafienie żywego, odpowiedniego poziomem celu;
- broń dystansowa — trafienie pociskiem;
- kostur — trafienie albo poprawne wykonanie przypisanego czaru;
- nie przyznawaj postępu za machanie w powietrze;
- cele znacznie poniżej poziomu gracza powinny dawać mniej XP lub zero;
- treningowy cel może mieć dzienny albo poziomowy limit.

Koszt kolejnego punktu rośnie łagodnie:

```text
required_xp = xp_per_level × (1 + current_points × 0.02)
```

Biegłość daje niewielkie bonusy do obrażeń i celności. W runtime 0.23 bonus obrażeń działa dla ataku podstawowego oraz zdolności: miecze otrzymują 0,05% za punkt, a kostury 0,04%, do limitu 300 punktów. Odpowiada to maksymalnie +15% i +12%. Bonus celności jest na razie metadanym i nie uruchamia losowego pudła.

Większość mocy nadal powinna pochodzić z poziomu postaci, klasy i przedmiotu. Zmiana rodzaju broni ma być odczuwalna, ale nie może uczynić nowej broni bezużyteczną przez wiele godzin. HUD oraz ekran wyposażenia pokazują punkty, XP biegłości i aktywny procent obrażeń.

Wspólna biegłość `Defense` rozwija się osobno przez otrzymanie lub zablokowanie istotnych obrażeń. Nie rośnie od lawy, samookaleczenia, sojusznika ani szarych przeciwników. Weapon skill i Defense mają limit startowy 300 oraz zabezpieczenia przeciw bezczynnemu treningowi.

## Profesje dostępne dla wszystkich

Każda postać może rozwijać wszystkie profesje. Nie ma twardego limitu dwóch profesji. Ograniczeniami są czas, surowce, dostęp do trenerów, stacji i poziom biegłości.

Kategorie:

- `gathering` — górnictwo, zielarstwo, pozyskiwanie drewna;
- `crafting` — alchemia, kowalstwo, krawiectwo, gotowanie;
- `secondary` — pierwsza pomoc, wędkarstwo i podobne aktywności poboczne.

Każda profesja określa tagi obsługiwanych zasobów oraz stacje. Dzięki temu górnictwo może współpracować z obiektami oznaczonymi `ore`, a alchemia z materiałami `herb`.

## Receptury

Receptura jest deterministycznym połączeniem profesji, wymaganej biegłości, stacji, czasu wykonania, listy istniejących składników oraz wyniku.

```text
Ruda złota ×3
Materiał lniany ×6
        ↓ Kowalstwo 25, kowadło
Złoty amulet na lnianym sznurze ×1
```

Crafting musi być atomowy: najpierw sprawdza wszystkie wymagania, następnie jednocześnie zabiera składniki i dodaje wynik. Nie wolno pobierać części materiałów, jeśli operacja nie może zostać ukończona.

Źródło odblokowania receptury to `default`, `profession_rank`, `vendor`, `quest`, `drop` albo `boss_drop`. Próg profesji może sam odblokować recepturę, natomiast kupiona i wylosowana receptura musi zostać trwale zapisana według stabilnego ID.

## Przedmioty bazowe i losowe

Nie należy losować całego przedmiotu bez ograniczeń. Lepszy model składa się z:

```text
przedmiot bazowy + 0..N afiksów z dozwolonej puli
```

Przedmiot bazowy definiuje model, slot, poziom, typ, podstawowe statystyki, biegłość broni i tagi. Afiks definiuje nazwę, pozycję prefiks/sufiks, statystykę, zakres wartości, wagę oraz dozwolone tagi.

```text
Drewniany miecz
  + prefiks „Ostry” (+1..3 damage)
  + sufiks „Mistrza” (+1..3% crit, od poziomu 10)
= Ostry Drewniany miecz Mistrza
```

Pula afiksów zapobiega absurdalnym wynikom, takim jak premia do łowienia na hełmie bojowym, chyba że projektant świadomie na to pozwoli tagami.

## Zapis losowego przedmiotu

```json
{
  "base_item_id": "drewniany_miecz",
  "seed": 184221,
  "rolled_affixes": [
    { "id": "ostry", "value": 2.4 }
  ]
}
```

Seed umożliwia odtworzenie wariantu, a zapisane wartości chronią istniejący przedmiot po późniejszych zmianach balansu generatora.

Po ustabilizowaniu generatora przedmioty mogą otrzymać 0–2 sockety. Gemy są oddzielnymi rekordami z jedną czytelną statystyką albo małym efektem; nie trafiają do pierwszej pełnej krainy.

## Pierwszy zakres implementacji

1. Biegłość rośnie po poprawnym użyciu i jest zapisywana na postaci.
2. Węzły surowców sprawdzają profesję oraz poziom biegłości.
3. Ekwipunek przechowuje ilości materiałów.
4. Receptura sprawdza i zużywa składniki atomowo.
5. Zwykły loot używa stałych przedmiotów.
6. Elitarni przeciwnicy i skrzynie mogą wywołać generator afiksów.
7. Dopiero po testach balansu crafting może opcjonalnie tworzyć losowe warianty.
