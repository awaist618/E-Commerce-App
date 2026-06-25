# ShopSphere 🛍️ — Full-Stack E-Commerce Ecosystem

ShopSphere is a professional, high-performance E-Commerce application built with **Flutter** and **Firebase**. It features a dual-interface system providing a seamless shopping experience for customers and a powerful dashboard for administrators to manage inventory, orders, and users.

## 🚀 Key Features

### **For Customers**
*   **Authentication**: Secure Email/Password and one-tap **Google Sign-In**.
*   **Modern UI**: Beautiful Material 3 design with instant **Dark & Light Mode** support.
*   **Product Discovery**: Real-time search, category filtering, and promotional banners.
*   **Shopping Tools**: Integrated Wishlist and Cart management.
*   **Order Tracking**: Real-time status updates (Processing, Verified, Shipped).
*   **Interactive Onboarding**: Guided tour for first-time users.
*   **Profile Control**: Managed profiles with secure password updates and image uploads.

### **For Administrators**
*   **Insights Dashboard**: Real-time analytics on sales, total users, and active orders.
*   **Inventory Management**: Full CRUD operations with multi-image cloud support (Cloudinary).
*   **Order Center**: Payment verification pipeline and shipment confirmation.
*   **User Database**: Monitor user activity and manage account restrictions (Freeze/Unfreeze).
*   **Remote Updates**: Push critical or optional app update notifications via Firestore.

## 🛠️ Tech Stack
*   **Frontend**: [Flutter](https://flutter.dev/) (Material 3)
*   **Backend**: [Firebase](https://firebase.google.com/) (Auth, Firestore)
*   **Image Cloud**: [Cloudinary](https://cloudinary.com/)
*   **Animations**: [Lottie](https://lottiefiles.com/)
*   **Local Storage**: Shared Preferences

## 📦 Installation & Setup

1.  **Clone the repository**:
    ```bash
    git clone https://github.com/awaist618/E-Commerce-App.git
    cd E-Commerce-App
    ```

2.  **Install dependencies**:
    ```bash
    flutter pub get
    ```

3.  **Firebase & Google Services**:
    *   Place your `google-services.json` in `android/app/`.
    *   Place your `GoogleService-Info.plist` in `ios/Runner/`.

4.  **Configuration**:
    *   Rename `lib/config.dart.example` to `lib/config.dart`.
    *   Enter your specific API keys for Cloudinary and EmailJS in `lib/config.dart`.

5.  **Run the app**:
    ```bash
    flutter run
    ```

## 📸 Screenshots

| Login | Home | Admin Dashboard |
|-------|------|-----------------|
| ![Login](https://via.placeholder.com/200x400?text=Login+Screen) | ![Home](https://via.placeholder.com/200x400?text=Home+Screen) | ![Admin](https://via.placeholder.com/200x400?text=Admin+Dashboard) |

## 📜 License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---
**Developed with ❤️ by [Awais Tariq](https://github.com/awaist618)**
