# Movie+ 🎬

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%26%20Firestore-FFCA28?logo=firebase&logoColor=black)
![Architecture](https://img.shields.io/badge/Architecture-MVVM%20%2B%20Repository-6C63FF)
![Release](https://img.shields.io/github/v/release/mehmetgokdeniz/MoviePlus?label=APK%20Release&color=3DDC84)

> 📦 **Hazır Android APK:** [Son Sürümü İndir (Releases)](https://github.com/mehmetgokdeniz/MoviePlus/releases/latest)

**Movie+**, modern sinema deneyimi için Flutter ile geliştirilmiş; bulut senkronizasyonu, çevrimdışı HLS indirme, marka/tür bazlı keşif, çoklu kaynak video oynatıcı ve PIN korumalı profil yönetimi sunan mobil medya istemcisidir.

---

## ✨ Özellikler

- **Akıllı Keşif & Katalog**: Popüler film ve diziler, marka koleksiyonları (`Marvel`, `Disney`, `DC`, `Anime`), 21+ tür filtresi ve anlık arama.
- **Kişiselleştirilmiş Deneyim**: İlk girişte tür seçimi (Onboarding), kaldığın yerden devam et (`Continue Watching`) ve diziler için sezon/bölüm takip sistemi.
- **Gelişmiş Video Oynatıcı**: HLS (`.m3u8`) ve doğrudan akış desteği, kaynak değiştirme, altyazı seçimi, oynatma hızı ve ilerleme kaydı.
- **Çevrimdışı İndirme (Offline Mode)**: Wi-Fi üzerinden indirme kısıtlaması, yerel HLS sunucusu (`127.0.0.1`) ile indirilen içerikleri internet olmadan oynatma ve cihaz depolama takibi.
- **Kimlik Doğrulama & Bulut Senkronizasyonu**: Firebase Auth (E-posta/Şifre, E-posta Doğrulama, Google Sign-In) ve Cloud Firestore ile izleme listesi, beğeniler ve izleme geçmişi senkronizasyonu.
- **Gizlilik & Güvenlik**: SHA-256 hash destekli PIN kilidi, kullanıcı bazlı izole Firestore güvenlik kuralları ve `.env` tabanlı yapılandırma.

---

## 🏗️ Sistem Mimarisi (Component Diagram)

Uygulama, katmanlı **MVVM + Repository** mimarisini takip eder. UI katmanı hiçbir zaman ağ veya veritabanı servisleriyle doğrudan konuşmaz.

```mermaid
flowchart TB
    subgraph Client["Flutter Mobile App - MVVM"]
        UI["UI Layer - Home, Detail, Player, Downloads, Profile, Auth"]
        VM["ViewModel Layer - AppState, Home, Detail, Player"]
        REPO["Repository Layer - MovieRepository & In-Memory Cache"]

        subgraph Services["Data & Platform Services"]
            API["MovieApiService - HTTP / JSON / Proxy Rewriter"]
            FB["FirebaseSyncService - Auth & Cloud Firestore"]
            LS["LocalStorageService - SharedPreferences"]
            DL["OfflineDownloadService - HLS Downloader & Local Server"]
        end
    end

    subgraph Cloud["External & Cloud Services"]
        BACKEND["Media Catalog & Stream API via .env"]
        FBAUTH["Firebase Authentication - Email & Google"]
        FS["Cloud Firestore - users collection"]
    end

    UI --> VM
    VM --> REPO
    VM --> FB
    VM --> DL
    REPO --> API
    REPO --> LS
    API -->|HTTPS REST| BACKEND
    FB -->|OAuth / JWT| FBAUTH
    FB -->|Realtime Sync| FS
    DL -->|Localhost HLS| UI
```

---

## 🧩 UML Sınıf Diyagramı (Class Diagram)

Temel domain modelleri, repository ve servis katmanları arasındaki ilişkiler:

```mermaid
classDiagram
    class MediaItem {
        +String id
        +String type
        +String name
        +String poster
        +String description
        +String releaseInfo
        +String imdbRating
        +List~String~ genres
        +List~EpisodeItem~ videos
        +bool isSeries
    }

    class EpisodeItem {
        +String id
        +int season
        +int episode
        +String title
        +String displayLabel
    }

    class StreamSource {
        +String name
        +String url
        +String title
        +List~SubtitleTrack~ subtitles
        +bool isHls
    }

    class SubtitleTrack {
        +String id
        +String url
        +String lang
    }

    class WatchProgress {
        +MediaItem item
        +int positionSeconds
        +int durationSeconds
        +String episodeId
        +double ratio
    }

    class DownloadItem {
        +MediaItem item
        +String qualityLabel
        +double sizeGb
        +double progress
        +DownloadStatus status
        +String localPath
    }

    class MovieRepository {
        -MovieApiService api
        -LocalStorageService storage
        +init() Future
        +getHomeCatalog(skip) Future
        +getGenreCatalog(slug) Future
        +getBrandCatalog(brandSlug) Future
        +getMeta(type, id) Future
        +getStreams(type, id) Future
    }

    class MovieApiService {
        -String baseUrl
        +fetchCatalog(type) Future
        +fetchMeta(type, id) Future
        +fetchStreams(type, id) Future
        +rewriteStreamUrl(rawUrl) String
    }

    class FirebaseSyncService {
        -bool enabled
        +tryInitialize() Future
        +signInWithEmail(email, password) Future
        +signInWithGoogle() Future
        +loadUserDocument() Future
        +saveUserDocument() Future
    }

    MediaItem "1" *-- "0..*" EpisodeItem : contains
    StreamSource "1" *-- "0..*" SubtitleTrack : has
    WatchProgress "1" --> "1" MediaItem : tracks
    DownloadItem "1" --> "1" MediaItem : downloads
    MovieRepository --> MovieApiService : uses
    MovieRepository ..> MediaItem : returns
    MovieRepository ..> StreamSource : returns
    FirebaseSyncService ..> WatchProgress : syncs
```

---

## 🔄 UML Sıralama Diyagramı (Sequence Diagram)

Kullanıcının bir içeriği seçip oynatması ve izleme ilerlemesinin buluta senkronize edilmesi:

```mermaid
sequenceDiagram
    actor User as Kullanici
    participant Detail as MovieDetailScreen
    participant PlayerVM as PlayerViewModel
    participant Repo as MovieRepository
    participant API as MovieApiService
    participant Server as Media API
    participant FB as FirebaseSyncService

    User->>Detail: Film veya bolum secer ve Izle der
    Detail->>PlayerVM: loadStreams(type, streamId)
    PlayerVM->>Repo: getStreams(type, streamId)
    alt Stream onbellekte var
        Repo-->>PlayerVM: Cached StreamSource List
    else Onbellekte yok
        Repo->>API: fetchStreams(type, streamId)
        API->>Server: GET /stream/type/id.json
        Server-->>API: JSON streams and subtitles
        API->>API: rewriteStreamUrl()
        API-->>Repo: StreamSource List
        Repo-->>PlayerVM: StreamSource List
    end
    PlayerVM-->>Detail: VideoPlayerController baslatilir
    loop Periyodik kayit veya cikista
        PlayerVM->>FB: saveUserDocument(continueWatching)
        FB-->>PlayerVM: Firestore guncellendi
    end
```

---

## 📥 Çevrimdışı İndirme Durum Diyagramı (State Diagram)

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Downloading : Indirmeyi Baslat
    Downloading --> Paused : Duraklat
    Paused --> Downloading : Devam Et
    Downloading --> Failed : Ag veya Depolama Hatasi
    Failed --> Downloading : Yeniden Dene
    Downloading --> Completed : HLS Segmentleri Indi
    Completed --> LocalPlayback : Yerel Sunucu 127.0.0.1
    LocalPlayback --> Completed : Oynatma Bitti
    Completed --> [*] : Indirmeyi Sil
```

---

## 📁 Proje Yapısı

```text
Movie+/
├── .env.example                 # Ortam değişkeni şablonu
├── .gitignore                   # Gizli anahtarlar, .env ve özel backend hariç tutulur
├── README.md                    # Proje dokümantasyonu ve UML diyagramları
├── firebase/
│   └── firestore.rules          # Kullanıcı bazlı Firestore erişim kuralları
└── mobile/
    ├── .env.example             # Mobil ortam değişkeni şablonu
    ├── pubspec.yaml             # Flutter bağımlılıkları ve asset tanımları
    ├── test/
    │   └── widget_test.dart     # Birim ve Widget testleri
    └── lib/
        ├── main.dart            # Uygulama giriş noktası ve Provider DI
        ├── domain/
        │   └── models/          # MediaItem, EpisodeItem, StreamSource, WatchProgress...
        ├── data/
        │   ├── repositories/    # MovieRepository (cache + state orchestration)
        │   └── services/        # MovieApiService, FirebaseSyncService, LocalStorage, OfflineDownload
        └── ui/
            ├── core/            # Tema, renkler, tipografi, ortak bileşenler
            └── features/        # splash, auth, app, home, detail, player, downloads, profile
```

---

## 🚀 Kurulum ve Çalıştırma

### 1. Gereksinimler
- **Flutter SDK** `>= 3.x` (Dart `^3.13.4`)
- **Android Studio / JDK 17** (Android derlemesi için)
- (Opsiyonel) **Firebase Projesi** (Google Sign-In & Firestore senkronizasyonu için)

### 2. Ortam Değişkenlerini (`.env`) Hazırlama

Gizli sunucu adresleri ve hassas yapılandırmalar kaynak kodda tutulmaz. Şablonu kopyalayarak kendi `.env` dosyanızı oluşturun:

```bash
cp mobile/.env.example mobile/.env
```

`mobile/.env` dosyasını düzenleyin:

```env
API_BASE_URL=https://your-media-api-server.example.com
```

### 3. Firebase Yapılandırması (Opsiyonel)

Firebase olmadan uygulama yerel modda çalışmaya devam eder. Bulut senkronizasyonu ve Google girişi için:
1. Firebase Console'dan `google-services.json` dosyasını indirip `mobile/android/app/google-services.json` konumuna koyun (`.gitignore` tarafından korunur).
2. `firebase/firestore.rules` kurallarını Firestore'a dağıtın.

### 4. Bağımlılıkları Yükleme ve Çalıştırma

```bash
cd mobile
flutter pub get
flutter run --dart-define-from-file=.env
```

### 5. Testleri Çalıştırma

```bash
cd mobile
flutter analyze
flutter test
```

### 6. Release APK Oluşturma

```bash
cd mobile
flutter build apk --release --dart-define-from-file=.env
```

Oluşturulan APK çıktısı: `mobile/build/app/outputs/flutter-apk/app-release.apk`

---

## 🔐 Güvenlik Notları

- `.env`, `google-services.json`, `*.jks` ve `key.properties` dosyaları `.gitignore` ile sürüm kontrolü dışında tutulur.
- Firestore kuralları (`firebase/firestore.rules`), her kullanıcının yalnızca kendi `/users/{uid}` belgesine erişmesine izin verir; diğer tüm koleksiyonlar varsayılan olarak reddedilir.
- Özel medya/katalog backend kodları bu depoya dahil edilmemiştir; istemci yalnızca `.env` üzerinden tanımlanan uyumlu bir REST API adresiyle haberleşir.

---

## 📄 Lisans

Bu proje kişisel ve eğitim amaçlı geliştirilmiştir.
