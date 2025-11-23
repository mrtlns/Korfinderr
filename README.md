# Korfinder

Portal ogłoszeniowy łączący uczniów i korepetytorów. Projekt powstał jako część pracy inżynierskiej na kierunku Informatyka (Politechnika Koszalińska).  
Aplikacja składa się z mobilnego klienta iOS (SwiftUI) oraz lekkiego backendu REST (FastAPI). [oai_citation:0‡Korfinder_praca_inzynierska_szablon_WEIi-2.docx](file-service://file-2gSHeURjaHEbsZrzwwSxoQ)

---

## Spis treści

- [Opis](#opis)
- [Funkcjonalności](#funkcjonalności)
- [Stos technologiczny](#stos-technologiczny)
- [Architektura](#architektura)
- [Struktura repozytorium](#struktura-repozytorium)
- [Uruchomienie backendu](#uruchomienie-backendu)
- [Uruchomienie aplikacji iOS](#uruchomienie-aplikacji-ios)
- [Dalszy rozwój](#dalszy-rozwój)
- [Licencja](#licencja)

---

## Opis

**Korfinder** to marketplace dla korepetycji – pomaga uczniom znaleźć korepetytora dopasowanego pod:
- przedmiot,
- formę zajęć (online/offline),
- lokalizację,
- stawkę indywidualną lub grupową.

System składa się z:
- aplikacji iOS z interfejsem typu *swipe* (inspirowanym Tinderem),
- backendu opartego o FastAPI, który udostępnia REST API i obsługuje logikę biznesową (rejestracja, ogłoszenia, „polubienia”, dopasowania itp.).

---

## Funkcjonalności

### Od strony ucznia

- Rejestracja i logowanie (JWT).
- Uzupełnienie profilu i preferencji (przedmioty, miasto, forma zajęć, budżet).
- Przeglądanie ogłoszeń w formie kart (swipe w prawo/lewo).
- System dopasowań (match), gdy obie strony się „polubią”.
- Podstawowy podgląd profilu korepetytora.

### Od strony korepetytora

- Rejestracja i logowanie.
- Wybór przedmiotów, które prowadzi.
- Uzupełnienie informacji o sobie (bio, doświadczenie, stawka, miasto).
- Wyświetlanie potencjalnych uczniów / zapytań (analogiczny feed).

### Backend / panel

- REST API dla aplikacji mobilnej.
- Endpoints związane z:
  - uwierzytelnianiem (`/api/v1/auth/*`),
  - onboardingiem użytkownika (`/api/v1/onboarding`),
  - listą przedmiotów (`/api/v1/subjects`),
  - feedem ogłoszeń (`/api/v1/feed`),
  - polubieniami i dopasowaniami (`/api/v1/swipes`, `/api/v1/matches`).
- Podstawowa logika dopasowań (swipe → match).

---

## Stos technologiczny

**Mobilnie (iOS)**  
- Swift  
- SwiftUI  
- MVVM  
- URLSession / async/await do komunikacji z API

**Backend**  
- Python  
- FastAPI  
- SQLAlchemy  
- SQLite (dev) / PostgreSQL (docelowo)  
- JWT (HS256) do autoryzacji  
- WebSocket (planowany czat)

---

## Architektura

Wysokopoziomowo system składa się z trzech warstw:

1. **Aplikacja iOS (SwiftUI)**  
   - Warstwa prezentacji (ekrany: logowanie, onboarding, feed, profil).  
   - Warstwa logiki (AppState, store’y, modele widoków).  
   - Klient API (obsługa tokenów JWT, zapytania HTTP).

2. **Backend FastAPI**  
   - Modele domenowe (User, Subject, UserPreference, Listing, Swipe, Match).  
   - Warstwa API: `/api/v1/*`.  
   - Uwierzytelnianie i autoryzacja z użyciem JWT.  
   - Logika dopasowań oparta o polubienia.

3. **Baza danych**  
   - Relacyjny model danych z centralną tabelą `users` (powiązane m.in. `user_preferences`, `subjects` przez tabelę pośrednią, `listings`, `swipes`, `matches` i `messages`).

---

## Struktura repozytorium

```text
Korfinder-by-Martin/
├── backend/      # FastAPI backend (modele, API, konfiguracja bazy)
├── ios/          # Projekt Xcode z aplikacją iOS (SwiftUI)
├── .gitignore
└── README.md