# 🎫 Enterprise Ticket System Documentation
## Private Message System with Real-Time Chat

**Version:** 1.0.0
**Date:** 2025-09-30
**Module:** Enterprise Edition Feature

---

## 📋 TABLE OF CONTENTS

1. [Overview](#overview)
2. [Key Features](#key-features)
3. [Architecture](#architecture)
4. [Data Models](#data-models)
5. [User Interface](#user-interface)
6. [Real-Time Chat](#real-time-chat)
7. [Ticket Workflow](#ticket-workflow)
8. [API Reference](#api-reference)
9. [Integration Guide](#integration-guide)
10. [Best Practices](#best-practices)

---

## OVERVIEW

The Enterprise Ticket System is a comprehensive internal ticketing solution designed for project management teams. It combines traditional ticket tracking with real-time chat capabilities, creating a hybrid communication and task management platform.

### **Core Concept**

Think of it as a **"baton passing system"** where tickets can be routed between team members and teams seamlessly, similar to a private messaging system but with structured task tracking and accountability.

### **Key Differentiators**

- **Real-time chat embedded in every ticket** - No need to switch between tools
- **Flexible routing** - Pass tickets like a baton to individuals or entire teams
- **Rich context preservation** - Full history, attachments, and activity logs
- **Status-driven workflow** - Automated notifications based on state changes
- **Watcher system** - Keep stakeholders informed without direct assignment

---

## KEY FEATURES

### ✅ **Ticket Management**

- **9 Status States:** Draft → Submitted → Assigned → In Progress → Blocked → Needs Review → Resolved → Closed → Reopened
- **4 Priority Levels:** Critical, High, Medium, Low
- **9 Categories:** Bug, Feature Request, Enhancement, Documentation, Question, Support, Security, Performance, Infrastructure
- **Custom Tags:** Flexible categorization with hashtags
- **Related Tickets:** Link dependent or related work items
- **Due Dates:** Time-bound task management
- **Time Tracking:** Estimated vs. actual hours

### 💬 **Real-Time Chat**

- **Embedded chat per ticket** - No external chat tools needed
- **Message reactions** - Quick emotional responses with emoji
- **@Mentions** - Notify specific team members
- **Typing indicators** - See who's actively composing messages
- **System messages** - Automated updates for status changes
- **File attachments** - Share context directly in chat
- **Message editing** - Fix mistakes with edit history
- **Online presence** - See who's available

### 🔄 **Smart Routing**

- **Individual assignment** - Route to specific person
- **Team assignment** - Route to entire team
- **Watcher system** - Add observers without assignment
- **Auto-status updates** - Status changes when assigned
- **Notification chains** - Automatic alerts on routing

### 📊 **Analytics & Reporting**

- **Real-time statistics** - Open, in progress, critical counts
- **Average resolution time** - Performance metrics
- **Activity timeline** - Complete audit trail
- **Team performance** - See who's handling what
- **Filter & search** - Find tickets quickly

### 🔔 **Notifications**

- **Assignment notifications** - When ticket is assigned to you
- **@Mention alerts** - When someone mentions you
- **Watcher updates** - When watched tickets change
- **Status change alerts** - When ticket progresses
- **Badge counter** - Unread notification indicator

---

## ARCHITECTURE

### **System Components**

```
┌─────────────────────────────────────────────────────────┐
│                  EnterpriseTicketView                    │
│              (Main UI - SwiftUI Views)                   │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │
│  │ Ticket List  │  │ Ticket Detail│  │ Create Sheet │ │
│  │   Browser    │  │     View     │  │              │ │
│  └──────────────┘  └──────────────┘  └──────────────┘ │
│                                                          │
├─────────────────────────────────────────────────────────┤
│             EnterpriseTicketSystem                       │
│          (Business Logic & State Management)             │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  • Ticket CRUD operations                               │
│  • Real-time chat messaging                             │
│  • Status management                                    │
│  • Assignment & routing                                 │
│  • Activity logging                                     │
│  • Notifications                                        │
│  • Search & filtering                                   │
│  • Analytics                                            │
│                                                          │
├─────────────────────────────────────────────────────────┤
│                   Data Layer                            │
│         (Codable Models - Future: CoreData)             │
└─────────────────────────────────────────────────────────┘
```

### **Data Flow**

1. **User Action** → UI Event (button click, text input)
2. **View** → Calls `EnterpriseTicketSystem` method
3. **System** → Updates state (`@Published` properties)
4. **State Change** → Triggers view re-render
5. **Notification** → Sends alerts to affected users
6. **Activity Log** → Records change for audit

---

## DATA MODELS

### **Ticket**

```swift
struct Ticket {
    let id: UUID
    var ticketNumber: String           // e.g., "TKT-1001"
    var title: String
    var description: String
    var category: TicketCategory
    var priority: TicketPriority
    var status: TicketStatus

    let createdBy: TeamMember
    let createdAt: Date
    var updatedAt: Date

    var assignedTo: TeamMember?        // Individual assignment
    var assignedTeam: String?          // Team assignment

    var watchers: [TeamMember]         // Observers
    var tags: [String]                 // Custom tags

    var estimatedHours: Double?
    var actualHours: Double?
    var dueDate: Date?

    var relatedTickets: [UUID]
    var attachments: [TicketAttachment]
    var chatMessages: [ChatMessage]    // Real-time chat
}
```

### **TeamMember**

```swift
struct TeamMember {
    let id: UUID
    let username: String
    let displayName: String
    let email: String
    let role: String
    let avatarURL: String?
    let isOnline: Bool                 // Real-time presence
}
```

### **ChatMessage**

```swift
struct ChatMessage {
    let id: UUID
    let author: TeamMember
    let content: String
    let timestamp: Date
    var isEdited: Bool
    var editedAt: Date?
    var reactions: [MessageReaction]   // Emoji reactions
    var attachments: [TicketAttachment]
    var mentions: [TeamMember]         // @mentions
    var isSystemMessage: Bool          // Auto-generated
}
```

### **TicketActivity**

```swift
struct TicketActivity {
    let id: UUID
    let ticketId: UUID
    let actor: TeamMember
    let action: String                 // "status", "assignee", etc.
    let oldValue: String?
    let newValue: String?
    let timestamp: Date
}
```

---

## USER INTERFACE

### **Dashboard Layout**

```
┌────────────────────────────────────────────────────────────┐
│  📊 Stats:  12 Open  |  5 In Progress  |  3 Critical      │
│  Avg Resolution: 4.2h                  🔔 3 notifications  │
├────────────────────────────────────────────────────────────┤
│  [ All Tickets | My Tickets | Watching | Team ]            │
├────────────────────────────────────────────────────────────┤
│  🔍 Search tickets...                                       │
│  [ Status: All ▼ ] [ Priority: All ▼ ]                     │
├────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌─────────────────┐  ┌──────────────────────────────────┐│
│  │ Ticket List     │  │ Ticket Detail: TKT-1001          ││
│  │                 │  │                                   ││
│  │ • TKT-1001      │  │ [ Details | Chat | Activity ]    ││
│  │   Auth bug      │  │                                   ││
│  │   🔴 Critical   │  │  Description:                     ││
│  │   @sarah        │  │  Users cannot log in after        ││
│  │   💬 5          │  │  password reset...                ││
│  │                 │  │                                   ││
│  │ • TKT-1002      │  │  📊 Priority: Critical            ││
│  │   Feature req   │  │  📁 Category: Bug                 ││
│  │   🟡 Medium     │  │  👤 Assigned: Sarah Johnson       ││
│  │   @mike         │  │  👥 Team: Engineering             ││
│  │                 │  │  🏷️ Tags: #auth #critical        ││
│  │ • TKT-1003      │  │                                   ││
│  │   ...           │  │  💬 Chat:                         ││
│  │                 │  │  ┌────────────────────────────┐  ││
│  │                 │  │  │ Sarah: I've reproduced...   │  ││
│  │                 │  │  │ 2:30 PM                     │  ││
│  │                 │  │  └────────────────────────────┘  ││
│  │                 │  │  ┌────────────────────────────┐  ││
│  │                 │  │  │ Mike: Found the issue...    │  ││
│  │                 │  │  │ 2:45 PM                     │  ││
│  │                 │  │  └────────────────────────────┘  ││
│  │                 │  │                                   ││
│  │                 │  │  [ Type a message... ] 📎 ➤      ││
│  │                 │  │                                   ││
│  └─────────────────┘  └──────────────────────────────────┘│
│                                                             │
│  [ + Create Ticket ]                                        │
└────────────────────────────────────────────────────────────┘
```

### **UI Components**

1. **TicketStatsHeader** - Real-time stats dashboard
2. **TicketListRow** - Compact ticket preview
3. **TicketDetailView** - Full ticket information
4. **TicketDetailsTab** - Metadata and assignments
5. **TicketChatTab** - Real-time messaging
6. **TicketActivityTab** - Audit trail
7. **CreateTicketSheet** - New ticket form
8. **FilterChips** - Quick filtering
9. **TeamMemberCard** - User profile display
10. **ChatMessageRow** - Individual message bubble

---

## REAL-TIME CHAT

### **Features**

#### **Message Sending**
```swift
ticketSystem.sendMessage(
    to: ticketId,
    content: "I've found the root cause",
    mentions: [teamMember]  // @mentions
)
```

#### **Typing Indicators**
```swift
ticketSystem.setTypingStatus(
    ticketId: ticket.id,
    isTyping: true
)
```

Shows: "Sarah Johnson is typing..."

#### **Message Reactions**
```swift
ticketSystem.addReaction(
    to: messageId,
    in: ticketId,
    emoji: "👍"
)
```

Displays: 👍 3 ❤️ 2 🎉 1

#### **@Mentions**
```swift
// In message: "Hey @sarah can you review this?"
// Sarah receives notification
```

#### **System Messages**
Automatically generated for:
- Status changes
- Assignment changes
- Team routing
- Ticket creation

Example: "John Smith changed status from Submitted to In Progress"

### **Chat UI Behavior**

- **Bubble alignment:** Current user on right, others on left
- **Online indicators:** Green dot for online users
- **Timestamps:** Relative time (e.g., "2 minutes ago")
- **Edit history:** "(edited)" badge on modified messages
- **Auto-scroll:** New messages scroll into view
- **Multi-line:** Supports 1-5 lines of text
- **Attachments:** File uploads with preview

---

## TICKET WORKFLOW

### **Lifecycle States**

```
┌──────────┐
│  Draft   │ ← User creates ticket
└────┬─────┘
     │
     ↓
┌──────────┐
│Submitted │ ← Sent for review
└────┬─────┘
     │
     ↓
┌──────────┐
│ Assigned │ ← Routed to person/team
└────┬─────┘
     │
     ↓
┌──────────┐
│In Progress│ ← Work begins
└────┬─────┘
     │
     ├─→ Blocked     (impediment found)
     │
     ├─→ Needs Review (ready for QA)
     │
     ↓
┌──────────┐
│ Resolved │ ← Work complete
└────┬─────┘
     │
     ├─→ Reopened   (issue found)
     │
     ↓
┌──────────┐
│  Closed  │ ← Final state
└──────────┘
```

### **Routing Scenarios**

#### **Scenario 1: Bug Report**
1. Developer creates ticket with priority "Critical"
2. Auto-assigns to "Engineering" team
3. Team lead assigns to senior developer
4. Developer moves to "In Progress"
5. Chats with reporter for clarification
6. Moves to "Needs Review"
7. QA tests and moves to "Resolved"
8. Automated closure after 48 hours

#### **Scenario 2: Feature Request**
1. PM creates ticket with priority "High"
2. Assigns to product designer
3. Designer creates mockups, attaches to ticket
4. Chats with stakeholders in ticket
5. Routes to "Engineering" team
6. Engineer picks up, moves to "In Progress"
7. Engineer @mentions PM with questions
8. Completes work, moves to "Needs Review"
9. PM reviews and moves to "Resolved"

#### **Scenario 3: Blocked Ticket**
1. Developer working on ticket
2. Discovers dependency on another team
3. Moves to "Blocked" status
4. Creates related ticket for dependency
5. Links tickets together
6. Chats with other team in original ticket
7. Once unblocked, moves back to "In Progress"

---

## API REFERENCE

### **Creating Tickets**

```swift
let ticket = ticketSystem.createTicket(
    title: "Authentication fails after password reset",
    description: "Detailed description...",
    category: .bug,
    priority: .critical,
    assignedTo: developer,
    assignedTeam: "Engineering",
    tags: ["auth", "user-facing"],
    dueDate: Date().addingTimeInterval(86400)
)
```

### **Updating Status**

```swift
ticketSystem.updateTicketStatus(
    ticketId,
    newStatus: .inProgress
)
// Automatically logs activity and sends notifications
```

### **Assignment**

```swift
// Assign to individual
ticketSystem.assignTicket(ticketId, to: teamMember)

// Route to team
ticketSystem.routeTicket(ticketId, toTeam: "QA")
```

### **Watchers**

```swift
// Add watcher
ticketSystem.addWatcher(ticketId, watcher: manager)

// Remove watcher
ticketSystem.removeWatcher(ticketId, watcher: manager)
```

### **Chat**

```swift
// Send message
ticketSystem.sendMessage(
    to: ticketId,
    content: "Status update: PR merged",
    mentions: [teamLead]
)

// React to message
ticketSystem.addReaction(
    to: messageId,
    in: ticketId,
    emoji: "✅"
)

// Show typing
ticketSystem.setTypingStatus(
    ticketId: ticketId,
    isTyping: true
)
```

### **Search & Filter**

```swift
// Search
let results = ticketSystem.searchTickets(query: "auth bug")

// Filter
let filtered = ticketSystem.filterTickets(
    status: .inProgress,
    priority: .critical,
    category: .bug,
    assignedTo: currentUser,
    team: "Engineering"
)

// My tickets
let myTickets = ticketSystem.myTickets()

// Watched tickets
let watched = ticketSystem.myWatchedTickets()
```

### **Analytics**

```swift
let stats = ticketSystem.getTicketStats()
print(stats.total)                // Total tickets
print(stats.open)                 // Open count
print(stats.inProgress)           // In progress
print(stats.avgResolutionHours)   // Avg time to resolve
```

---

## INTEGRATION GUIDE

### **Step 1: Add to Your App**

```swift
import SwiftUI

@main
struct YourApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }

        // Add ticket system window
        WindowGroup("Tickets", id: "tickets") {
            EnterpriseTicketView()
        }
    }
}
```

### **Step 2: Menu Integration**

```swift
Menu("Enterprise") {
    Button("Tickets") {
        openTicketWindow()
    }
    .keyboardShortcut("t", modifiers: [.command, .shift])
}

func openTicketWindow() {
    if let url = URL(string: "githubfilemanager://tickets") {
        NSWorkspace.shared.open(url)
    }
}
```

### **Step 3: Initialize Team Members**

```swift
let ticketSystem = EnterpriseTicketSystem.shared

// Set current user
ticketSystem.currentUser = TeamMember(
    username: "john",
    displayName: "John Smith",
    email: "john@company.com",
    role: "Product Manager",
    isOnline: true
)

// Add team members
ticketSystem.teamMembers = [
    TeamMember(...),
    TeamMember(...),
    // ...
]

// Define teams
ticketSystem.teams = [
    "Engineering",
    "Product",
    "Design",
    "QA"
]
```

### **Step 4: Persistence (Optional)**

```swift
// Save tickets
func saveTickets() {
    let encoder = JSONEncoder()
    if let data = try? encoder.encode(ticketSystem.tickets) {
        UserDefaults.standard.set(data, forKey: "tickets")
    }
}

// Load tickets
func loadTickets() {
    guard let data = UserDefaults.standard.data(forKey: "tickets") else { return }
    let decoder = JSONDecoder()
    if let tickets = try? decoder.decode([Ticket].self, from: data) {
        ticketSystem.tickets = tickets
    }
}
```

---

## BEST PRACTICES

### **For Team Leads**

1. **Set clear team routing rules**
   - Define which team handles which categories
   - Document escalation paths

2. **Monitor critical tickets**
   - Add yourself as watcher on critical items
   - Review daily statistics

3. **Use tags consistently**
   - Create standard tag vocabulary
   - Example: #hotfix, #technical-debt, #user-requested

4. **Establish SLAs**
   - Critical: 4 hours
   - High: 24 hours
   - Medium: 3 days
   - Low: 1 week

### **For Developers**

1. **Update status frequently**
   - Move to "In Progress" when starting
   - Use "Blocked" status proactively
   - Request review when done

2. **Use chat for context**
   - Ask questions in ticket chat
   - Share code snippets
   - @mention stakeholders

3. **Link related tickets**
   - Connect dependencies
   - Reference duplicate issues

4. **Estimate and track time**
   - Set estimated hours
   - Update actual hours

### **For Product Managers**

1. **Provide clear requirements**
   - Detailed descriptions
   - Acceptance criteria
   - User stories

2. **Set appropriate priorities**
   - Don't overuse "Critical"
   - Balance urgency vs. importance

3. **Monitor team capacity**
   - Check who has too many assignments
   - Balance workload

4. **Use watchers for stakeholders**
   - Keep executives informed
   - Include designers on UI tickets

### **For Everyone**

1. **Search before creating**
   - Check for duplicates
   - Link to related work

2. **Use @mentions thoughtfully**
   - Only mention when action needed
   - Don't spam

3. **React with emoji**
   - Quick acknowledgment
   - Show appreciation

4. **Clean up old tickets**
   - Close resolved tickets
   - Archive completed work

---

## FUTURE ENHANCEMENTS

### **Phase 2 Features**

- [ ] Email notifications
- [ ] Slack integration
- [ ] GitHub issue sync
- [ ] Custom fields
- [ ] Ticket templates
- [ ] Bulk operations
- [ ] Advanced search (full-text)
- [ ] Export to CSV/PDF
- [ ] Dark mode
- [ ] Mobile responsive design

### **Phase 3 Features**

- [ ] Automation rules (if-then)
- [ ] Custom workflows per team
- [ ] Time tracking widget
- [ ] Burndown charts
- [ ] Sprint planning integration
- [ ] Code commit linking
- [ ] Pull request integration
- [ ] AI-powered categorization
- [ ] Smart assignment suggestions
- [ ] Sentiment analysis in chat

---

## TROUBLESHOOTING

### **Chat messages not appearing**

Check that:
- `activeTicketChat` is set to the correct ticket ID
- Messages array is being updated
- View is observing `ticketSystem` state

### **Notifications not working**

Verify:
- Current user is set
- User is in watchers list or assigned
- Notification system is initialized

### **Performance issues**

Optimize by:
- Limiting chat message history (last 100)
- Paginating ticket list
- Using lazy loading for attachments
- Debouncing search input

---

## CONCLUSION

The Enterprise Ticket System provides a modern, chat-first approach to project management. By combining structured task tracking with real-time communication, teams can collaborate more effectively without switching between multiple tools.

**Key Takeaway:** Think of tickets as living conversations with accountability, not just static work items.

---

**Documentation Version:** 1.0.0
**Last Updated:** 2025-09-30
**Maintained By:** Development Team

For questions or support, create a ticket in the system! 🎫