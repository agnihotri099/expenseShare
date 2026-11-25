# ExpenseShare Flutter UI - Screen Mockups Documentation

## 📱 Project Structure

```
lib/
├── main.dart                    # App configuration and routing
├── screens/
│   ├── splash_screen.dart       # Animated splash screen (3 seconds)
│   ├── login_screen.dart        # Email/Password and Google login
│   ├── home_screen.dart         # Main dashboard with bottom navigation
│   ├── add_expense_screen.dart   # Add new expense form
│   ├── groups_screen.dart        # Groups listing
│   ├── friends_screen.dart       # Friends listing
│   └── profile_screen.dart       # User profile and settings
├── models/                       # Data models (future)
├── widgets/                      # Reusable components (future)
└── utils/                        # Helper functions (future)
```

---

## 🎨 Design System

### Color Palette
- **Primary Color**: `#6366F1` (Indigo) - Main brand color
- **Secondary Color**: `#7C3AED` (Purple) - Gradients
- **Background**: `#F9FAFB` (Light Gray)
- **Text Primary**: `#1F2937` (Dark Gray)
- **Text Secondary**: `#6B7280` (Medium Gray)
- **Success**: `#10B981` (Green)
- **Warning**: `#F59E0B` (Orange)
- **Error**: `#EF4444` (Red)

### Typography
- **Font Family**: Poppins (default system font)
- **Display Large**: 32px, Bold
- **Display Medium**: 28px, Bold
- **Headline Small**: 20px, Semibold
- **Body Large**: 16px, Regular
- **Body Medium**: 14px, Regular

### Spacing & Sizing
- **Padding Standard**: 20px (horizontal), 24px (vertical)
- **Border Radius**: 12px (cards, buttons), 16px (larger elements)
- **Button Height**: 56px
- **Avatar Radius**: 24px
- **Icon Size**: 24px (standard), 28px (large)

---

## 📱 Screen Details

### 1. **Splash Screen** (3 seconds)
**File**: `screens/splash_screen.dart`

**Features**:
- Animated logo with fade-in effect
- App name and tagline
- Loading indicator
- Auto-navigates to login after 3 seconds

**Animations**:
- Fade animation (0.0 → 1.0)
- Slide animation (Offset 0, 0.3 → 0, 0)
- Duration: 1500ms

**Responsive Design**:
- Vertically centered
- Works on all screen sizes
- Safe area handled

---

### 2. **Login Screen**
**File**: `screens/login_screen.dart`

**Components**:
1. **Header Section**
   - Logo icon in box (56x56px)
   - "Welcome Back" title
   - Subtitle text

2. **Email Input Field**
   - Hint: "you@example.com"
   - Email icon prefix
   - Focus border highlight

3. **Password Input Field**
   - Hint: "Enter your password"
   - Lock icon prefix
   - Visibility toggle suffix icon
   - Secure text input

4. **Forgot Password Link**
   - Text button (right-aligned)
   - Opens password reset screen (future)

5. **Sign In Button**
   - Full width (56px height)
   - Shows loading spinner when active
   - Disabled state handling

6. **Divider Section**
   - "Or continue with" text
   - Horizontal divider lines

7. **Google Sign In**
   - Outlined button
   - Google icon + text
   - Navigates to home on click

8. **Sign Up Link**
   - Row with "Don't have an account? Sign Up"
   - Both text and link colored

**Features**:
- Password visibility toggle
- Form validation (simulated)
- Loading state handling
- 2-second login delay (simulated)
- Auto-navigation to home

**Responsive Design**:
- SingleChildScrollView for all screens
- Padding adjusts based on screen height
- Touch-friendly input fields
- Safe area implementation

---

### 3. **Home Screen (Dashboard)**
**File**: `screens/home_screen.dart`

**Navigation Structure**:
- Bottom app bar with 4 navigation items
- Centered FAB (Floating Action Button)
- Tab-based navigation

