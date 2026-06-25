# ShopSphere 🛍️ - Full-Stack E-Commerce Application

ShopSphere is a modern, feature-rich E-Commerce application built with Flutter and Firebase. It provides a seamless shopping experience for users and a robust management system for store owners.

## 🚀 Features

### For Customers
*   **Authentication**: Secure Email/Password and Google Sign-In.
*   **Modern UI**: Sleek design with support for **Dark & Light Mode**.
*   **Product Discovery**: Browse by categories, search functionality, and promotional banners.
*   **Wishlist & Cart**: Save items for later and manage your shopping bag.
*   **Order Tracking**: Real-time status updates on your purchases.
*   **Interactive Onboarding**: Guided tutorials for new users.
*   **Security**: Profile management and secure password updates.
*   **Help & Support**: Direct messaging system to contact admins.

### For Administrators
*   **Powerful Dashboard**: Real-time stats on products, users, orders, and sales.
*   **Inventory Management**: Full CRUD operations for products and categories.
*   **Multi-Image Support**: Upload up to 3 high-quality images per product via Cloudinary.
*   **Order Fulfillment**: Verify payments, approve/reject orders, and track shipments.
*   **User Management**: Monitor the customer database and freeze/unfreeze accounts.
*   **Promotions**: Manage marketing banners and sales campaigns.
*   **App Lifecycle**: Push mandatory or optional updates to all users.

## 🛠️ Tech Stack

*   **Frontend**: [Flutter](https://flutter.dev/) (Material 3)
*   **Backend**: [Firebase](https://firebase.google.com/) (Authentication, Cloud Firestore)
*   **Image Hosting**: [Cloudinary](https://cloudinary.com/)
*   **Animations**: [Lottie](https://lottiefiles.com/)
*   **Storage**: Shared Preferences (Local data)
*   **Dependencies**: 
    *   `cloud_firestore`, `firebase_auth`, `google_sign_in`
    *   `carousel_slider`, `cached_network_image`, `dots_indicator`
    *   `image_picker`, `cloudinary_public`

## 📦 Installation & Setup

1.  **Clone the repository**:
    ```bash
    git clone https://github.com/your-username/e_commerce_app.git
    cd e_commerce_app
    ```

2.  **Install dependencies**:
    ```bash
    flutter pub get
    ```

3.  **Firebase Configuration**:
    *   Create a project on the [Firebase Console](https://console.firebase.google.com/).
    *   Enable **Authentication** (Email/Password & Google).
    *   Setup **Cloud Firestore** and **Storage**.
    *   Download `google-services.json` and place it in `android/app/`.

4.  **Run the app**:
    ```bash
    flutter run
    ```

## 📸 Screenshots

| Login | Home | Product Detail |
|-------|------|----------------|
| ![Login](https://via.placeholder.com/200x400?text=Login+Screen) | ![Home](https://via.placeholder.com/200x400?text=Home+Screen) | ![Detail](https://via.placeholder.com/200x400?text=Product+Detail) |

## 🤝 Contributing

Contributions are welcome! Feel free to open issues or submit pull requests.

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

**Developed by [Awais Tariq](https://github.com/your-username)**
