# Product Requirements Document (PRD)
# Flutter Expense-Sharing Application (Splitwise Alternative)

**Document Version:** 1.0  
**Last Updated:** November 2026  
**Status:** Ready for Development  
**Prepared for:** Development Team & Management

---

## TABLE OF CONTENTS

1. [Executive Summary](#executive-summary)
2. [Product Overview](#product-overview)
3. [Problem Statement](#problem-statement)
4. [Product Vision](#product-vision)
5. [Objectives & Success Metrics](#objectives--success-metrics)
6. [Target Audience](#target-audience)
7. [User Personas](#user-personas)
8. [User Roles & Permissions](#user-roles--permissions)
9. [Functional Requirements](#functional-requirements)
10. [Non-Functional Requirements](#non-functional-requirements)
11. [Complete Feature Descriptions](#complete-feature-descriptions)
12. [Business Rules](#business-rules)
13. [Expense Splitting Rules](#expense-splitting-rules)
14. [Currency Handling Rules](#currency-handling-rules)
15. [Balance Calculation Requirements](#balance-calculation-requirements)
16. [Settlement Requirements](#settlement-requirements)
17. [Notifications & Reminders](#notifications--reminders)
18. [Security & Privacy](#security--privacy)
19. [Firebase Requirements](#firebase-requirements)
20. [MVP Scope](#mvp-scope)
21. [Future Roadmap](#future-roadmap)
22. [Acceptance Criteria](#acceptance-criteria)
23. [Appendices](#appendices)

---

## EXECUTIVE SUMMARY

**Product Name:** ExpenseShare (Working Title)  
**Platform:** Flutter (iOS & Android)  
**Type:** Expense-Sharing & Debt-Tracking Application  
**Category:** Finance / Social  

ExpenseShare is a mobile-first expense-sharing application that enables groups of friends, roommates, and colleagues to split bills fairly, track shared debts, and settle payments seamlessly. The application simplifies the complexity of shared expenses by providing an intuitive interface for recording transactions, calculating balances, and recording settlements.

**Key Differentiators:**
- Cross-platform (iOS & Android) with offline capability
- Advanced splitting methods (equal, percentage, shares, item-based)
- Multi-currency support with real-time conversion
- Smart balance calculations with circular debt resolution
- Freemium model with premium analytics
- Future AI-powered spending insights

**Target Launch:** Q1 2027  
**Initial Market:** Travelers, roommates, friends in English-speaking regions  
**Long-term Vision:** Become the go-to app for group expense management globally

---

## PRODUCT OVERVIEW

### Product Definition
ExpenseShare is a free-to-download, mobile application that tracks shared expenses and financial relationships. Users can:

- Create personal accounts and connect with friends
- Record expenses paid by one person for a group
- Split bills using multiple methods (equal, unequal, percentage-based, item-based)
- View real-time balances showing who owes whom
- Record settlements to clear debts
- Track spending patterns through analytics
- Manage multiple groups (trips, apartments, projects)
- Support transactions in 100+ currencies

### Core Use Cases

**Use Case 1: Dinner Split**
- Friend group goes to dinner; one person pays the bill
- Everyone records what they had in the app
- App calculates individual shares and updates balances
- Later, people settle directly (cash, Venmo, etc.)

**Use Case 2: Trip Expenses**
- Group travels together; various people pay for different expenses
- Everyone logs expenses as they occur
- Dashboard shows each person's net position in the trip
- At end of trip, users know who owes whom for the entire vacation

**Use Case 3: Shared Housing**
- Roommates share rent, utilities, and common supplies
- Expenses logged when incurred
- Monthly bills automatically split
- Residents see their balance and settle monthly

**Use Case 4: Project Costs**
- Team members incur costs for a shared project
- Track who paid what for which items
- Calculate reimbursements
- Record when people settle accounts

---

## PROBLEM STATEMENT

### Current Market Challenges

1. **Manual Tracking Complexity**
   - Groups resort to spreadsheets, notes, or memory to track shared expenses
   - Manual calculations are error-prone and time-consuming
   - Easy to forget who paid what, creating conflicts

2. **Settlement Friction**
   - Determining who owes whom involves complex math
   - Multiple outstanding debts create confusion
   - People may avoid settling due to embarrassment or logistics
   - No clear way to verify payment was made

3. **Limited Flexibility**
   - Many apps only support equal splits
   - Real-world scenarios (some people eat less, shared items, etc.) aren't handled
   - Multiple currencies become a nightmare when traveling

4. **Lack of Accountability**
   - No transaction history or audit trail
   - Disputes over amounts are difficult to resolve
   - No easy way to prove payment was made

5. **Social Friction**
   - Bringing up money ruins friendships
   - Ambiguity about payment obligations
   - Unclear who should initiate settlement

### Why Existing Solutions Fall Short

- **Splitwise** (Market Leader): Great features but expensive premium pricing, limited free version, poor UX on some screens
- **Spreadsheets**: Manual, error-prone, no real-time sync, requires tech savviness
- **Venmo/PayPal**: Payment-focused, not expense-tracking; no easy way to record split expenses
- **Custom solutions**: Each group invents their own system, no standardization

### Our Opportunity

Build a free, modern, cross-platform app that:
- Makes expense splitting intuitive and fast
- Handles real-world complexity (multiple currencies, various split methods, groups)
- Removes settlement ambiguity with clear tracking
- Prevents conflicts through transparency
- Scales from casual friend groups to organizations

---

## PRODUCT VISION

### Vision Statement
**"ExpenseShare makes splitting bills as easy as going out with friends—removing money from the conversation and putting trust back into relationships."**

### Long-Term Goals (3-5 Years)

1. **User Growth**
   - Reach 1M+ monthly active users
   - Establish presence in multiple languages and regions
   - Create self-sustaining referral loops

2. **Product Excellence**
   - Become the most intuitive expense-sharing app available
   - Provide features that go beyond Splitwise
   - Zero-error balance calculations
   - Sub-second performance on all operations

3. **Revenue & Sustainability**
   - Establish freemium model generating $2M+ ARR
   - Premium features adopted by 20%+ of users
   - Potential integrations with payment apps (Venmo, PayPal)

4. **Community & Trust**
   - Build active user community with in-app social features
   - Establish reputation as the trust-worthy financial app
   - 4.5+ star rating on app stores
   - Minimal disputes/conflicts through transparency

### Core Values
- **Simplicity:** App should be intuitive to beginners, powerful for advanced users
- **Accuracy:** Financial calculations must be perfect, every time
- **Transparency:** All transactions visible, all calculations explained
- **Trust:** Protect user data, secure financial information
- **Inclusion:** Support diverse use cases and global users

---

## OBJECTIVES & SUCCESS METRICS

### Product Objectives

| Objective | Rationale | Timeline |
|-----------|-----------|----------|
| Launch MVP with P0 features | Establish market presence, validate assumptions | Q1 2027 |
| Reach 10K monthly active users | Prove market demand | Q2 2027 |
| Achieve 4.0+ app store rating | Indicate product quality | Q3 2027 |
| Release P1 features (groups, advanced splitting) | Increase user retention and stickiness | Q3 2027 |
| Implement freemium model | Establish revenue stream | Q4 2027 |
| Reach 100K monthly active users | Establish as credible alternative to Splitwise | Q2 2028 |

### Success Metrics

#### User Acquisition & Engagement
- **Monthly Active Users (MAU):** 100K+ (Year 1 target)
- **Daily Active Users (DAU):** 20% of MAU
- **Daily Session Duration:** Avg 3+ minutes
- **Retention (D30):** 40%+ (expense-tracking apps average 30-35%)
- **Retention (D90):** 25%+ 
- **Churn Rate:** <5% monthly

#### User Actions
- **Expenses Created/Month:** 10M+ (by Year 1)
- **Average Expenses per Active User:** 5-10 per month
- **Groups Created:** 50K+ active groups (by end of Year 1)
- **Settlements Recorded:** 2M+ per month

#### Quality Metrics
- **App Store Rating:** 4.0+ stars (iOS), 4.2+ (Android)
- **Crash Rate:** <0.1%
- **Balance Calculation Accuracy:** 99.99% (1 error per 10,000 calculations)
- **Average App Load Time:** <2 seconds
- **Settlement Accuracy:** 100% (no calculation errors)

#### Business Metrics
- **Premium Subscription Conversion:** 15%+
- **Premium Monthly Churn:** <8%
- **Customer Lifetime Value (CLV):** $40+
- **Cost per Acquisition (CPA):** <$2
- **Return on Ad Spend (ROAS):** 3:1+

#### User Satisfaction
- **Net Promoter Score (NPS):** 50+
- **Customer Support Ticket Volume:** <1% of MAU
- **User Support Satisfaction:** 90%+

---

## TARGET AUDIENCE

### Primary Segments

#### Segment 1: Travelers & Adventure Groups
- **Description:** Groups taking vacations, road trips, or adventures together
- **Age Range:** 18-45
- **Geography:** Primarily developed countries with travel culture
- **Income Level:** Middle to upper-middle class
- **Pain Points:** Tracking expenses across multiple vendors/countries, complexity of unequal contributions
- **Motivation:** Eliminate post-trip billing disputes, enable spontaneous spending

#### Segment 2: Roommates & Shared Housing
- **Description:** People sharing apartments, houses, or other living spaces
- **Age Range:** 18-50
- **Geography:** Urban areas in developed countries
- **Income Level:** Variable (students to professionals)
- **Pain Points:** Monthly recurring bills, changing roommate compositions, proof of payment
- **Motivation:** Transparent rent/utility splitting, reduced friction, clear settlement timing

#### Segment 3: Social Groups & Regular Meetups
- **Description:** Friend groups who regularly split bills (dining, outings, events)
- **Age Range:** 21-55
- **Geography:** Urban and suburban areas
- **Income Level:** Varies
- **Pain Points:** Remembering who paid what, unequal contributions, settling months later
- **Motivation:** Eliminate mental math, reduce awkwardness around money

#### Segment 4: Work Teams & Projects
- **Description:** Colleagues, teams, or project members sharing costs
- **Age Range:** 25-65
- **Geography:** Global (B2B potential)
- **Income Level:** White-collar professionals
- **Pain Points:** Reimbursement complexity, audit trails, multiple payment methods
- **Motivation:** Streamline expense management, create audit trails, reduce administrative burden

### Secondary Segments (Year 2+)
- Event planning groups
- Hobby clubs and sports teams
- Non-profit organizations
- Student organizations
- Small business teams

### Geographic Priorities (Year 1)
1. **Tier 1 (Initial):** USA, UK, Canada, Australia
2. **Tier 2 (Q2 2027):** Western Europe, India, Southeast Asia
3. **Tier 3 (Q4 2027):** Rest of world

### Device Preferences
- **iOS Users:** 45-50% of target market
- **Android Users:** 50-55% of target market
- **Screen Sizes:** Primarily 5.0"-6.5" phones, secondary tablet support

---

## USER PERSONAS

### Persona 1: "Adventurous Alex"
**Demographics:**
- Age: 28
- Occupation: Marketing Manager
- Income: $70K/year
- Tech Savviness: High
- Device: iPhone 14 Pro

**Background:**
Alex loves traveling with friends and considers themselves "the trip organizer." They've experienced countless situations where splitting bills became complicated—different countries, some people missing meals, shared transportation costs. Alex currently tracks expenses in a Notes app and manually calculates splits, which is error-prone.

**Goals:**
- Eliminate manual expense tracking while traveling
- Fairly split expenses even when contributions are unequal
- Quickly settle up with friends without awkwardness
- Track spending patterns to understand vacation costs

**Pain Points:**
- Spreadsheets don't work across borders (currency issues)
- Other apps lack the flexibility for real-world trip expenses
- Manual calculations lead to disputes
- Settling up after trips takes days of back-and-forth messages

**How ExpenseShare Helps:**
- Record expenses in real-time during trip
- Handle multiple currencies automatically
- Clear summary of who owes whom at trip end
- Easy settlement tracking

---

### Persona 2: "Responsible Rachel"
**Demographics:**
- Age: 26
- Occupation: Software Engineer
- Income: $120K/year
- Tech Savviness: Very High
- Device: Android (Pixel 6)

**Background:**
Rachel lives in a 3-bedroom shared apartment with two other roommates. They split rent, utilities, and shared groceries. Rachel pays the rent/utilities bill and expects roommates to reimburse their shares. Currently managing this through Venmo notes and a shared spreadsheet, which is tedious.

**Goals:**
- Automatically track who owes what for recurring expenses
- Reduce manual coordination overhead
- Keep clear records for future reference
- Quickly identify when someone owes money

**Pain Points:**
- Reminding roommates to pay gets awkward
- Spreadsheets go out of sync
- Difficult to handle mid-year roommate changes
- No clear payment history

**How ExpenseShare Helps:**
- Set up recurring group expenses
- Dashboard clearly shows who owes what
- Activity history proves expenses
- Notifications remind without awkwardness

---

### Persona 3: "Social Sam"
**Demographics:**
- Age: 24
- Occupation: Student (part-time freelancer)
- Income: $20K/year
- Tech Savviness: Medium-High
- Device: iPhone 12

**Background:**
Sam hangs out with the same group of 6-8 friends multiple times per week (dinners, bars, movies, activities). One person usually pays the bill and expects others to cover their portion. Sam doesn't like dealing with money but doesn't want to be taken advantage of.

**Goals:**
- Quickly split bills without complicated math
- Keep track of who owes whom in friend group
- Avoid awkward money conversations
- Settle debts in a low-friction way

**Pain Points:**
- Mental math for bill splitting is error-prone
- Tracking multiple outstanding debts across group is hard
- Asking friends to pay feels awkward
- Everyone forgets who paid for what

**How ExpenseShare Helps:**
- Instant equal splits (or unequal if needed)
- Dashboard shows current balances in friend group
- Friendly notifications without being pushy
- One-click settlement recording

---

### Persona 4: "Organized Oscar"
**Demographics:**
- Age: 42
- Occupation: Finance Manager
- Income: $110K/year
- Tech Savviness: Medium
- Device: iPhone 13

**Background:**
Oscar manages finances at work and brings that mindset home. He's very particular about tracking shared expenses with family, organized group trips, or his golf club. He wants complete visibility into spending and accurate record-keeping.

**Goals:**
- Detailed expense tracking with full audit trail
- Accurate balance calculations with no surprises
- Detailed reports on spending by category/person
- Complete data export for records

**Pain Points:**
- Existing apps lack depth of financial reporting
- Calculations sometimes seem off but hard to verify
- Manual reconciliation is time-consuming
- Lacks confidence in app accuracy

**How ExpenseShare Helps:**
- Detailed transaction history with all details
- Clear calculation methods for all splits
- Spending reports and analysis tools
- Export functionality for record-keeping

---

## USER ROLES & PERMISSIONS

### Role: Individual User

**Definition:** Standard user of the application, can create personal account and manage own expenses.

**Permissions:**
- Create a personal account with a verified email; add a unique username and optionally link a verified mobile number during onboarding
- Add friends to friend list
- Create expenses with friends
- View personal dashboard and balances
- Create groups
- Record personal settlements
- Edit own profile information
- Manage notification preferences
- Delete own account

**Restrictions:**
- Cannot edit expenses created by others (can only view)
- Cannot force settlements on others
- Cannot delete other users' groups (unless owner)
- Cannot access other users' full profile details beyond public info

---

### Role: Group Member

**Definition:** User participating in a group created by another user.

**Permissions:**
- View group dashboard and balances
- Add expenses to group
- View all group expenses and transactions
- Accept/decline group invitation
- Leave group (stops new expense participation)
- Comment on group expenses
- View group activity history

**Restrictions:**
- Cannot edit group name or settings (unless admin)
- Cannot remove other members
- Cannot delete group
- Cannot delete expenses created by others (original creator can)

---

### Role: Group Admin/Owner

**Definition:** User who created the group or was promoted to admin role.

**Permissions:**
- All Group Member permissions, plus:
- Edit group name, description, and image
- Add/remove group members
- Delete group
- Edit/delete any group expense
- View detailed group analytics
- Change group settings (currency, notification settings, etc.)
- Delegate admin role to other members

**Restrictions:**
- Must have at least one admin at all times
- Cannot remove all members (including self)

---

### Role: Premium Subscriber

**Definition:** User with active premium subscription.

**Permissions:**
- All Individual User permissions, plus:
- Advanced analytics and reports
- Receipt scanning with OCR
- Item-level expense splitting
- Unlimited receipts/attachments
- Advanced search and filtering
- Expense history export
- Early access to new features
- Priority customer support

---

### Role: Admin User (System)

**Definition:** Internal team member with backend admin capabilities.

**Permissions:**
- Access admin dashboard
- View aggregate usage statistics
- Manage user accounts (suspend, delete, etc.)
- Manage payment subscriptions
- View error logs and analytics
- Configure app settings
- Send announcements
- Access user data (with encryption) for support

**Restrictions:**
- Cannot edit user data without audit log
- Must follow data privacy policies
- API access revoked if account compromised

---

## FUNCTIONAL REQUIREMENTS

Functional requirements are organized by module and assigned unique IDs for traceability.

### AUTHENTICATION (AUTH) Requirements

#### AUTH-001: User Registration via Email
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users must be able to create an account with a full name, email address, password, and password confirmation. Email is the primary account credential and must be unique. An account must be email-verified before the user can access the application. After verification, the user is directed to onboarding, where they set a unique username and may link a mobile number after verifying it through OTP. Username and verified mobile number become alternative login identifiers.

**Positive Scenario:**
1. User taps "Create Account".
2. Enters full name, email address, password, and confirm password.
3. System validates all fields and confirms the passwords match.
4. System checks that the email is not already registered and creates the account in Firebase Authentication.
5. System sends a verification email.
6. User clicks the verification link.
7. The verified user is redirected to onboarding.
8. During onboarding, the user chooses a unique username and may link a mobile number after completing OTP verification.

**Negative Scenarios:**
- Email already registered → Show "Email already registered. Try logging in."
- Weak password → Show "Password must be at least 8 characters with one uppercase letter and one number."
- Invalid email → Show "Please enter a valid email address."
- Password mismatch → Show "Passwords do not match."
- Verification email not received → Offer a "Resend Verification Email" button.
- Username already in use → Ask the user to choose another username.
- Mobile OTP is invalid or expired → Do not link the number and allow the user to request another OTP.

**Validation:**
- Full name cannot be empty.
- Email format must be valid and email must be unique.
- Password must contain at least 8 characters, one uppercase letter, and one number.
- Confirm password must match password.
- Username must be unique.
- Mobile number must be verified through OTP before it is linked; a verified number can only be linked to one account.
- Email verification is required before account access.

**Edge Cases:**
- Verification email is delayed or not received; allow resend with rate limiting.
- User registers, closes the app, and returns; account remains pending until email verification.
- Repeated registration attempts for the same email are rate-limited.
- Username or mobile number is already mapped to another account; reject the duplicate.

**Acceptance Criteria:**
- ✓ User account is created in Firebase Authentication.
- ✓ Firebase sends an email verification link and unverified accounts cannot access the application.
- ✓ Successful verification routes the user to onboarding.
- ✓ User can set a unique username and link a mobile number only after OTP verification.
- ✓ Registration validation and error messages match the requirements above.

---

#### AUTH-002: User Login via Email, Username, or Mobile Number
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users must be able to log in with a single identifier field accepting a registered email address, username, or verified mobile number, together with the account password. Username and mobile number must resolve uniquely to an account. Authentication is handled securely through Firebase; email verification and active account status are required before access is granted.

**Positive Scenario:**
1. User opens the Login screen.
2. Enters an email address, username, or mobile number in the identifier field and enters a password.
3. System identifies the identifier type and resolves it to the account's Firebase email credential where needed.
4. Firebase validates the credentials; the system confirms that the email is verified and the account is active.
5. The authentication session is securely persisted and the user is redirected to the dashboard.

**Negative Scenarios:**
- Email not found → Show "Account not found. Please check your details or sign up."
- Username not found → Show "Username not found. Please check your details."
- Mobile number not registered → Show "Mobile number not registered."
- Incorrect password → Show "Incorrect password. Try again or reset your password."
- Email not verified → Show "Please verify your email before logging in."
- Account suspended → Show "Your account has been suspended."
- Too many failed attempts → Temporarily restrict attempts and show an appropriate message.

**Validation:**
- Accept email, username, or mobile number in the same identifier field.
- Username must uniquely identify one account.
- A mobile number must be verified and uniquely linked to one account.
- Email must be verified, password must match, and account must be active.
- Failed login attempts must be rate-limited.

**Edge Cases:**
- User is offline → Show a network error and retain an existing valid session where supported.
- User forgets password → Provide the Forgot Password flow.
- Multiple devices sign in → Allow simultaneous sessions.
- Username or mobile number changes → Require uniqueness and verification of the new identifier before using it for login.
- Multiple accounts attempt to use the same mobile number → Prevent duplicate linking.

**Acceptance Criteria:**
- ✓ Email, username, and verified mobile number work through the same login screen.
- ✓ Authentication is handled securely through Firebase.
- ✓ Email-unverified and suspended accounts cannot access the application.
- ✓ Failed login attempts are rate-limited.
- ✓ Session persists across app restarts and logout securely clears the authentication session.

**Login Screen UI:**
- Identifier field placeholder: "Email, Username or Mobile Number".
- Password field includes a show/hide option.
- Provide a Forgot Password link, Login button, and Create Account navigation link.

---

#### AUTH-003: Password Reset
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users must be able to reset forgotten passwords via email.

**Positive Scenario:**
1. User taps "Forgot Password" on login screen
2. Enters email address
3. Reset email sent within 2 seconds
4. User clicks email link (valid for 24 hours)
5. Enters new password
6. Password updated, can now log in with new password

**Negative Scenarios:**
- Email not found → Show "Email not registered"
- Reset link expired → Show "Reset link expired, request new one"
- New password too weak → Show password requirements
- New password same as old → Reject with message

**Validation:**
- Reset link valid for exactly 24 hours
- Reset link is single-use
- New password meets requirements

**Edge Cases:**
- User requests multiple reset emails (allow, latest link valid)
- User resets password then tries old password (must fail)
- Reset email delivered to spam folder (user experience issue, not functional requirement)

**Acceptance Criteria:**
- ✓ Password reset email sent via SendGrid
- ✓ Reset link valid for 24 hours only
- ✓ New password stored securely (bcrypt hash)
- ✓ User can login with new password immediately

---

#### AUTH-004: Social Login (Google/Facebook)
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can sign up and log in using Google or Facebook accounts.

**Positive Scenario:**
1. User taps "Sign Up with Google"
2. Browser opens Google login
3. User authenticates with Google
4. User is redirected back to app
5. Account created with email from Google
6. User is logged in

**Negative Scenarios:**
- User cancels social login → Return to login screen
- User account exists with same email → Merge accounts or ask which to use
- Social login fails → Show error "Could not connect to Google. Try again."

**Validation:**
- OAuth tokens valid
- Email from social provider is valid
- Account merging logic works correctly

**Edge Cases:**
- User tries to login with different social provider that has same email (allow, merge accounts)
- Social provider changes email (handle gracefully)

**Acceptance Criteria:**
- ✓ Firebase Social Authentication configured for Google and Facebook
- ✓ User can signup with Google or Facebook
- ✓ User can login with same social provider
- ✓ Email auto-populated from social provider

---

#### AUTH-005: Two-Factor Authentication (2FA)
**Type:** Security Feature  
**Priority:** P1

**Requirement:**
Users can optionally enable two-factor authentication via email OTP.

**Positive Scenario:**
1. User enables 2FA in settings
2. System sends OTP via email
3. User enters OTP in app
4. 2FA enabled, shown in settings
5. Next login requires OTP after password

**Negative Scenarios:**
- OTP expired (5 minutes) → Show "Code expired, request new one"
- OTP incorrect → Show "Invalid code, try again"
- User loses email access → Provide backup codes to disable 2FA

**Validation:**
- OTP is 6 digits
- OTP valid for exactly 5 minutes
- OTP can only be used once

**Edge Cases:**
- User enables 2FA, logs out, tries to login (should ask for OTP)
- User has 2FA enabled but doesn't have email access (use backup codes)
- User enters OTP from old request → Reject

**Acceptance Criteria:**
- ✓ OTP sent via email
- ✓ OTP valid for 5 minutes only
- ✓ OTP can be used only once
- ✓ Backup codes generated for account recovery
- ✓ 2FA can be disabled if user has backup code

---

#### AUTH-006: Session Management
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
System must manage user sessions securely and allow logout from multiple devices.

**Positive Scenario:**
1. User logs in on Device A
2. User logs in on Device B (from different location)
3. Both devices receive notifications
4. User logs out on Device A
5. Session on A is terminated
6. Session on B continues

**Negative Scenarios:**
- Session expired after inactivity → User must re-login
- Session token invalid → User must re-login
- Too many sessions → Revoke oldest session

**Validation:**
- Session tokens valid and stored securely
- Session expiry honored (24 hours or configurable)
- Session logout terminates immediately

**Edge Cases:**
- User logs in on 10 devices (allow, but track for security)
- User is logged in and their account is suspended (session terminated)
- Session storage corrupted (force re-login)

**Acceptance Criteria:**
- ✓ Session token stored securely in device keychain/secure storage
- ✓ Session expires after 24 hours of inactivity
- ✓ Session tokens include timestamp and user ID
- ✓ Logout from one device doesn't affect other devices
- ✓ User can view active sessions in settings

---

### FRIENDS MANAGEMENT (FRIEND) Requirements

#### FRIEND-001: Add Friend by Email
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users can add existing users as friends by searching for their email address.

**Positive Scenario:**
1. User taps "Add Friend"
2. Enters friend's email
3. System finds user with that email
4. User taps "Add"
5. Friend is added immediately
6. Both see each other in friends list

**Negative Scenarios:**
- Email not found → Show "User not found. Want to invite them?"
- Already friends → Show "Already friends with this person"
- User tries to add self → Show "You can't add yourself"

**Validation:**
- Email exists in system
- Email is verified (user completed onboarding)
- Email is not the current user

**Edge Cases:**
- Email belongs to multiple accounts (error, should be unique)
- User searches for email not registered (offer to invite)
- User adds friend, friend blocks them (should handle gracefully)

**Acceptance Criteria:**
- ✓ Friend added to both users' friend lists
- ✓ Both users can see each other immediately
- ✓ Both users receive notification
- ✓ Friendship appears in dashboard

---

#### FRIEND-002: Invite Friend via Email/Link
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users can invite non-registered users to join the app via email or shareable link.

**Positive Scenario:**
1. User taps "Invite Friend"
2. Enters friend's email
3. System generates unique invitation link
4. Invitation email sent with link
5. Friend clicks link
6. Sent to sign-up page with email pre-filled
7. Friend signs up
8. Friendship established automatically

**Negative Scenarios:**
- Email already registered → Ask if user wants to add as friend
- Email invalid → Show validation error
- Invitation link expired → Show "Link expired, request new one"
- User already invited that email → Show "Invite already sent to this email"

**Validation:**
- Email format is valid (RFC 5322)
- Email not already in system
- Invitation link valid for 30 days
- Invitation is single-use or expires

**Edge Cases:**
- User invites same person multiple times (track, don't send multiple emails)
- Invited user signs up with different email (manual friend add required)
- Invitation link shared publicly (rate limit by IP/user)

**Acceptance Criteria:**
- ✓ Invitation email sent via SendGrid
- ✓ Unique invitation link generated and tracked
- ✓ Link valid for 30 days
- ✓ When user signs up via link, friendship auto-created
- ✓ Invitation tracked in "Sent Invitations"

---

#### FRIEND-003: Accept/Decline Friend Request
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can accept or decline incoming friend requests.

**Positive Scenario:**
1. User receives friend request notification
2. Views friend request in app
3. Taps "Accept" or "Decline"
4. If Accept: Friendship created, both see each other
5. If Decline: Request deleted, no notification to other user

**Negative Scenarios:**
- Request already expired → Show "Request is no longer valid"
- User blocks incoming friend → Decline automatically

**Validation:**
- Friend request exists and is valid
- Friendship hasn't already been created

**Edge Cases:**
- Both users send friend requests simultaneously (merge into single friendship)
- User declines, then tries to add later (should work, no issue)
- Friendship request expires after 30 days (clean up)

**Acceptance Criteria:**
- ✓ Friend request stored with timestamp
- ✓ Request expires after 30 days
- ✓ Accepting creates friendship for both users
- ✓ Declining removes request (no notification to sender)

---

#### FRIEND-004: View Friend List
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users can view list of all their friends with balance information.

**Positive Scenario:**
1. User taps "Friends" tab
2. See list of all friends
3. Each friend shows:
   - Profile picture
   - Display name
   - Current balance (you owe vs. owed to you)
4. Tap friend → View full balance history
5. Can filter/search friends

**Negative Scenarios:**
- No friends yet → Show "No friends yet. Add someone!"
- Friend list empty → Show suggestions to add friends

**Validation:**
- Friend list loads from cache initially
- Syncs with backend for latest balances
- Balances are accurate as of last sync

**Edge Cases:**
- Very large friend list (1000+ friends) → Pagination required
- Some friends have $0 balance → Still show in list
- Friend blocks or deletes you → Handle gracefully

**Acceptance Criteria:**
- ✓ Friend list loads within 1 second
- ✓ Shows balance with each friend
- ✓ Sorted by recent activity or alphabetical
- ✓ Tap friend → View detailed history
- ✓ Search functionality works for finding friends

---

#### FRIEND-005: Remove Friend
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can remove friends from their friend list.

**Positive Scenario:**
1. Long-press friend → "Remove Friend" option
2. Confirm removal
3. Friendship deleted
4. Can still see settled history
5. Cannot create new expenses with that person

**Negative Scenarios:**
- Try to remove with unsettled balance → Warn "You have unsettled balance"
- Remove friend who is in group → Friend still in group for historical expenses

**Validation:**
- Friend exists in list
- Confirm action is intentional (require confirmation)

**Edge Cases:**
- Remove friend but expenses still exist (keep for history)
- Remove and re-add friend (treated as new friendship)
- One friend removes, other friend doesn't (handle asymmetric removal)

**Acceptance Criteria:**
- ✓ Removal requires confirmation dialog
- ✓ Friendship deleted from both users' lists
- ✓ Historical expenses preserved
- ✓ Notification sent to removed friend (optional)
- ✓ Cannot be re-undone

---

#### FRIEND-006: View Friend Profile
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can view detailed profile of a friend including transaction history.

**Positive Scenario:**
1. User taps on friend name
2. See friend's profile showing:
   - Display name and picture
   - Current balance with this friend
   - Full expense history
   - Settlement history
   - Total spent together
   - Number of expenses

**Negative Scenarios:**
- Friend's profile is private → Cannot view certain details

**Validation:**
- Friend exists
- User has permission to view profile

**Edge Cases:**
- Friend deleted account → Show "User no longer exists"
- Profile picture fails to load → Show default avatar
- Expense history very long → Paginate or lazy load

**Acceptance Criteria:**
- ✓ Profile loads within 2 seconds
- ✓ Shows balance clearly
- ✓ Expense history sortable by date, amount
- ✓ Can tap individual expense to view details

---

### EXPENSE (EXP) Requirements

#### EXP-001: Create Expense - Basic
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users can create expense with single payer and equal split.

**Positive Scenario:**
1. User taps "Add Expense" button
2. Selects "Who paid" (defaults to current user)
3. Enters amount (number only, in selected currency)
4. Enters description
5. Selects category
6. Selects participants (checkboxes of friends)
7. Auto-calculates equal split
8. Reviews summary
9. Taps "Save"
10. Expense created, balances updated, notification sent

**Negative Scenarios:**
- Amount is 0 → Show error "Amount must be greater than 0"
- Amount is negative → Reject
- No participants selected → Show error "Select at least 1 person"
- Description is empty → Allow but show warning
- Amount too large (>$1M) → Warn user to confirm

**Validation:**
- Amount is positive number
- Amount has valid currency decimal places (USD = 2, JPY = 0, etc.)
- At least 1 participant selected
- Payer is participant (unless it's reimbursement scenario)

**Edge Cases:**
- Payer not in participant list (this is reimbursement, allow but flag)
- Amount divided equally doesn't split evenly ($100 / 3 = $33.33, $33.34, $33.33)
- Select same person twice (prevent duplicate)
- Expense for group member who was removed from group (allow, they were there at time)

**Acceptance Criteria:**
- ✓ Expense stored in Firestore with all details
- ✓ Balances updated immediately for all participants
- ✓ Notifications sent to all participants (except payer)
- ✓ Expense appears in dashboard and activity feed
- ✓ Expense returned in API with correct split amounts
- ✓ Equal split calculated correctly with rounding to last person

---

#### EXP-002: Create Expense - Custom Split (Unequal Amounts)
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can create expense with custom amounts for each participant.

**Positive Scenario:**
1. Create expense flow same as EXP-001
2. At split selection, choose "Custom amounts"
3. See list of participants with input fields
4. Enter amount for each person
5. Total shown at bottom
6. If total doesn't match expense amount, show error
7. Enter exact total → "Save"

**Negative Scenarios:**
- Amounts don't total to expense amount → Show "Total must equal $100"
- Enter negative amount → Reject
- Leave participant without amount → Show error
- Amount has too many decimals → Show error "Max 2 decimals"

**Validation:**
- Sum of amounts equals total expense (to 2 decimal places)
- All amounts are non-negative
- Amount precision matches currency requirements

**Edge Cases:**
- Very small amounts ($0.01) → Validate, show warning if excessive
- Rounding creates mismatch by $0.01 → Allocate to last person
- Zero amount for participant → Ask to confirm (allow if intentional, e.g., not eating)

**Acceptance Criteria:**
- ✓ Split amounts match exactly (to currency precision)
- ✓ Error shown if amounts don't total
- ✓ Last person absorbs any rounding difference (1 cent)
- ✓ Expense stored with individual split amounts
- ✓ Balances calculated correctly from individual amounts

---

#### EXP-003: Create Expense - Percentage Split
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can split expense by percentages that must total 100%.

**Positive Scenario:**
1. Create expense flow same as EXP-001
2. At split selection, choose "By percentage"
3. See list of participants with percentage fields
4. Enter percentages (must total 100%)
5. App shows calculated amounts
6. Can adjust individual percentages
7. When total = 100%, save button enabled
8. Save expense

**Negative Scenarios:**
- Percentages total 99% → Show "Percentages must total 100%. Missing 1%"
- Percentages total 101% → Show "Percentages total 101%. Reduce by 1%"
- Percentage has too many decimals → Round to 2 decimals

**Validation:**
- Sum of percentages equals exactly 100.00%
- Each percentage is 0-100
- Decimal precision validated

**Edge Cases:**
- 1/3 of expense (33.33%, 33.33%, 33.34%) → Rounding handled
- Zero percentage for participant (allow, they don't pay)
- Decimal percentages like 33.5% → Allow

**Acceptance Criteria:**
- ✓ Percentages must total exactly 100%
- ✓ Amounts calculated from percentages shown for verification
- ✓ Rounding difference (cents) allocated to last person
- ✓ Expense stored with percentage and calculated split amounts

---

#### EXP-004: Create Expense - Item-Based Split (Premium Feature)
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can split expense by itemizing bill and assigning items to people.

**Positive Scenario:**
1. Create expense flow same as EXP-001
2. At split selection, choose "By items"
3. Add items:
   - Item name ("Steak dinner")
   - Quantity (1)
   - Unit price ($45.00)
   - Assigned to (John)
4. Add more items as needed
5. Add tax ($10.00) - split equally
6. Add tip ($8.00) - split equally
7. Review total and breakdown
8. Save expense
9. Each person's amount calculated from their items + share of tax/tip

**Negative Scenarios:**
- Item price is negative → Reject
- Item price is 0 → Warn but allow
- Items don't total to expense → Show discrepancy
- Item unassigned → Warn "This item not assigned to anyone"

**Validation:**
- Item prices are non-negative
- Items total to close to overall total (allowing tax/tip)
- Each item assigned to at least one person

**Edge Cases:**
- Shared item (appetizer split between 2 people) → Allow partial assignment
- Shared item split 50/50 → Calculate correctly
- Shared item split 70/30 → Calculate correctly
- Item with quantity > 1 → Calculate line item total
- Very long item list (50+ items) → Optimize UI, lazy load

**Acceptance Criteria:**
- ✓ Items added and displayed in list
- ✓ Running total shown as items added
- ✓ Each person's share calculated from items
- ✓ Tax and tip distributed according to rules
- ✓ Rounding handled gracefully
- ✓ Expense stored with itemization details

---

#### EXP-005: Create Expense - Shares/Units
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can split expense by shares or units (e.g., 3 shares for John, 1 share for Sarah).

**Positive Scenario:**
1. Create expense: "Cottage rental $600"
2. Choose "By shares" split
3. John: 3 shares
4. Sarah: 2 shares
5. Mike: 1 share
6. Total shares = 6
7. Per-share value = $600 / 6 = $100
8. John = $300, Sarah = $200, Mike = $100
9. Save expense

**Negative Scenarios:**
- Share count is 0 → Reject
- Share count is negative → Reject
- Participant has 0 shares → Remove from expense

**Validation:**
- Share counts are positive integers
- At least 1 person with shares > 0
- Total shares > 0

**Edge Cases:**
- Very large share counts (10,000+) → Allow, don't overflow
- Decimal shares (2.5) → Allow or disallow? (Proposal: allow for flexibility)
- One person all shares, others zero → Allow, just expense goes to one person

**Acceptance Criteria:**
- ✓ Share counts accepted as integers (or decimals)
- ✓ Per-share amount calculated correctly
- ✓ Individual amounts shown for verification
- ✓ Rounding handled with last person absorbing difference
- ✓ Expense stored with share counts and calculated amounts

---

#### EXP-006: Edit Expense
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can edit expense details after creation (amount, participants, split, description, etc.).

**Positive Scenario:**
1. User views expense in app
2. Swipes to edit or taps edit button
3. See all editable fields (amount, description, category, date, participants, split)
4. Make changes
5. Confirm changes
6. Balances recalculated
7. All affected users notified
8. Edit appears in activity feed

**Negative Scenarios:**
- Try to edit expense created by other user → Deny edit, show "Only creator can edit"
- Try to edit fully settled expense → Warn "Settling this will complicate things"
- Edit creates invalid split → Show error

**Validation:**
- Only creator can edit expense
- Changes are valid (amount > 0, participants exist, etc.)
- Balance recalculation is accurate

**Edge Cases:**
- Edit amount upward, person already paid → Notify of adjustment
- Edit participants to remove someone → Remove their balance obligation
- Edit participants to add someone → Calculate their new obligation
- Circular edits (edit same expense multiple times) → Handle with optimistic UI

**Acceptance Criteria:**
- ✓ Only expense creator can edit
- ✓ All fields editable (amount, payer, participants, split, etc.)
- ✓ Balances recalculated immediately
- ✓ Notification sent to affected users
- ✓ Edit history tracked (who changed what)
- ✓ Cannot edit if already settled (or warn user)

---

#### EXP-007: Delete Expense
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can delete an expense, with safeguards against accidental deletion.

**Positive Scenario:**
1. User taps edit on expense
2. Taps "Delete Expense"
3. Confirmation dialog shown
4. User confirms
5. Expense deleted
6. Balances recalculated
7. Notification sent to affected users
8. Deletion appears in activity feed

**Negative Scenarios:**
- Try to delete expense created by other user → Deny
- Delete without confirmation → Prevent accidental deletion

**Validation:**
- Only creator can delete
- Confirmation received

**Edge Cases:**
- Delete expense where someone already paid settlement → Warn "This may confuse settlements"
- Delete creates accounting inconsistency → Handle gracefully

**Acceptance Criteria:**
- ✓ Only creator can delete
- ✓ Confirmation required
- ✓ Expense removed from system
- ✓ Balances recalculated
- ✓ Activity log shows deletion
- ✓ Cannot be undone (or provide undo within 30 seconds)

---

#### EXP-008: Add Receipt/Attachment
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can attach receipt images or documents to expenses.

**Positive Scenario:**
1. Create or edit expense
2. Tap "Add Receipt" or "Add Attachment"
3. Choose from camera or photo library
4. Crop/rotate image
5. Image uploaded to storage
6. Expense linked to image
7. Receipt visible in expense details

**Negative Scenarios:**
- File too large (>10MB) → Compress and try again
- File format unsupported → Show error "Only images and PDFs supported"
- Upload fails → Show error and retry option

**Validation:**
- File is valid image or PDF
- File size < 10MB
- Upload successful to cloud storage

**Edge Cases:**
- Very old image (blur, hard to read) → Allow anyway
- Image upside down → Allow, user can rotate
- Multiple receipts per expense → Allow multiple attachments

**Acceptance Criteria:**
- ✓ Receipt image captured via camera or selected from library
- ✓ Image compressed and uploaded to cloud storage
- ✓ Image linked to expense
- ✓ Image visible in expense details (can zoom, pan)
- ✓ Can delete attachment

---

#### EXP-009: View Expense Details
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users can view full details of any expense including breakdown of who owes what.

**Positive Scenario:**
1. Tap on expense in list
2. See full expense screen showing:
   - Amount and currency
   - Description and category
   - Date
   - Who paid
   - Breakdown by person (each person's share)
   - Payer status (hasn't settled, partially settled, settled)
   - Receipt/attachments
   - Comments
   - Creation timestamp
   - Edit/delete options (if creator)

**Negative Scenarios:**
- Expense doesn't exist → Show "Expense not found"
- Access denied → Show "You don't have permission to view this"

**Validation:**
- Expense exists
- User has permission to view

**Edge Cases:**
- Very long comment list → Paginate
- Very large amounts → Display clearly without overflow
- Multiple currencies (if converted) → Show conversion details

**Acceptance Criteria:**
- ✓ All expense details visible
- ✓ Split breakdown clear and accurate
- ✓ Creator can edit/delete
- ✓ Others can only view
- ✓ Loads within 1 second

---

#### EXP-010: Filter and Search Expenses
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can search and filter expenses by date, person, category, amount, description.

**Positive Scenario:**
1. User taps "Search" or "Filter" in activity view
2. Can search by:
   - Description (keyword)
   - Person (who is involved)
   - Category (food, transport, etc.)
   - Date range
   - Amount (> $50, < $200)
   - Group
3. See filtered results

**Negative Scenarios:**
- No results found → Show "No expenses matching your search"
- Search returns too many results (1000+) → Paginate

**Validation:**
- Search terms are valid
- Filter criteria are valid
- Results match filter criteria

**Edge Cases:**
- Search for person with special characters → Handle correctly
- Amount filter with currencies (should it filter amount or converted amount?)
- Very long date range (10 years) → May be slow

**Acceptance Criteria:**
- ✓ Keyword search works for descriptions
- ✓ Can filter by person, category, date range
- ✓ Results update instantly
- ✓ Can combine multiple filters
- ✓ Results sorted by date (descending)

---

### GROUP (GROUP) Requirements

#### GROUP-001: Create Group
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can create groups to organize expenses with multiple people.

**Positive Scenario:**
1. User taps "Create Group"
2. Enters group name ("Europe Trip 2027")
3. Optionally enters description
4. Optionally selects group type (Trip, Apartment, Roommates, Other)
5. Selects members to add (from friends list)
6. Optionally uploads group image
7. Confirms creation
8. Group created
9. All members added and notified
10. Group appears on dashboard

**Negative Scenarios:**
- Group name is empty → Show error "Group name required"
- No members selected → Allow group with just creator (can add later)
- Same person added twice → Prevent duplicate

**Validation:**
- Group name is unique for user (or allow duplicates?)
- Members exist and are friends or found by email
- Group name non-empty

**Edge Cases:**
- Create group with 50+ members → Optimize UI
- User is only member → Allow
- Add member who is already in group → Prevent duplicate

**Acceptance Criteria:**
- ✓ Group created in Firestore with creator as admin
- ✓ All members notified via notification
- ✓ Group appears in app immediately
- ✓ Group can have custom image (uploaded to storage)
- ✓ Creator is marked as admin/owner

---

#### GROUP-002: Add Members to Group
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Group members can add new people to an existing group.

**Positive Scenario:**
1. User views group
2. Taps "Add Members" or settings icon
3. Searches for friends or enters email
4. Selects people to add
5. Sends invitations
6. New members added when they accept (or auto-added?)
7. Notification sent

**Negative Scenarios:**
- Already in group → Show "Already a member"
- Person doesn't exist → Offer to send invite link
- User not group admin → Deny ability to add (depending on permissions)

**Validation:**
- Person exists or email is valid
- Person not already in group
- User has permission to add (admin or member?)

**Edge Cases:**
- Add person with no account → Send invite link, add when they sign up
- Add multiple people at once → Handle bulk operation
- Add person who declined previous invite → Allow to try again

**Acceptance Criteria:**
- ✓ Members can be added to group
- ✓ New members notified
- ✓ New member can see group and all previous expenses
- ✓ New member's balances calculated correctly from previous expenses

---

#### GROUP-003: Remove Members from Group
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Group admins can remove members from group.

**Positive Scenario:**
1. Admin views group members list
2. Taps on member name
3. Chooses "Remove from group"
4. Confirms action
5. Member removed
6. Member notified
7. Member can still see settled history

**Negative Scenarios:**
- Try to remove last member → Prevent or allow group deletion
- Try to remove without being admin → Deny

**Validation:**
- User is admin
- Member is in group

**Edge Cases:**
- Remove member who has unsettled balance → Warn but allow
- Remove admin who is only admin → Prevent (at least one admin required)
- Member wants to leave (self-remove) → Allow anytime

**Acceptance Criteria:**
- ✓ Only admins can remove
- ✓ Member removed from group
- ✓ Notification sent to removed member
- ✓ Member can still view expense history

---

#### GROUP-004: View Group Dashboard
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can view a group's dashboard showing expenses, balances, and members.

**Positive Scenario:**
1. User taps on group name
2. See group dashboard:
   - Group name and image
   - Total spent in group
   - Balance summary (who owes what in this group)
   - List of group members with individual balances
   - List of recent expenses
   - Tabs: Overview, Expenses, People, Activity
3. Can tap on member to see their history with group
4. Can tap on expense to view details

**Negative Scenarios:**
- User not in group → Cannot view
- Group deleted → Show "Group no longer exists"
- Large group (100+ members) → Optimize rendering

**Validation:**
- User is member of group
- Group exists

**Edge Cases:**
- Very old group with 1000+ expenses → Pagination needed
- Group member was removed but expenses still show → Handle gracefully

**Acceptance Criteria:**
- ✓ Dashboard loads within 1 second
- ✓ Balances calculated correctly
- ✓ Expenses sorted by date (newest first)
- ✓ Can navigate between tabs
- ✓ Can tap to view individual expense details

---

#### GROUP-005: Edit Group Settings
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Group admins can edit group name, description, image, and other settings.

**Positive Scenario:**
1. Admin taps on group
2. Taps settings/edit icon
3. Can modify:
   - Group name
   - Description
   - Group image
   - Group type
   - Currency (default for group)
   - Notification settings
4. Saves changes
5. Changes appear immediately
6. All members notified of changes

**Negative Scenarios:**
- Try to edit without being admin → Deny
- Leave group name empty → Show error

**Validation:**
- User is admin
- Group name non-empty

**Edge Cases:**
- Change group currency (should existing expenses convert or stay in original?)
- Rename group to existing name (allow or prevent duplicates?)

**Acceptance Criteria:**
- ✓ Only admins can edit settings
- ✓ Changes saved immediately
- ✓ All members notified of changes
- ✓ Group name, image can be changed
- ✓ Default currency can be set

---

#### GROUP-006: Leave Group
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Group members can leave a group they're part of.

**Positive Scenario:**
1. Member views group
2. Taps menu
3. Chooses "Leave Group"
4. Confirms action
5. Member removed from group
6. Other members notified
7. Member can still see settled history

**Negative Scenarios:**
- Last member leaving → Group effectively archived
- Try to leave with unsettled balance → Warn but allow

**Validation:**
- User is member of group

**Edge Cases:**
- Last admin leaves → Transfer admin to another member or archive group
- Member leaves, later rejoins → Treated as new join?

**Acceptance Criteria:**
- ✓ Member can leave anytime
- ✓ Confirmation dialog shown
- ✓ Other members notified
- ✓ Historical expenses still visible to member

---

#### GROUP-007: Archive Group
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can archive completed groups to declutter their list.

**Positive Scenario:**
1. User views group
2. Taps menu
3. Chooses "Archive Group"
4. Confirms action
5. Group moved to "Archived" section
6. Can still view but can't add expenses

**Negative Scenarios:**
- Try to archive group with unsettled balances → Warn but allow

**Validation:**
- User is admin or creator

**Edge Cases:**
- Unarchive later → Should work
- Access archived group → Can view but cannot edit

**Acceptance Criteria:**
- ✓ Archived groups removed from main list
- ✓ Can view archived groups in separate section
- ✓ Cannot add expenses to archived group
- ✓ Can unarchive anytime

---

### BALANCE & SETTLEMENT (BAL/SETTLE) Requirements

#### BAL-001: Calculate User Balance
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
System must accurately calculate and display user's total balance with all friends.

**Positive Scenario:**
1. User looks at dashboard
2. See total balance showing:
   - "You owe $X to others"
   - "Others owe you $Y"
   - Or "You're all settled up"
3. Tap to see breakdown by person

**Negative Scenarios:**
- System has calculation error → Show incorrect balance (should be caught in testing)
- Offline → Show cached balance with "last synced" indicator

**Validation:**
- Balance calculated from all expenses
- Balance calculation accurate to 2 decimal places (or currency precision)
- Both positive and negative balances handled correctly

**Edge Cases:**
- Balance is $0.00 exactly → Show "All settled up"
- Balance is $0.01 (rounding error) → Show as $0.00 or $0.01?
- Multiple currencies → Convert all to base currency using historical rates

**Acceptance Criteria:**
- ✓ Total balance calculated correctly from all expenses
- ✓ Balances updated immediately when expense added
- ✓ Balances recalculated when expense edited/deleted
- ✓ Balances cached and updated in background
- ✓ Rounding handled correctly (2 decimal places)

---

#### BAL-002: Calculate Balance with Specific Person
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
System must calculate balance between two specific people.

**Positive Scenario:**
1. User taps on friend
2. See balance with that friend:
   - "You owe John $50"
   - Or "John owes you $75"
   - Or "You're settled with John"
3. See breakdown of all expenses between them
4. Can settle directly from this screen

**Negative Scenarios:**
- Friend account deleted → Show balance but note "Friend account closed"
- Friend removed you → Show "No longer friends" but show settled history

**Validation:**
- Balance calculated from all expenses involving both people
- Settlements accounted for in balance

**Edge Cases:**
- Complex circular scenario (A paid for B, B paid for A, C paid for both) → Calculate correctly
- Balance is very close to $0 but not quite (rounding) → Show clearly

**Acceptance Criteria:**
- ✓ Balance with individual person calculated correctly
- ✓ All expenses between them itemized
- ✓ Settlements recorded
- ✓ Net balance shown clearly
- ✓ Can tap to settle

---

#### BAL-003: Calculate Group Balance
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
System must calculate each member's balance within a group.

**Positive Scenario:**
1. User views group dashboard
2. See balance summary showing each member's status:
   - John: "You owe $150"
   - Sarah: "Owes you $50"
   - Mike: "Settled"
3. Total group expenses shown
4. Each member's total spending and amount owed shown

**Negative Scenarios:**
- Member leaves group → Balance still calculated from their participation
- Member blocked → Balance still shown but interaction limited

**Validation:**
- Balance calculated from all group expenses
- Settlements within group accounted for
- Multiple payers handled correctly

**Edge Cases:**
- Member added/removed mid-way → Expenses properly allocated
- Circular debts within group (A owes B, B owes C, C owes A) → Calculate correctly

**Acceptance Criteria:**
- ✓ Group balance calculated per member
- ✓ Total group expenses shown
- ✓ Each person's share calculated correctly
- ✓ Settlements recorded and reflected

---

#### BAL-004: Simplify Circular Debts
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
System should suggest optimal settlement path to minimize transactions.

**Positive Scenario:**
1. User views group with complex debts
2. See "Simplify debts" suggestion:
   - "John pays Mike $50"
   - "Mike pays Sarah $30"
   - Instead of 6 individual transactions
3. Can approve simplification
4. Settlement path stored for reference

**Negative Scenarios:**
- No circular debts → Show "Already simple"
- Calculation fails → Fallback to individual settlements

**Validation:**
- Circular debt algorithm works correctly
- Suggested path is optimal or near-optimal
- Settlements still correct after simplification

**Edge Cases:**
- Very complex scenario (10+ people, many transactions) → Algorithm performance
- Multiple valid simplifications → Show one reasonable option

**Acceptance Criteria:**
- ✓ Circular debt algorithm implemented correctly
- ✓ Suggests minimum transaction path
- ✓ User can approve/reject suggestion
- ✓ Settlement path documented

---

#### SETTLE-001: Record Settlement
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users can record payment settlement between two users.

**Positive Scenario:**
1. User taps on friend with balance
2. Taps "Settle Up"
3. See current balance ("You owe John $50")
4. Taps "Record Settlement"
5. Confirms amount ($50)
6. Marks as cash/Venmo/etc (optional)
7. Taps "Confirm"
8. Settlement recorded
9. Balance updated to $0
10. Both users notified

**Negative Scenarios:**
- Amount is 0 → Reject
- Amount more than owed → Warn "This is more than you owe"
- Amount less than owed → Record as partial settlement, balance updates

**Validation:**
- Amount is positive
- Amount doesn't exceed balance (warning allowed)
- Both users exist

**Edge Cases:**
- Partial settlement → Allowed, balance reflects new amount
- Over-payment → Allowed, creates credit for next time
- Settlement recorded while offline → Queue for sync

**Acceptance Criteria:**
- ✓ Settlement amount captured
- ✓ Settlement recorded with timestamp
- ✓ Both users notified
- ✓ Balances updated immediately
- ✓ Settlement appears in activity history
- ✓ Partial settlements allowed

---

#### SETTLE-002: Record Group Settlement
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can record settlement for entire group at once.

**Positive Scenario:**
1. User views group
2. Taps "Settle Group"
3. See optimized settlement path:
   - "John pays Mike $100"
   - "Mike pays Sarah $75"
4. User confirms they're making these payments
5. Settlements recorded
6. All group members notified
7. Group balances cleared

**Negative Scenarios:**
- Some settlements already made → Algorithm accounts for this
- User only partially settling → Can select subset of settlements

**Validation:**
- Settlement path is correct
- All amounts correct

**Edge Cases:**
- Group with 20+ members → Algorithm performance
- Partial group settlement → User selects which settlements to record

**Acceptance Criteria:**
- ✓ Group settlement path optimized
- ✓ User can select which settlements to record
- ✓ Balances updated correctly
- ✓ All members notified

---

#### SETTLE-003: View Settlement History
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can view history of all settlements.

**Positive Scenario:**
1. User views friend profile or group
2. Taps "Settlement History"
3. See list of all settlements:
   - Date, amount, who settled with whom
   - Payment method (if recorded)
4. Can tap settlement to view details

**Negative Scenarios:**
- No settlements → Show "No settlements recorded"

**Validation:**
- Settlement history loaded from database
- Settlements sorted by date

**Edge Cases:**
- Very long history (100+ settlements) → Paginate

**Acceptance Criteria:**
- ✓ Settlement history complete and accurate
- ✓ Sorted by date (most recent first)
- ✓ Shows all relevant details (who, what, when)
- ✓ Can search/filter

---

### CURRENCY (CUR) Requirements

#### CUR-001: Select Currency for Expense
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can select currency when creating expense.

**Positive Scenario:**
1. Create expense
2. At amount entry, see currency selector
3. Tap to change from default (e.g., USD to EUR)
4. See list of 100+ currencies
5. Select EUR
6. Amount entered in EUR
7. Expense created with EUR currency

**Negative Scenarios:**
- Currency not found → Can't proceed
- Very old/obsolete currency → Handle gracefully

**Validation:**
- Currency exists in system
- Currency has proper formatting rules

**Edge Cases:**
- User switches between currencies frequently → Remember recent
- Currency no longer in use (discontinued) → Allow for historical expenses

**Acceptance Criteria:**
- ✓ 100+ currencies supported
- ✓ User can easily select currency
- ✓ Recently used currencies shown for quick access
- ✓ Currency shown in app after selection

---

#### CUR-002: Handle Multiple Currencies in Balance
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
System correctly handles balance when expenses are in multiple currencies.

**Positive Scenario:**
1. User has expenses in USD and EUR
2. See balance showing:
   - In USD: $150 (owed to friend)
   - In EUR: €100 (owed by friend)
   - In USD equivalent: $250 total owed to friend
3. Tap to see conversion rates used

**Negative Scenarios:**
- Exchange rate unavailable → Use cached/most recent rate
- Rates have changed significantly → Warn user

**Validation:**
- Conversion calculated correctly
- Rates applied accurately

**Edge Cases:**
- Very old transactions (rates no longer available) → Use best available
- Cross-rate conversions (not direct to base currency) → Ensure correctness

**Acceptance Criteria:**
- ✓ Balances calculated correctly with multiple currencies
- ✓ Converted to base currency for display
- ✓ Conversion rates shown
- ✓ Historical rates preserved

---

#### CUR-003: Convert Currency on Settlement
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
When settling debt in different currency, system converts properly.

**Positive Scenario:**
1. User owes friend 100 EUR
2. Recording settlement in USD
3. See conversion: 100 EUR = $110 USD
4. Confirm amount
5. Settlement recorded in USD

**Negative Scenarios:**
- Rate unavailable → Show error or use latest available
- User manually enters different rate → Allow if confirmed by user

**Validation:**
- Conversion accurate using current rates
- Rates documented

**Edge Cases:**
- User disagrees with rate → Allow manual override
- Rate changes between viewing and confirming → Notify user

**Acceptance Criteria:**
- ✓ Settlement conversion accurate
- ✓ Rate shown to user before confirming
- ✓ Settlement recorded with rate used
- ✓ Can view rate used anytime

---

#### CUR-004: Display Currency Formatting
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
System displays amounts in proper currency format for each currency.

**Positive Scenario:**
1. USD amount shown as "$100.00"
2. EUR amount shown as "€100,00" (locale-aware)
3. JPY amount shown as "¥10,000" (no decimals)
4. INR amount shown as "₹8,500.50"

**Negative Scenarios:**
- Currency formatting not supported → Show code (USD 100.00)

**Validation:**
- Format matches currency standard
- Decimal places correct (USD=2, JPY=0, etc.)

**Edge Cases:**
- Locale-specific formatting (European vs. US) → Respect user locale
- RTL currencies → Display correctly

**Acceptance Criteria:**
- ✓ Currency symbols displayed correctly
- ✓ Decimal places correct per currency
- ✓ Locale-aware formatting
- ✓ Readable for all users

---

### NOTIFICATIONS (NOTIF) Requirements

#### NOTIF-001: Notify on Expense Creation
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users receive notification when expense is created involving them.

**Positive Scenario:**
1. User A creates expense with User B
2. User B receives notification within 2 seconds:
   - Title: "New expense from [User A]"
   - Body: "[User A] paid $50, you owe $25"
3. Tap notification → Goes to expense details
4. Can view full details

**Negative Scenarios:**
- User has notifications disabled for expenses → No notification
- User is creator of expense → No notification to self
- User offline when created → Notification queued, sent when online

**Validation:**
- Notification sent to all participants except creator
- Notification content accurate

**Edge Cases:**
- Very large groups (50+ people) → Send notification to all
- Expense created for user no longer in contacts → Still notify

**Acceptance Criteria:**
- ✓ Push notification sent within 2 seconds
- ✓ Notification includes key details (amount, payer)
- ✓ Tap opens expense details
- ✓ Notification respects user preferences

---

#### NOTIF-002: Notify on Settlement
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users receive notification when settlement is recorded involving them.

**Positive Scenario:**
1. User A records settlement with User B
2. User B receives notification:
   - Title: "[User A] settled up"
   - Body: "You received payment for $50"
3. Tap → Goes to settlement details

**Negative Scenarios:**
- User has notifications disabled → No notification
- User offline → Notification sent when online

**Validation:**
- Both users notified of settlement
- Amount is accurate

**Edge Cases:**
- Partial settlement → Notification shows partial amount
- Group settlement → All members notified

**Acceptance Criteria:**
- ✓ Both users notified of settlement
- ✓ Notification includes amount and parties
- ✓ Respects user notification preferences

---

#### NOTIF-003: Notify Outstanding Balance
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users receive periodic reminders about outstanding balances.

**Positive Scenario:**
1. User has unsettled balance > $20 for > 7 days
2. Receives notification:
   - Title: "You have outstanding balances"
   - Body: "You owe John $50, Sarah $30"
3. Can tap to view dashboard

**Negative Scenarios:**
- User disabled balance reminders → No notification
- Balance < $5 → No reminder needed

**Validation:**
- Reminder sent only if balance unpaid for configurable period
- Amount threshold and time threshold configurable

**Edge Cases:**
- User only has $5 owed → May want reminders anyway
- Reminder sent too frequently → Annoys users

**Acceptance Criteria:**
- ✓ Reminders sent after configurable period (default 7 days)
- ✓ User can customize or disable
- ✓ Only for significant balances (configurable, default $5)

---

#### NOTIF-004: Notification Preferences
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can customize notification preferences.

**Positive Scenario:**
1. User goes to Settings → Notifications
2. Can toggle:
   - Expense notifications (on/off)
   - Settlement notifications (on/off)
   - Balance reminders (on/off)
   - Frequency (immediate, daily digest, weekly digest)
   - Quiet hours (9 PM - 8 AM no notifications)
   - Per-person muting (mute notifications from specific person)
   - Per-group muting (mute group notifications)
3. Saves preferences

**Negative Scenarios:**
- All notifications disabled → User never informed of activity

**Validation:**
- Preferences stored in user profile
- Respected by notification system

**Edge Cases:**
- Quiet hours span midnight (9 PM - 8 AM) → Handle correctly
- User disables all notifications → Consider warning

**Acceptance Criteria:**
- ✓ User can customize all notification types
- ✓ Can set quiet hours
- ✓ Can mute specific people/groups
- ✓ Preferences saved and honored

---

### ACTIVITY & HISTORY (ACTIVITY) Requirements

#### ACTIVITY-001: Display Activity Feed
**Type:** Core Feature  
**Priority:** P0 (MVP)

**Requirement:**
Users can view chronological feed of all expenses and settlements.

**Positive Scenario:**
1. User taps "Activity" tab
2. See list of all activities (newest first):
   - Expense added: "[Person A] paid [Amount] for [Description]"
   - Settlement: "[Person A] settled with [Person B] for [Amount]"
   - Group changes: "Member added", "Group archived"
3. Tap activity → View details
4. Infinite scroll → Load more as scroll down

**Negative Scenarios:**
- No activities → Show "No activities yet"
- Very old history (10 years) → Pagination required

**Validation:**
- Activities loaded in reverse chronological order
- All activities from all friends/groups shown

**Edge Cases:**
- Activity from deleted account → Show "[Unknown user]"
- Activity for deleted expense → Show "Expense deleted"
- Very high volume (100+ activities/day) → Performance optimization

**Acceptance Criteria:**
- ✓ Activity feed loads quickly (from cache)
- ✓ Infinite scroll works smoothly
- ✓ Tap to view full details
- ✓ All activity types included

---

#### ACTIVITY-002: Filter and Search Activity
**Type:** Enhanced Feature  
**Priority:** P1

**Requirement:**
Users can search and filter activity by person, type, date, amount.

**Positive Scenario:**
1. User taps filter/search icon
2. Can filter by:
   - Person (show only activities involving John)
   - Type (Expenses only, Settlements only)
   - Date range (last 30 days, custom range)
   - Amount (greater than, less than)
3. Apply filters
4. See filtered results

**Negative Scenarios:**
- No results found → Show "No activities matching filters"
- Filter too restrictive → Show empty with helpful message

**Validation:**
- Filters applied correctly
- Results match filter criteria

**Edge Cases:**
- Complex filter combinations → Performance
- Very large date range → May be slow

**Acceptance Criteria:**
- ✓ Can filter by person, type, date, amount
- ✓ Multiple filters can be combined
- ✓ Results update instantly
- ✓ Can clear filters easily

---

### SETTINGS & PROFILE (SETTINGS) Requirements

#### SETTINGS-001: Edit User Profile
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can edit their profile information.

**Positive Scenario:**
1. User taps Settings → Edit Profile
2. Can edit:
   - Display name
   - Bio/About (optional)
   - Profile picture
3. Saves changes
4. Changes appear immediately
5. Other users see updated profile

**Negative Scenarios:**
- Display name empty → Show error "Name required"
- Profile picture too large → Compress
- Display name taken by another user → Check if okay

**Validation:**
- Display name non-empty
- Profile picture is valid image
- Changes saved to database

**Edge Cases:**
- Display name contains special characters → Allow if safe
- Profile picture is very large → Resize server-side

**Acceptance Criteria:**
- ✓ All profile fields editable
- ✓ Changes saved immediately
- ✓ Profile picture uploading and storing
- ✓ Changes visible to others

---

#### SETTINGS-002: Manage Account Settings
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can manage account settings like email, password, two-factor authentication.

**Positive Scenario:**
1. User taps Settings → Account
2. Can:
   - Change password
   - Add/remove email
   - Enable/disable 2FA
   - View active sessions
   - Log out from other devices
3. Makes changes

**Negative Scenarios:**
- Current password incorrect → Reject password change
- New password too weak → Show requirements
- Cannot remove last email → Show error

**Validation:**
- Current password verified before allowing changes
- New password meets requirements
- Changes processed securely

**Edge Cases:**
- User loses access to email (2FA) → Account recovery process
- Multiple concurrent sessions → Allow viewing and terminating

**Acceptance Criteria:**
- ✓ Password changeable
- ✓ Email manageable
- ✓ 2FA can be enabled/disabled
- ✓ Sessions can be managed
- ✓ All changes require current password verification

---

#### SETTINGS-003: Choose Base Currency
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can set their preferred base currency for displaying balances.

**Positive Scenario:**
1. User taps Settings → Preferences
2. Selects "Base Currency"
3. Chooses from 100+ currencies
4. All balances now shown in selected currency
5. Historical expenses converted using rates from time of transaction

**Negative Scenarios:**
- No currency selected → Defaults to system/region default
- Currency change doesn't auto-convert historical → Manual sync needed

**Validation:**
- Currency exists in system
- Conversion rates available for historical expenses

**Edge Cases:**
- User changes currency frequently → May be confusing
- Very old transactions (rates no longer available) → Use best available

**Acceptance Criteria:**
- ✓ Base currency selectable from 100+ options
- ✓ All balances displayed in selected currency
- ✓ Historical expenses converted with original rates
- ✓ Setting persisted across sessions

---

#### SETTINGS-004: Set Notification Preferences
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can customize all notification settings.

**Positive Scenario:**
1. User taps Settings → Notifications
2. Can toggle:
   - Expense notifications
   - Settlement notifications
   - Balance reminders
3. Can set:
   - Quiet hours (9 PM - 8 AM)
   - Digest frequency (immediate, daily, weekly)
4. Can mute specific people/groups
5. Saves preferences

**Negative Scenarios:**
- All notifications disabled → User never informed (consider warning)

**Validation:**
- Preferences stored in user profile
- Notification system respects preferences

**Edge Cases:**
- Quiet hours span midnight → Handle correctly
- Very granular muting (mute 100+ people) → UI performance

**Acceptance Criteria:**
- ✓ All notification types toggleable
- ✓ Quiet hours configurable
- ✓ Can mute specific people/groups
- ✓ Preferences persisted

---

#### SETTINGS-005: Delete Account
**Type:** Core Feature  
**Priority:** P1

**Requirement:**
Users can permanently delete their account.

**Positive Scenario:**
1. User taps Settings → Account → Delete Account
2. Confirmation dialog with warnings
3. User confirms
4. Account deleted
5. All personal data removed (per privacy policy)
6. User data for expenses/settlements retained (for history)
7. User logged out and redirected to login

**Negative Scenarios:**
- Try to delete with unsettled balances → Warn but allow
- Cannot undo deletion → Make clear

**Validation:**
- Confirmation received from user
- Account actually deleted from system

**Edge Cases:**
- User data referenced in many expenses → Keep expense records
- Grace period for account recovery → Optional feature (not required for MVP)

**Acceptance Criteria:**
- ✓ Confirmation required (can't be accidental)
- ✓ Account removed from active users
- ✓ User data cleaned up (per GDPR/privacy policy)
- ✓ Expense/settlement history preserved
- ✓ User logged out

---

## NON-FUNCTIONAL REQUIREMENTS

### Performance Requirements

| Metric | Target | Rationale |
|--------|--------|-----------|
| App Launch Time | < 2 seconds | First impression, users expect quick load |
| Dashboard Load | < 1 second | Most frequent action, cached data |
| Expense Creation | < 2 seconds | Core action, should feel fast |
| Balance Calculation | < 100 ms | Real-time feel |
| API Response Time (p95) | < 500 ms | User experience, feel responsive |
| Search Results | < 1 second | Users expect instant search |
| Offline Mode | Full functionality | Allow work without internet |

### Scalability Requirements

| Component | Capacity | Timeline |
|-----------|----------|----------|
| Concurrent Users | 100K CCU | Year 2 |
| Total Expenses | 100M+ | Year 2 |
| Data Volume | 50 GB+ | Year 2 |
| API Requests/sec | 10K+ RPS | Peak traffic |

### Security Requirements

1. **Authentication**
   - Secure password hashing (bcrypt with salt)
   - HTTPS for all communications
   - Secure token storage in device keychain/secure storage
   - Session management with token expiry
   - Multi-factor authentication support

2. **Data Protection**
   - Encryption in transit (TLS 1.2+)
   - User data encrypted at rest (optional for MVP)
   - Secure deletion of sensitive data
   - No logging of sensitive information

3. **Authorization**
   - Role-based access control (RBAC)
   - Only users involved in expense can view/edit
   - Only creator can delete expense
   - Only admin can manage group settings

4. **Fraud Prevention**
   - Rate limiting on login attempts
   - Detection of unusual patterns
   - Validation of amounts (prevent extreme values)
   - Idempotency for settlements (prevent double-settling)

### Reliability Requirements

1. **Uptime**
   - Backend: 99.5% uptime (SLA)
   - App should handle backend downtime gracefully

2. **Data Integrity**
   - Balance calculations always accurate
   - No data loss during sync
   - Atomic transactions for critical operations

3. **Disaster Recovery**
   - Regular backups (daily)
   - Recovery Time Objective (RTO): < 1 hour
   - Recovery Point Objective (RPO): < 1 hour
   - Database replication for HA

### Availability Requirements

1. **Offline Mode**
   - Users can view cached expenses
   - Can create expenses offline (sync when online)
   - Can view balances from cache
   - Clear indication when offline

2. **Network Resilience**
   - Handle network switching (WiFi ↔ Cellular)
   - Automatic retry with exponential backoff
   - Conflict resolution for concurrent updates
   - Graceful degradation

### Usability Requirements

1. **Accessibility**
   - WCAG 2.1 AA compliance
   - Screen reader support
   - Text scaling support
   - Color contrast ratios
   - Touch target minimum 48x48 dp

2. **Localization**
   - Multi-language support (at least 10 languages initially)
   - Locale-aware number and currency formatting
   - Date/time formatting per locale
   - Right-to-left language support

3. **Device Support**
   - iOS 12+ (minimum)
   - Android 8+ (minimum)
   - Support for screen sizes 4.5" - 7"
   - Tablets (optional for MVP)

### Compatibility Requirements

- Flutter stable channel (latest)
- Firebase compatible versions
- Support for major payment processors

---

## COMPLETE FEATURE DESCRIPTIONS

[Feature descriptions are detailed in the Feature Inventory document and functional requirements above. This section references those detailed specifications.]

---

## BUSINESS RULES

### Expense Rules

**BR-001: Payer Must Be Participant**
- When creating expense, the person who paid must be included in the split
- Exception: Reimbursement scenario where payer covers for non-participants (flag as special case)

**BR-002: At Least One Participant Required**
- Expense cannot be created with zero participants
- Payer counts as participant

**BR-003: Expense Amount Must Be Positive**
- Amount must be > 0
- Negative amounts represent refunds (future feature, not MVP)

**BR-004: Rounding Rules**
- All amounts rounded to currency-specific precision (USD: 2 decimals, JPY: 0)
- When splitting creates rounding, last person absorbs difference (gets rounded amount)
- Maximum rounding difference: 1 currency unit (1 cent for USD)

**BR-005: Multiple Payers Are Paid Their Shares**
- When expense has multiple payers, each payer is credited for their portion
- Remaining participants each owe their share to those who paid more

**BR-006: Only Creator Can Edit/Delete Expense**
- Other participants cannot modify expense
- Group admins can edit/delete if needed (future feature)

**BR-007: Deleted Expense Cannot Be Recovered**
- Soft delete for history, but marked as deleted
- Balance recalculated immediately
- Cannot be undone (or 30-second undo only)

### Balance Rules

**BR-008: Balance Is Directional**
- "You owe John $50" ≠ "John owes you $50"
- System tracks direction explicitly

**BR-009: Settlements Clear Exact Amount Owed**
- Settlement of $50 when $50 owed clears the balance completely
- Over-settlement creates credit (zero balance, can be noted)
- Under-settlement reduces balance by settlement amount

**BR-010: Circular Debts Are Resolved**
- If A owes B $50 and B owes A $50, they can settle to $0
- More complex cycles use settlement algorithm

**BR-011: Balance Includes Only Unsettled Expenses**
- Settled expenses don't contribute to balance
- But settlement history preserved for reference

### Group Rules

**BR-012: Groups Are Independent from Friends**
- Friend relationships separate from group membership
- Can add person to group without being friends
- Invite links allow non-friends to join groups

**BR-013: Group Currency Is Default for Group Expenses**
- If group set to USD, expenses default to USD
- Can override per expense

**BR-014: Group Admin Required At All Times**
- Must have at least one admin
- Cannot remove all admins
- Cannot leave if only admin (unless group has ≥2 admins)

**BR-015: Expenses Before Member Joined Still Apply**
- If member joins group, previous expenses still apply
- Member's balance updated for all group expenses

### Currency Rules

**BR-016: Exchange Rates Fixed at Expense Time**
- Rate stored at time of expense creation
- Rate doesn't change if market rate changes
- Historical accuracy preserved

**BR-017: Base Currency For Conversion**
- Each user has base currency preference
- Balances displayed in base currency
- Multi-currency expenses converted using historical rates

**BR-018: Unsupported Currencies Handled Gracefully**
- If currency not found, show error and prevent expense creation
- Or provide code (USD) if symbol not available

### Notification Rules

**BR-019: No Self-Notifications**
- User who creates expense doesn't receive notification
- Only participants notified

**BR-020: Bulk Notifications Are Throttled**
- If creating expense for 100 people, don't send 100 notifications instantly
- Batch send with small delays (100 ms between batches)

**BR-021: Notifications Respect Preferences**
- If user disables expense notifications, don't send
- Quiet hours respected (9 PM - 8 AM)
- Muted people/groups don't generate notifications

---

## EXPENSE SPLITTING RULES

### Equal Split
**Rule ES-001:** Each participant pays the same amount.
```
Per-person share = Total expense / Number of participants
```
**Example:** $100 split 3 ways = $33.33, $33.33, $33.34

### Unequal/Custom Split
**Rule ES-002:** Each participant pays specified amount.
```
Participant amounts sum to total expense
```
**Example:** John $30, Sarah $20, Mike $50 = $100

### Percentage Split
**Rule ES-003:** Each participant pays percentage of total.
```
Participant amount = Total * (Participant percentage / 100)
Percentages must sum to exactly 100%
```
**Example:** John 50%, Sarah 30%, Mike 20% of $100 = $50, $30, $20

### Shares/Units Split
**Rule ES-004:** Expense divided into equal units/shares.
```
Participant amount = Total / Total shares * Participant shares
```
**Example:** Total $600, John 3 shares, Sarah 2 shares, Mike 1 share
- Total shares = 6
- Per share = $100
- John: $300, Sarah: $200, Mike: $100

### Item-Based Split
**Rule ES-005:** Participants responsible for specific items.
```
Participant amount = Sum of their items + (Tax + Tip) * ratio
```
**Rules:**
- Each item assigned to one or more participants
- Tax/tip distributed equally among all participants
- Rounding difference assigned to last person

**Example:**
- Steak ($45) → John
- Salad ($20) → Sarah
- Appetizer ($15) → John, Sarah (50/50)
- Tax ($8) → Split equally
- Tip ($7) → Split equally

**Calculation:**
- John: $45 + $7.50 (appetizer) + $7.50 (tax/tip) = $60
- Sarah: $20 + $7.50 (appetizer) + $7.50 (tax/tip) = $35

### Rounding Rules
**Rule ES-006:** Handle rounding in splits.
```
If sum of rounded amounts ≠ total:
  Last participant amount = Total - Sum of other participants
```
**Example:** $100 / 3 people
- Person 1: $33.33
- Person 2: $33.33
- Person 3: $33.34 (absorbs rounding)

---

## CURRENCY HANDLING RULES

### Exchange Rate Rules

**Rule CUR-001:** Use historical rates
- Rate stored at time of expense creation
- Rate doesn't change with market fluctuations
- For historical accuracy

**Rule CUR-002:** Conversion formula
```
USD Amount = Foreign Amount * Exchange Rate
```

**Rule CUR-003:** Rate sources and fallbacks
1. Primary: Real-time API (OpenExchangeRates, XE)
2. Fallback: Cached rate from previous hour
3. Last resort: Historical rate from day of expense

**Rule CUR-004:** Rounding per currency
- USD, EUR, GBP, etc.: 2 decimals
- JPY, KRW, etc.: 0 decimals
- BTC, ETH: 8 decimals (future)

### Display Rules

**Rule CUR-005:** Format currency per locale
```
USD: $100.00 (US locale)
EUR: 100,00€ (European locale)
INR: ₹8,500.50 (Indian locale)
JPY: ¥10,000 (no decimals)
```

**Rule CUR-006:** Show conversion rate
When displaying converted amount, show rate used:
```
100 EUR = $110 USD (1 EUR = 1.10 USD)
```

---

## BALANCE CALCULATION REQUIREMENTS

### Core Balance Calculation

**Algorithm BAL-001: Net Balance Between Two Users**

```
Balance = Sum(All expenses involving both users) - Sum(All settlements between users)

For each expense:
  If User A is payer and User B is participant:
    If User B owes $X:
      Add $X to balance (User A is owed)
  If User B is payer and User A is participant:
    If User A owes $X:
      Subtract $X from balance (User A owes)

Net Balance = Final sum
  Positive = User B owes User A
  Negative = User A owes User B
  Zero = Settled up
```

**Example:**
- Expense 1: John paid $100, Sarah's share: $50 → Sarah owes John $50
- Expense 2: Sarah paid $60, John's share: $30 → John owes Sarah $30
- Settlement: John pays Sarah $20
- Net Balance: $50 - $30 - $20 = $0 (settled up)

### Group Balance Calculation

**Algorithm BAL-002: Individual Balance in Group**

```
GroupBalance(Member) = Sum(Member's share in all group expenses) - Sum(Member's payments in all group expenses)

For each expense in group:
  Calculate member's share (using splitting algorithm)
  If member paid: Subtract from balance
  If member didn't pay but is participant: Add share to balance

Final balance = What member owes minus what others owe member within group
```

### Circular Debt Resolution

**Algorithm BAL-003: Simplify Circular Debts (Graph Algorithm)**

```
1. Create directed graph of all debts
2. Find all cycles
3. For each cycle:
   - Find minimum owed amount in cycle
   - Reduce all debts by minimum amount
   - Remove zero-value debts
4. Return simplified set of transactions

Optimization: Minimize transaction count
```

**Example:**
- A owes B: $100
- B owes C: $60
- C owes A: $40

Circular cycle detected: A → B → C → A
- Minimum in cycle: $40
- After reduction:
  - A owes B: $60
  - B owes C: $20
  - C owes A: $0
- Transactions reduced from 3 to 2

### Multi-Currency Balance

**Algorithm BAL-004: Convert to Base Currency**

```
1. Get user's base currency preference (e.g., USD)
2. For each outstanding balance:
   - If same currency as base: Use as-is
   - If different currency: Convert using historical rate from expense date
3. Sum all converted amounts
4. Display total in base currency

For display:
  "You owe: $200 USD equivalent"
  Breakdown: $150 (from direct USD expenses) + $50 (from €45 EUR expenses converted at 1.11 rate)
```

---

## SETTLEMENT REQUIREMENTS

### Settlement Recording

**Rule SETTLE-001: Settlement Atomicity**
- Settlement record created only if balance update succeeds
- No partial settlements stored

**Rule SETTLE-002: Settlement Idempotency**
- Same settlement recorded twice = one settlement (prevent double-settling)
- Use unique settlement ID and timestamp to track

**Rule SETTLE-003: Settlement Validation**
- Cannot settle more than owed (can warn and allow)
- Cannot settle negative amounts
- Both parties notified

### Settlement Matching

**Rule SETTLE-004: Settlement Matching**
- System tracks which user initiated settlement
- Both users must acknowledge settlement for final confirmation (future feature)
- For MVP: One user records, both notified

### Group Settlement

**Rule SETTLE-005: Group Settlement**
- Can record multiple settlements at once
- Each settlement treated atomically
- If any fails, entire group settlement rolled back (or partial success with notification)

---

## ACCEPTANCE CRITERIA

### For Each Feature
Features must meet these acceptance criteria to be considered complete:

1. **Functional Correctness**
   - Feature works as specified in requirements
   - All positive and negative scenarios tested
   - Edge cases handled

2. **Code Quality**
   - Code is clean, readable, well-commented
   - Follows Dart/Flutter style guidelines
   - No technical debt introduced

3. **Testing**
   - Unit tests written (>80% coverage)
   - Integration tests for critical paths
   - Edge cases tested
   - Error scenarios tested

4. **Performance**
   - Meets performance requirements
   - No memory leaks
   - Proper resource cleanup

5. **User Experience**
   - UI is intuitive and fast
   - Error messages are clear and actionable
   - Loading states shown where appropriate
   - Smooth animations and transitions

6. **Data Integrity**
   - Balance calculations always correct
   - No data loss on failure
   - Proper error handling

7. **Documentation**
   - Code is well-commented
   - Complex algorithms documented
   - API endpoints documented
   - Known limitations noted

---

## FIREBASE REQUIREMENTS

### Authentication Service
- **Service:** Firebase Authentication
- **Methods:** Email/password for primary account authentication; Firebase Phone Authentication for mobile-number OTP verification; Google and Facebook social login (P1)
- **Features:**
  - Email verification
  - Password reset
  - Session management
  - 2FA via email OTP
  - Verified mobile-number OTP for linking a unique alternative login identifier
  - Secure username/mobile-number-to-account lookup for the unified login field

**Configuration:**
```
- Enable email/password provider
- Enable phone authentication for OTP verification
- Enable Google provider
- Enable Facebook provider
- Configure custom claims for user roles
```

### Realtime Database / Firestore
- **Service:** Cloud Firestore (preferred over Realtime Database)
- **Collections:**
  - `users/` - User profiles and settings, including unique username and verification state
  - Private identifier mappings - Unique username and verified mobile number to Firebase user ID; clients must not be able to enumerate mappings or read another user's email through lookup
  - `friends/` - Friendship relationships
  - `expenses/` - Expense records
  - `groups/` - Group records
  - `settlements/` - Settlement records
  - `activities/` - Activity feed
  - `notifications/` - Notification records

**Indexes Required:**
- `users`: userId, email, createdAt
- `expenses`: userId, groupId, date, amount
- `groups`: ownerId, members, createdAt
- `settlements`: participants, date, amount
- `activities`: userId, timestamp, type

### File Storage
- **Service:** Cloud Storage
- **Buckets:**
  - `profile-pictures/` - User avatars
  - `receipts/` - Expense receipts
  - `group-images/` - Group photos
- **Retention Policy:** Auto-delete unused files after 180 days

### Cloud Functions
- **Function Types:**
  - **Triggers:**
    - On expense created → Calculate balances, send notifications
    - On settlement recorded → Update balances, send notifications
    - On user deleted → Clean up data
  - **Scheduled:**
    - Daily: Send balance reminder notifications
    - Weekly: Generate activity digests
    - Hourly: Sync exchange rates

**Functions to Implement:**
- `onExpenseCreated()` - Trigger balance calculation
- `onExpenseDeleted()` - Recalculate balances
- `onSettlementRecorded()` - Update balances
- `calculateBalances()` - Recalculate all balances in background
- `sendNotification()` - Push notification sender
- `generateActivityDigest()` - Weekly summary

### Security Rules
- Firestore security rules enforce:
  - Users can only read own data
  - Users can read friends' public data
  - Users can only edit own expenses
  - Admins can edit group settings
  - Proper validation of all writes

**Example Rules:**
```
match /users/{userId} {
  allow read: if request.auth.uid == userId || request.auth.uid in resource.data.friends;
  allow write: if request.auth.uid == userId;
}

match /expenses/{expenseId} {
  allow read: if request.auth.uid in resource.data.participants;
  allow create: if request.auth.uid == request.resource.data.payer;
  allow update, delete: if request.auth.uid == resource.data.creator;
}

match /groups/{groupId} {
  allow read: if request.auth.uid in resource.data.members;
  allow create: if request.auth.uid == request.resource.data.creator;
  allow update, delete: if request.auth.uid == resource.data.admin;
}
```

### Performance Optimization
- Enable offline persistence
- Use collection caching
- Implement lazy loading for large lists
- Use query batching for balance calculations

---

## MVP SCOPE

### In Scope for MVP (P0 Features)

**Modules to Implement:**
1. Authentication (email/password registration and verification, login by email/username/verified mobile number, password reset, persistent session)
2. User Profiles (basic profile data, avatar)
3. Friends (add by email, view friend list, remove)
4. Expenses (create basic expense, equal split, edit, delete, view)
5. Balance Calculation (basic balance, settlement)
6. Settlements (record settlement, view history)
7. Activity Feed (view activities, basic filtering)
8. Dashboard (view balance, quick actions)
9. Notifications (basic expense/settlement notifications)
10. Settings (profile settings, notification preferences)

**Not Included in MVP:**
- Groups
- Advanced splitting (percentages, shares, items)
- Multiple payers
- Multiple currencies (use single currency only)
- Premium features
- Advanced analytics
- Social login
- 2FA
- OCR receipt scanning
- Advanced search and reporting

**MVP Database Schema:**
```
Users
├── userId (PK)
├── email
├── displayName
├── profilePictureUrl
├── createdAt
└── settings

Friends
├── friendshipId (PK)
├── user1Id
├── user2Id
└── createdAt

Expenses
├── expenseId (PK)
├── payerId
├── description
├── amount
├── category
├── date
├── participants (array of userId: amount)
├── createdBy
├── createdAt
└── updatedAt

Settlements
├── settlementId (PK)
├── fromUserId
├── toUserId
├── amount
├── date
├── notes
└── createdAt

Activities
├── activityId (PK)
├── userId
├── type (expense_created, expense_deleted, settlement_recorded)
├── entityId (expenseId, settlementId)
├── timestamp
└── data (JSON payload)
```

### MVP Feature List

| Feature | Module | Status |
|---------|--------|--------|
| Email registration | AUTH | ✓ Included |
| Email login | AUTH | ✓ Included |
| Password reset | AUTH | ✓ Included |
| Edit profile | SETTINGS | ✓ Included |
| Add friends by email | FRIEND | ✓ Included |
| View friend list | FRIEND | ✓ Included |
| Remove friends | FRIEND | ✓ Included |
| Create expense (equal split) | EXP | ✓ Included |
| Edit expense | EXP | ✓ Included |
| Delete expense | EXP | ✓ Included |
| View expense details | EXP | ✓ Included |
| View balance with friend | BAL | ✓ Included |
| View total balance | BAL | ✓ Included |
| Record settlement | SETTLE | ✓ Included |
| View settlement history | SETTLE | ✓ Included |
| Activity feed | ACTIVITY | ✓ Included |
| Dashboard | DASHBOARD | ✓ Included |
| Notifications | NOTIF | ✓ Included (basic) |
| Settings | SETTINGS | ✓ Included |
| **Groups** | GROUP | ✗ P1 |
| **Custom split amounts** | EXP | ✗ P1 |
| **Percentage split** | EXP | ✗ P1 |
| **Multiple currencies** | CUR | ✗ P1 |
| **Social login** | AUTH | ✗ P1 |
| **2FA** | AUTH | ✗ P1 |
| **Advanced analytics** | REPORTS | ✗ P1 |
| **Receipt scanning** | EXP | ✗ P1 |

---

## FUTURE ROADMAP

### Phase 2 (Q2 2027) - P1 Features
**Focus:** Add group features and advanced splitting

- Groups (create, manage, settings)
- Custom amount splits
- Percentage splits
- Shares/units splits
- Item-based splitting
- Multiple currencies with conversion
- Social login (Google, Facebook)
- Advanced search and filtering
- Expense categories (enhanced)
- Group invitations

### Phase 3 (Q3 2027) - More P1 Features
**Focus:** Enhance functionality and reliability

- 2FA authentication
- Multiple payers
- Advanced analytics and reports
- Premium subscription model
- Advanced notifications
- Recurring expenses
- Scheduled expenses
- Payment method tracking

### Phase 4 (Q4 2027) - P2 Features Begin
**Focus:** Premium and nice-to-have features

- OCR receipt scanning
- Budget tracking
- Spending forecasting
- Advanced group features (roles, approval workflows)
- In-app messaging
- Payment app integrations (Venmo, PayPal)
- API access
- Data export

### Phase 5+ (2028+) - Innovation
**Focus:** Advanced features and market expansion

- AI-powered spending insights
- Financial health scoring
- Referral program
- Corporate/team accounts
- More payment integrations
- Cryptocurrency support
- Advanced integrations (YNAB, Mint, banking)
- Internationalization (20+ languages)

### Post-Launch Optimization
- Performance tuning
- Bug fixes and stability
- User feedback incorporation
- UI/UX refinements
- Regional market customization
- Compliance certifications (GDPR, etc.)

---

## APPENDICES

### Appendix A: Glossary

| Term | Definition |
|------|-----------|
| **Payer** | Person who paid the bill |
| **Participant** | Person involved in expense (can be payer or someone who owes) |
| **Split** | How expense is divided among participants |
| **Balance** | Net amount one person owes another |
| **Settlement** | Payment to settle outstanding balance |
| **Group** | Collection of people sharing expenses together |
| **Activity** | Record of action (expense, settlement, etc.) |
| **Expense** | Financial transaction recorded in app |

### Appendix B: Technical Stack Recommendation

**Frontend:**
- Flutter (iOS & Android)
- State Management: Riverpod or Provider
- Database: Firestore (local caching)
- Authentication: Firebase Auth
- UI Components: Material Design 3

**Backend:**
- Firebase (Firestore, Cloud Functions, Authentication)
- Cloud Storage (for images)
- Cloud Tasks (for scheduling)

**Services:**
- Exchange Rates: OpenExchangeRates API
- Push Notifications: Firebase Cloud Messaging (FCM)
- Email: SendGrid
- Analytics: Firebase Analytics
- Crash Reporting: Firebase Crashlytics

### Appendix C: Data Security Measures

1. **Encryption**
   - All data encrypted in transit (HTTPS/TLS)
   - Sensitive data encrypted at rest (optional for MVP)
   - Passwords hashed with bcrypt + salt

2. **Access Control**
   - Firestore security rules enforce data access
   - Users can only access own data and shared data
   - API validation on all requests

3. **Privacy**
   - No third-party data sharing without consent
   - GDPR compliant data handling
   - Data deletion on account removal

4. **Compliance**
   - Privacy policy and terms of service
   - Audit logging for sensitive operations
   - Regular security audits planned

### Appendix D: Testing Strategy

**Unit Testing:**
- Balance calculation algorithms
- Expense splitting logic
- Currency conversion
- Rounding logic
- Validation logic

**Integration Testing:**
- Expense creation workflow
- Settlement workflow
- Group management
- Balance calculation with Firebase

**UI Testing:**
- Critical user flows
- Edge cases and error states
- Performance under load

**Manual Testing:**
- Full end-to-end scenarios
- Multi-device testing (various screen sizes)
- Different network conditions

### Appendix E: Deployment Plan

**Pre-Launch:**
1. Closed beta (50-100 internal testers)
2. Open beta (1,000 testers)
3. Address feedback and critical bugs
4. Final QA and release candidate

**Launch:**
1. Release on iOS App Store
2. Release on Google Play Store
3. Monitor for crashes and critical issues
4. Daily monitoring for first week
5. Gradual rollout if issues detected

**Post-Launch:**
1. Weekly updates (bug fixes, minor features)
2. Monthly feature releases
3. Continuous monitoring and optimization

---

## SIGN-OFF

**Document Prepared By:** Product & Engineering Team  
**Version:** 1.0  
**Status:** Ready for Development  
**Next Step:** Development Kickoff

**Approval Sign-off:**

| Role | Name | Date | Signature |
|------|------|------|-----------|
| Product Manager | _____ | _____ | _____ |
| Engineering Lead | _____ | _____ | _____ |
| Design Lead | _____ | _____ | _____ |

---

**END OF DOCUMENT**

