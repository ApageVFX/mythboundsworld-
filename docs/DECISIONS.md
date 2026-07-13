# Rejestr decyzji

## D-001 — Godot 4 i GDScript

Status: zaakceptowana.

Powód: mały rozmiar, dobra integracja, prostszy start i odpowiedni profil sprzętowy. C# nie jest potrzebny w MVP.

## D-002 — Compatibility renderer

Status: zaakceptowana.

Powód: Intel UHD 620 i potrzeba stabilności prostego 3D.

## D-003 — Narzędzia bez serwera

Status: zaakceptowana.

Centrum i modeler działają przez file://, bez Node/npm/CDN. Zmiana wymaga realnej korzyści i planu dystrybucji.

## D-004 — Data-driven gameplay

Status: zaakceptowana.

Rasy, klasy, umiejętności i content żyją w JSON-ie. Kod runtime interpretuje dane zamiast zawierać osobne stałe dla każdego rekordu.

## D-005 — Pięć ras i siedem klas jako docelowa baza

Status: zaakceptowana dla danych, nie dla zakresu pierwszego MVP.

MVP implementuje jedną rasę i klasę, ale format obejmuje pełny katalog.

## D-006 — Male/female bez różnic mechanicznych

Status: zaakceptowana.

Różnica jest wizualna. Statystyki zależą od rasy i klasy.

## D-007 — Dwie specjalizacje i małe drzewka

Status: zaakceptowana.

Każda klasa ma dwie ścieżki. Drzewko ma kilka znaczących wyborów zamiast dziesiątek drobnych bonusów.

## D-008 — Excel jako tracker, JSON jako runtime source

Status: zaakceptowana.

Excel zarządza produkcją i balansem. Gra wczytuje JSON. Automatyczna synchronizacja jest odłożona.

## D-009 — Sztywne części modeli postaci

Status: proponowana.

Preferowane ze względu na voxelowy styl i wydajność. Do potwierdzenia po pierwszym modelu w Godot.

## D-010 — Chunki 16³ jako punkt startowy

Status: proponowana do benchmarku.

Może zostać zmieniona po pomiarze generowania, draw calli i pamięci.

## D-011 — Modułowe assety wyglądu postaci

Status: zaakceptowana.

Ciało, twarz i fryzura są osobnymi modelami współdzielącymi skalę, osie oraz pivot. Każda rasa ma 20 slotów twarzy, 20 slotów fryzur i dwa typy ciała dla male/female. `assets.character_parts` przechowuje tylko metadane i referencje, a gotowe kombinacje zapisuje `character_looks`.

Powód: umożliwia wiele kombinacji bez kopiowania pełnych modeli, ogranicza rozmiar projektu i pasuje do sztywnych części voxelowych. Decyzję należy ponownie sprawdzić po złożeniu pierwszej postaci i pomiarze draw calli w Godot.

## Jak dodać decyzję

Dodaj numer, status, datę opcjonalną, treść, powód, konsekwencje i warunek ponownego rozważenia. Nie usuwaj starych decyzji; oznacz je jako zastąpione.