**Navigation Items**:
1. **Home** (Dashboard) - Current screen shown
2. **Groups** - Groups listing
3. **Friends** - Friends listing
4. **Profile** - User profile

**Dashboard Tab Components**:

**A. Header Section**
- Greeting: "Hi, Rishabh! 👋"
- Subtitle: "Your expense summary"
- User avatar (top right)

**B. Balance Card** (Gradient Background)
- "Total Balance" label
- Amount: "₹2,450"
- Status badge: "You are owed this amount"
- Gradient: Indigo → Purple

**C. Quick Stats Row**
- "You Spent" card: ₹5,200 (Red)
- "You Owe" card: ₹2,750 (Orange)
- Each with icon and trend indicator

**D. Recent Transactions Section**
- Section title with "See All" link
- Transaction list items (3 shown):
  - Each with emoji icon, description, time, amount
  - Color-coded background by category
  - Shows payment status

**Features**:
- FAB for adding new expense
- Each transaction tappable
- Smooth navigation between tabs
- Real-time balance updates (future)

**Responsive Design**:
- SingleChildScrollView prevents overflow
- Cards scale with screen width
- Safe area padding respected
- Bottom navigation optimized for thumb reach

---

### 4. **Add Expense Screen**
**File**: `screens/add_expense_screen.dart`

**Form Fields**:

**A. Amount Input**
- Large, prominent display
- "₹" prefix
- Keyboard type: Numeric
- Font size: 32px for amount

**B. Description Field**
- Placeholder: "e.g., Dinner at Pizza House"
- Single-line text input
- Auto-clear on submission

**C. Category Selection**
- Horizontal scrollable list
- Categories: Food, Transport, Entertainment, Utilities, Shopping, Other
- Tap to select (highlights selected)
- Animated selection

**D. Payer Selection**
- Dropdown menu
- Options: You, John, Sarah, Mike
- Current selection shown

**E. Split Type Selection**
- Dropdown menu
- Types: Equal, Custom, Percentage, Item
- Future expansion for custom logic

**F. Participants Selection**
- Filter chips
- Multiple selection allowed
- Visual feedback (checkmark, color change)
- Each participant toggleable

**Form Submission**:
- "Add Expense" button (full width, 56px)
- Validates all fields (future)
- Closes screen on success
- Returns to home screen

**Features**:
- Form validation (future implementation)
- Error messages (future)
- Draft saving (future)
- Photo attachment (future)
- Receipt scanning (future)

**Responsive Design**:
- SingleChildScrollView prevents keyboard overlap
- Padding around content
- Touch-friendly inputs and buttons
- Safe area respected

---

### 5. **Groups Screen**
**File**: `screens/groups_screen.dart`

**Layout**:
- Header with "Groups" title
- Add button (top right)
- Vertical list of group cards

**Group Card Components**:
- Background color (varies by group)
- Group name
- Total amount split in group
- User's status (you owe/owed to you)
- Member count badge
- Border for visual separation

**Mock Data**:
1. Weekend Trip - ₹5,200 - You owe ₹1,200 - 4 members
2. Apartment Shared - ₹8,500 - You owe ₹2,100 - 3 members
3. College Project - ₹3,200 - Sarah owes you ₹1,600 - 5 members

**Features**:
- Tap group to view details (future)
- Add button creates new group (future)
- Pull-to-refresh (future)
- Search functionality (future)

**Responsive Design**:
- Card width expands to fill available space
- Padding consistent with other screens
- Works on all screen sizes

---

### 6. **Friends Screen**
**File**: `screens/friends_screen.dart`

**Layout**:
- Header with "Friends" title
- Add friend button (top right)
- Vertical list of friend cards

**Friend Card Components**:
- Avatar (placeholder icon)
- Friend name
- Balance status (color-coded)
- Chevron indicator (tappable)

**Status Colors**:
- Red: "You owe ₹X"
- Green: "Owes you ₹X"
- Gray: "Settled up"

**Mock Friends**:
1. John Doe - You owe ₹500
2. Sarah Smith - Owes you ₹1,200
3. Mike Johnson - You owe ₹750
4. Emma Wilson - Settled up

