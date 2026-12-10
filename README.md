# AI-Assisted-WhatsApp-Clone

**Module 06: Mobile App Capstone Project**  
A real-time, offline-first mobile messaging application inspired by WhatsApp, enhanced with biometric security and AI smart replies.

---

## 🔗 Project Deliverables
* **Live Website / Web Build:** https://priyanshu-code7.github.io/AI-Assisted-WhatsApp-Clone/
* **Video Walkthrough Demo:** 
* **Android Test Build (`.apk`):** Available under the [Releases](../../releases) tab of this repository.

## 📸 App Screenshots

### 1. Login & Biometric Authentication
![Login Screen]<img width="1192" height="756" alt="pulse202chat" src="https://github.com/user-attachments/assets/9ac105aa-7244-45fd-9613-9608d131007d" />


### 2. Real-Time Chat & AI Smart Replies
![Chat Room]<img width="1344" height="661" alt="image_8351e958" src="https://github.com/user-attachments/assets/c1633afb-bb56-40d8-a346-93d9d7aa534f" />


### 3. Profile, Updates & Offline Sync Settings
![Settings Screen]<img width="1344" height="674" alt="pulse2027 good" src="https://github.com/user-attachments/assets/cc364658-b746-40b3-9479-5945be334715" />



---

## ✨ Key Features Implemented
1. **Cloud Authentication:** Secure user registration and login powered by **Firebase Authentication**.
2. **Real-Time Messaging:** Instant message delivery and user discovery using **Cloud Firestore** streams.
3. **Offline Local Database:** Messages and security preferences are cached locally via **Hive (NoSQL)** so chat history remains accessible offline.
4. **Hardware Integrations:**
   * **Camera:** Capture and send photos directly inside chat conversations (`image_picker`).
   * **Biometrics:** Fingerprint / Face ID app lock to protect private messages (`local_auth`).
5. **AI Smart Replies (2027 Feature):** Long-pressing any incoming message generates a context-aware quick reply using the **Google Gemini API**.

---

## 🏗️ System Architecture & Database Schema

### Architecture Flow
```text
[Flutter UI (Android / Web)]
       │
       ├──► [Hardware Layer] ──► Camera (Image Capture) & LocalAuth (Biometrics)
       ├──► [Local Storage]  ──► Hive Box ('chatCache', 'settings') for Offline Access
       ├──► [Cloud Backend]  ──► Firebase Auth & Cloud Firestore (Real-time Sync)
       └──► [AI Layer]       ──► Google Gemini API (Smart Reply Suggestions)
