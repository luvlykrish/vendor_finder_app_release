# Google Play Data Safety Declaration

## Data Collection & Security

This document provides the information required for Google Play Console's "Data Safety" section.

---

## Data Types Collected

### ✅ Location

| Detail | Value |
|--------|-------|
| **Data Type** | Approximate location, Precise location |
| **Required** | No (user can deny) |
| **Ephemeral** | Yes (not stored) |
| **User Can Delete** | Yes (deny permission anytime) |
| **Retention Period** | Not stored - real-time use only |
| **Purpose** | Finding nearby vendors |
| **Shared with Third Parties** | No |

### ✅ Personal Info (Phone Number / Email)

| Detail | Value |
|--------|-------|
| **Data Type** | Email address, Phone number |
| **Required** | Yes (for account) |
| **Ephemeral** | No |
| **User Can Delete** | Yes (via settings > delete account) |
| **Retention Period** | Until user deletes account |
| **Purpose** | Authentication & communication |
| **Shared with Third Parties** | Firebase (Google) for auth |

### ✅ App Activity

| Detail | Value |
|--------|-------|
| **Data Type** | In-app search history, App interactions |
| **Required** | No |
| **Ephemeral** | No |
| **User Can Delete** | Yes (via settings) |
| **Retention Period** | Per user preference |
| **Purpose** | Order history & vendor search |
| **Shared with Third Parties** | No |

---

## Data NOT Collected

❌ Browsing history  
❌ Financial info (except for orders)  
❌ Health info  
❌ Biometric data  
❌ Call logs / SMS  
❌ Contacts  
❌ Photos / Videos (except user-selected for profile)  
❌ Calendar  
❌ Files  

---

## Location Tracking Statement

**Important:** Your app's location access practices must be truthful and complete.

### Location Access Disclosure

```
✅ Location is accessed ONLY when needed to find nearby vendors

✅ Location is NOT tracked in the background

✅ Your location is NOT shared with vendors without explicit consent

✅ Location data is NOT sold or shared with third parties

✅ Users can deny location permission at any time via device settings
```

---

## Data Security Practices

### ✅ Encryption

- **Data in Transit:** 
  - HTTPS/TLS encryption for all API communications
  - Firebase secure transmission protocols
  
- **Data at Rest:**
  - Firebase Cloud Firestore encryption
  - Secure database security rules

### ✅ Security Practices

| Practice | Status |
|----------|--------|
| Encryption in transit | ✅ Yes (HTTPS) |
| Encryption at rest | ✅ Yes (Firebase) |
| API key security | ✅ Yes (Restricted keys) |
| User authentication | ✅ Yes (Firebase Auth) |
| Access controls | ✅ Yes (Firestore rules) |
| Data deletion | ✅ Yes (user can delete) |
| Secure servers | ✅ Yes (Google Firebase) |

---

## Third-Party Service Providers

### Firebase (Google)
- **Purpose:** Authentication, data storage, analytics
- **Data Shared:** User credentials, profile data, order info
- **Privacy Policy:** https://firebase.google.com/support/privacy
- **Terms:** https://firebase.google.com/terms

### Google Maps (if used for directions)
- **Purpose:** Map display and vendor location
- **Privacy Policy:** https://policies.google.com/privacy

---

## User Controls & Transparency

### ✅ Permission Management
- Users can allow/deny location at installation
- Users can change permissions anytime in device settings
- App requests permissions only when needed

### ✅ Account Deletion
- Users can delete their account and all associated data
- Process: Settings > Account > Delete Account
- Data is permanently removed within 30 days

### ✅ Data Access
- Users can view their profile and order history
- Users can modify their personal information
- Users can export their data upon request

---

## Privacy Policy Link

Your privacy policy can be found at:
- **In-App:** Settings > Privacy Policy
- **GitHub:** [Link to PRIVACY_POLICY.md]
- **Web:** [Your website URL]/privacy-policy

---

## Compliance Statement

Lomoven complies with:

✅ Google Play's Developer Program Policies  
✅ Android Security & Privacy Year-End Report requirements  
✅ GDPR (for EU users)  
✅ CCPA (for California users)  
✅ Children's Online Privacy Protection (COPPA) - Not targeted at children under 13  

---

## Contact Information

For privacy questions or concerns:

- **Email:** privacy@lomoven.app  
- **Support:** support@lomoven.app  
- **Response Time:** 30 days

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | March 7, 2026 | Initial data safety declaration |

---

## Checklist for Google Play Console

- [ ] Copy this data safety information
- [ ] Go to Google Play Console > Your App > Data Safety
- [ ] Fill out the form with information above
- [ ] Declare location as NON-BACKGROUND
- [ ] Upload/link your Privacy Policy
- [ ] Review and publish

---

**Last Updated:** March 7, 2026

*This declaration is accurate and complete. Any inaccurate or incomplete safety information may result in app suspension.*