**Features**:
- Tap friend to view details (future)
- Add friend button opens invite dialog (future)
- Settle up button in detail view (future)
- Request money feature (future)

**Responsive Design**:
- Full-width cards with consistent padding
- Touch-friendly chevron on right
- Safe area implementation

---

### 7. **Profile Screen**
**File**: `screens/profile_screen.dart`

**Sections**:

**A. Profile Header** (Gradient Background)
- Avatar circle
- User name and email
- Edit button (top right)
- Gradient background (Indigo → Purple)

**B. Statistics Section**
- Two stat tiles in row
- "Total Spent": ₹5,200
- "Total Paid": ₹8,500
- Each with icon and color

**C. Preferences Section**
- Currency: Indian Rupee (₹)
- Notifications: Enabled
- Dark Mode: Off
- Each item tappable

**D. Support Section**
- Help & Support
- Privacy Policy
- About (Version 1.0.0)
- Each with chevron indicator

**E. Logout Button**
- Outlined button (full width)
- Red/indigo colored text
- Logout functionality (future)

**Features**:
- Edit profile functionality (future)
- Currency preference sync (future)
- Dark mode toggle (future)
- Settings persistence (future)
- Logout with confirmation (future)

**Responsive Design**:
- SingleChildScrollView for scrolling
- Full-width buttons and preferences
- Safe area respected
- Safe area at top for header

---

## 🎨 Responsive Design Approach

### Breakpoints Handled
- **Small phones** (320px - 480px): Full width with consistent padding
- **Medium phones** (480px - 720px): Optimized spacing
- **Large phones** (720px - 1080px): Multi-column layouts ready
- **Tablets** (1080px+): Adaptive layouts (future)

### Key Responsive Features
1. **SafeArea**: Respected on all screens for notches/status bars
2. **SingleChildScrollView**: Prevents keyboard overlap and ensures full content visibility
3. **Flexible Layouts**: Row/Column with Expanded for dynamic sizing
4. **Touch Targets**: Minimum 48px height for touch-friendly UI
5. **Font Scaling**: Uses Theme.of(context) for consistent sizing
6. **Padding Scale**: Consistent 20px horizontal padding
7. **Gradient Scaling**: Gradients scale with container size

### Device Support
- ✅ Small phones (320px)
- ✅ Standard phones (375px)
- ✅ Large phones (414px)
- ✅ XL phones (480px)
- ✅ Tablets (future optimization)

---

## 🎯 Key Design Principles Applied

### 1. **Material Design 3**
- Modern rounded corners (12-16px)
- Elevation through shadows
- Consistent spacing system
- Color schemes from Material 3

### 2. **User-Centric**
- Clear information hierarchy
- Intuitive navigation
- Fast transaction access
- Quick expense entry

### 3. **Accessibility**
- Good color contrast
- Large touch targets (56px buttons)
- Clear labeling
- Icon + text combinations

### 4. **Performance**
- Efficient widget rebuilds (const constructors)
- Lazy loading with SingleChildScrollView
- Animated transitions
- Optimized repaints

### 5. **Consistency**
- Unified color scheme
- Consistent typography
- Standard spacing (20px)
- Matching corner radius

---

## 🚀 Running the App

### Prerequisites
```bash
flutter --version  # 3.14.0 or higher
```

### Setup
```bash
cd /home/rishabh/Documents/flutter/hello_world
flutter pub get
```

### Run
```bash
flutter run -v  # Verbose mode for debugging
```

### Build APK (Android)
```bash
flutter build apk --release
```

### Build IPA (iOS)
```bash
flutter build ios --release
```

---

## 📋 Screen Flow

```
Splash Screen (3 sec)
    ↓
Login Screen (Email or Google)
    ↓
Home Screen (Dashboard Tab)
    ├─→ Groups Tab
    ├─→ Friends Tab
    ├─→ Profile Tab
    └─→ Add Expense FAB
            ↓
        Add Expense Screen
            ↓
        Home Screen (Refresh)
```

