# Movie+ 🎬

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%26%20Firestore-FFCA28?logo=firebase&logoColor=black)
![Architecture](https://img.shields.io/badge/Architecture-MVVM%20%2B%20Repository-6C63FF)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-3DDC84?logo=android&logoColor=white)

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
    subgraph Client["📱 Flutter Mobile App (MVVM)"]
        direction TB
        UI["UI Layer (Screens & Widgets)<br/>Home, Detail, Player, Downloads, Profile, Auth"]
        VM["ViewModel Layer (Provider / ChangeNotifier)<br/>AppStateViewModel, HomeViewModel,<br/>DetailViewModel, PlayerViewModel"]
        REPO["Repository Layer<br/>MovieRepository (Cache + Single Source of Truth)"]

        subgraph Services["Data & Platform Services"]
            API["MovieApiService<br/>(HTTP / JSON / Proxy Rewriter)"]
            FB["FirebaseSyncService<br/>(Auth + Cloud Firestore)"]
            LS["LocalStorageService<br/>(SharedPreferences)"]
            DL["OfflineDownloadService<br/>(HLS Downloader + Local HTTP Server)"]
        end
    end

    subgraph Cloud["☁️ External & Cloud Services"]
        BACKEND["Media Catalog & Stream API<br/>(Configured via .env API_BASE_URL)"]
        FBAUTH["Firebase Authentication<br/>(Email & Google Sign-In)"]
        FS["Cloud Firestore<br/>(/users/{uid})"]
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
    DL -->|Localhost HLS Stream| UI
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
        +String? poster
        +String? background
        +String? description
        +String? releaseInfo
        +String? imdbRating
        +List~String~ genres
        +List~EpisodeItem~ videos
        +bool isSeries
        +String cleanName
    }

    class EpisodeItem {
        +String id
        +int season
        +int episode
        +String? title
        +String displayLabel
    }

    class StreamSource {
        +String name
        +String url
        +String? title
        +List~SubtitleTrack~ subtitles
        +Map~String,String~ headers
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
        +String? episodeId
        +double ratio
        +String summaryText
    }

    class DownloadItem {
        +MediaItem item
        +String qualityLabel
        +double sizeGb
        +double progress
        +DownloadStatus status
        +String? localPath
    }

    class MovieRepository {
        -MovieApiService _api
        -LocalStorageService _storage
        -Map~String,MediaItem~ _metaCache
        +init() Future~void~
        +getHomeCatalog(skip) Future
        +getGenreCatalog(slug) Future~List~MediaItem~~
        +getBrandCatalog(brandSlug) Future~List~MediaItem~~
        +getMeta(type, id) Future~MediaItem~
        +getStreams(type, id) Future~List~StreamSource~~
    }

    class MovieApiService {
        -String _baseUrl
        +fetchCatalog(type) Future~List~MediaItem~~
        +fetchMeta(type, id) Future~MediaItem?~
        +fetchStreams(type, id) Future~List~StreamSource~~
        +rewriteStreamUrl(rawUrl) String
    }

    class FirebaseSyncService {
        -bool _enabled
        +tryInitialize() Future~void~
        +signInWithEmail(email, password) Future
        +signInWithGoogle() Future
        +loadUserDocument() Future~CloudUserData?~
        +saveUserDocument(...) Future~void~
    }

    MediaItem "1" *-- "0..*" EpisodeItem : contains
    StreamSource "1" *-- "0..*" SubtitleTrack : has
    WatchProgress "1" --> "1" MediaItem : tracks
    DownloadItem "1" --> "1" MediaItem : downloads
    MovieRepository --> MovieApiService : delegates HTTP
    MovieRepository ..> MediaItem : returns
    MovieRepository ..> StreamSource : returns
    FirebaseSyncService ..> WatchProgress : syncs
```

---

## 🔄 UML Sıralama Diyagramı (Sequence Diagram)

Kullanıcının bir içeriği seçip oynatması ve izleme ilerlemesinin buluta senkronize edilmesi:

```mermaid
sequenceDiagram
    actor User as Kullanıcı
    participant Detail as MovieDetailScreen
    participant PlayerVM as PlayerViewModel
    participant Repo as MovieRepository
    participant API as MovieApiService
    participant Server as Media API (.env)
    participant FB as FirebaseSyncService

    User->>Detail: Film / Bölüm seçer ve "İzle"ye dokunur
    Detail->>PlayerVM: loadStreams(type, streamId)
    PlayerVM->>Repo: getStreams(type, streamId)
    alt Stream önbellekte var
        Repo-->>PlayerVM: Cached List<StreamSource>
    else Önbellekte yok
        Repo->>API: fetchStreams(type, streamId)
        API->>Server: GET /stream/{type}/{id}.json
        Server-->>API: JSON (streams + subtitles)
        API->>API: rewriteStreamUrl()
        API-->>Repo: List<StreamSource>
        Repo-->>PlayerVM: List<StreamSource>
    end
    PlayerVM-->>Detail: VideoPlayerController başlatılır
    loop Her periyodik aralıkta / Çıkışta
        PlayerVM->>FB: saveUserDocument(continueWatching)
        FB-->>PlayerVM: Firestore /users/{uid} güncellendi
    end
```

---

## 📥 Çevrimdışı İndirme Durum Diyagramı (State Diagram)

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Downloading : İndirmeyi Başlat (Wi-Fi Kontrolü)
    Downloading --> Paused : Kullanıcı Duraklatır
    Paused --> Downloading : Devam Et
    Downloading --> Failed : Ağ / Depolama Hatası
    Failed --> Downloading : Yeniden Dene
    Downloading --> Completed : Tüm HLS Segmentleri İndi
    Completed --> LocalPlayback : Yerel HTTP Sunucusu (127.0.0.1)
    LocalPlayback --> Completed : Oynatma Bitti
    Completed --> [*] : İndirmeyi Sil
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
