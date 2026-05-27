# Architecture and Design

This document describes the high-level architecture of the _"What's for dinner?"_ application, including logical and physical views, as well as the functional prototype.

## Logical architecture

<div align="center">
  <img width="590" height="314" alt="umlLogicalArchitecture" src="https://github.com/user-attachments/assets/ba15f0a4-6923-4b45-8e18-b065914bf80b" />
</div>

The logical architecture of *"What's for dinner?"* is structured using a strict layered architectural pattern. This approach ensures a clean separation of concerns, making the codebase easier to maintain, test, and scale as new features are added.

* **Presentation Layer (UI):** This top layer contains all the Flutter widgets and screens the user interacts with. It is divided into functional areas such as the `InventoryUI` for pantry management, `RecipeUI` for meal discovery, `ScannerUI` for receipt processing, and `ProfileUI` for user account management. This layer strictly handles input and data visualization, delegating all complex logic to the layers below.

* **Business Logic Layer (Services):** Acting as the core engine of the application, this layer processes data and enforces domain rules. Key components include the `InventoryManager`, which automates stock control and shopping list updates; the `RecipeEngine`, which cross-references available ingredients with user allergies to suggest safe meals; the `ScanningProcessor`, which handles the heavy lifting of the OCR data processing; the `NotificationService`, which schedules push notifications for expiring or low-stock items; the `MLClassifierPipeline`, which combines a TFLite model and Naive Bayes classifier to categorise scanned receipt items; and the `QuantityMonitor`, which tracks real-time consumption logging and triggers low-stock alerts when inventory drops below configured thresholds.

* **Data Access Layer (Repositories):** This bottom layer entirely abstracts the data storage mechanisms from the rest of the application. Components like the `UserRepository`, `InventoryRepository`, and `RecipeRepository` are responsible for executing data operations and securely communicating with our Firebase backend and external APIs.

* **Cross-cutting Providers:** State management is handled via `Provider`/`ChangeNotifier` classes that sit alongside the layered architecture. These include the `ThemeProvider` (light/dark mode toggling), the `LanguageProvider` (multilingual support), and the `AuthProvider` (user session management). These providers are accessible from any layer through Flutter's widget tree.

**Dependencies:** The system follows a strict top-down dependency flow. The Presentation layer only communicates with the Business Logic layer, which in turn requests or saves data through the Data Access layer. This decoupling ensures that our UI components are completely unaware of Firebase, making our application highly adaptable.

## Physical architecture

**Deployment diagram:**
- The diagram below shows the user device, Firebase cloud services, and external APIs, along with the secure connections between them.

<p align="center" justify="center">
  <img src="uml/physical-architecture.png" width="100%"/>
</p>

The physical architecture of _"What's for dinner?"_ is based on a client-cloud model using Firebase as the backend. The main components are:

- **User Device:** Runs the Flutter mobile app. Handles all user interactions, camera access for scanning, and local state management using the Provider package.
- **Firebase Cloud:** Provides authentication (Firebase Auth) and real-time data storage (Cloud Firestore). All user data, including meals/recipes, inventory, and user profiles, is securely stored and synchronized here.
- **External APIs:** The app may connect to third-party APIs (such as barcode lookup, OCR, or nutrition/recipe services) directly from the device using HTTPS requests.

**Communication:**
- The app communicates with Firebase and external APIs using secure HTTPS requests.
- All sensitive operations (sign-in, data sync, etc.) are encrypted and authenticated via Firebase.

## Functional prototype

To validate our architectural and technological decisions, we implemented a functional prototype that represents a vertical slice of the application. The goal was to ensure seamless integration between the Flutter frontend, Firebase services, and native device hardware.

First, we integrated **Firebase Authentication** to handle secure user sign-in and registration, allowing us to manage user sessions reliably. We also set up **Cloud Firestore** as our real-time database, where we store and sync recipe data. This allows the app to reflect changes instantly across devices without manual refreshing.

On the Flutter side, we successfully integrated native hardware capabilities. We used the **Camera** package to implement a scanner interface (`lib/camera_screen.dart`), which is essential for our future OCR-based receipt scanning feature.

Finally, we connected these components in a dedicated **Recipes Screen** (`lib/database_screen.dart`). This screen uses a `StreamBuilder` to listen to Firestore updates in real-time, fetching recipes along with their metadata (such as average ratings and author names) and displaying them in a dynamic, responsive list. This prototype confirms that our entire data flow — from authentication to real-time database syncing and hardware access — is fully operational!

<div align="center">
  <img src="screenshots/login_screen_prototype.png" width="30%" />
  <img src="screenshots/registation_screen_prototype.png" width="30%" />
  <p>The Login/Registration Screen Prototype</p>
</div>

<br />

<div align="center">
  <img src="screenshots/camera_screen_prototype.png" width="30%" />
  <p>The Camera Screen Prototype</p>
</div>

<br />

<div align="center">
  <img src="screenshots/food_screen_prototype.png" width="30%" />
  <img src="screenshots/add_food_screen_prototype.png" width="30%" />
  <p>The Food Screen Prototype</p>
</div>

<br />

<div align="center">
  <img src="screenshots/recipes_screen_prototype.png" width="30%" />
  <p>The Recipes Screen Prototype</p>
</div>