---

## 🎨 Customization Guide

### Changing Colors
Edit in `main.dart`:
```dart
colorScheme: ColorScheme.fromSeed(
  seedColor: const Color(0xFF6366F1), // Change this
  brightness: Brightness.light,
),
```

### Changing Fonts
Update `pubspec.yaml` and `main.dart`:
```dart
fontFamily: 'Poppins', // Change to your font
```

### Changing Padding/Spacing
Search for `EdgeInsets` and `SizedBox` throughout screens and modify values.

### Changing Button Styles
Look for `ElevatedButton` and `OutlinedButton` for style modifications.

### Adding New Screens
1. Create new file in `lib/screens/`
2. Create StatefulWidget or StatelessWidget
3. Add route in `main.dart`
4. Add navigation in existing screens

---

## 🐛 Known Limitations (Phase 1)

1. ✋ **Mock Data Only**: All data is hardcoded for demonstration
2. ✋ **No Backend Integration**: Firebase not yet connected
3. ✋ **Placeholder Navigation**: Most buttons navigate but don't process
4. ✋ **No Validation**: Form inputs accept any value
5. ✋ **Static Content**: No real-time updates
6. ✋ **Limited Animations**: Basic transitions only

---

## ✅ Future Enhancements

1. ✨ **State Management**: Add Riverpod or Provider
2. ✨ **Firebase Integration**: Authentication and Firestore
3. ✨ **Form Validation**: Input validation and error handling
4. ✨ **Advanced Animations**: Smooth transitions and micro-interactions
5. ✨ **Dark Mode**: Complete dark theme implementation
6. ✨ **Push Notifications**: FCM integration
7. ✨ **Offline Support**: Local caching with SQLite
8. ✨ **Analytics**: Track user interactions
9. ✨ **Internationalization**: Multi-language support
10. ✨ **Accessibility**: Enhanced screen reader support

---

## 📸 Screenshots Description

### Splash Screen
- Centered logo with animated fade-in
- App name in white text
- Tagline below name
- Loading indicator at bottom
- Gradient background (Indigo to Purple)

### Login Screen
- Compact header with logo
- Email input with icon
- Password input with toggle
- Large blue "Sign In" button
- Google sign-in option
- Sign-up link at bottom

### Home Dashboard
- Personalized greeting
- Large balance card with gradient
- Quick stats (You Spent, You Owe)
- Recent transactions list
- Bottom navigation bar
- Centered FAB for new expense

### Add Expense Form
- Large amount input field
- Description field
- Category selection (horizontal scroll)
- Payer dropdown
- Split type dropdown
- Participant filter chips
- Full-width submit button

### Groups Screen
- Group listing with totals
- Status badges (You owe/Owed)
- Member count
- Color-coded backgrounds
- Add group button

### Friends Screen
- Friend listing with avatars
- Balance status (color-coded)
- Chevron indicators
- Add friend button

### Profile Screen
- Gradient header with avatar
- User info and edit button
- Statistics section
- Preferences listing
- Support section
- Logout button

---

## 📊 Component Statistics

| Screen | Widgets | Height | Complexity |
|--------|---------|--------|-----------|
| Splash | 5 | Simple | Low |
| Login | 12 | Medium | Medium |
| Home | 20+ | Large | High |
| Add Expense | 15 | Large | High |
| Groups | 8 | Medium | Low |
| Friends | 8 | Medium | Low |
| Profile | 12 | Large | Medium |

---

**Total Screens**: 7  
**Total Widgets**: 80+  
**Lines of Code**: 2000+  
**Design System**: Material Design 3  
**Responsive**: ✅ All screen sizes  
**Animated**: ✅ Splash, transitions  
**Dark Mode Ready**: ⏳ Future  

---

**UI Mockups Status**: ✅ COMPLETE  
**Ready for**: Development Integration  
**Next Phase**: Backend API Integration  
